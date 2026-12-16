// Copyright (c) 2026, Choreo Labs LLC. (https://choreolabs.com).
//
// Choreo Labs licenses this file to you under the Apache License,
// Version 2.0 (the "License"); you may not use this file except
// in compliance with the License.
// You may obtain a copy of the License at
//
//   http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
// KIND, either express or implied.  See the License for the
// specific language governing permissions and limitations
// under the License.

import ballerina/workflow;

// One run per tender, from publication to the signed contract. The dates and the sealed box are rules, so they live
// here in code; the judgement calls are the agents'.
@workflow:Workflow
function tenderProcess(workflow:Context ctx, Tender tender, TenderProcessData data) returns TenderResult|error {
    () _ = check ctx->callActivity(publishTender, {tender});
    // The bid window. Bids stay sealed in the portal until it ends, and a late bid is refused.
    check ctx.sleep(tender.bidWindow);
    Bid[] bids = check ctx->callActivity(openBids, {tenderId: tender.tenderId});
    if bids.length() == 0 {
        return {status: "NO_BIDS", reason: "No bids arrived before the closing time."};
    }
    string _ = check ctx->callActivity(startEvaluation, {tender, bids});
    // The evaluation agent recommends; the accounting officer approves before the decision comes back.
    AwardDecision decision = check wait data.decision;
    if !decision.awarded {
        return {status: "NO_AWARD", reason: decision.reason};
    }
    // The standstill: every bidder is told, and may challenge the award before the contract is signed.
    () _ = check ctx->callActivity(notifyBidders, {tenderId: tender.tenderId, decision});
    check ctx.sleep(tender.standstill);
    string contractId = check ctx->callActivity(signContract, {tenderId: tender.tenderId, decision});
    return {status: "CONTRACT_SIGNED", reason: string `${contractId} signed with ${decision.supplierName ?: ""}.`};
}
