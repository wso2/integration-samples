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

import ballerina/ai;
import ballerina/workflow;

final ai:Wso2ModelProvider wso2ModelProvider = check ai:getDefaultModelProvider();

// One per tender, after the bids are opened: checks each bidder and recommends the award.
final workflow:DurableAgent evaluationAgent = check new ({
    systemPrompt: {role: string `Evaluation agent`, instructions: string `You evaluate the opened bids of one public tender. The input is the tender: its ID, title, quantity, required documents, and the bids. For every bid, check the supplier with checkSupplier. A bid is responsive only if it has every required document, its supplier is tax compliant, and its supplier is not debarred. Among the responsive bids, the lowest price wins. Recommend that bid with recommendAward: give the tender ID, the supplier's ID, name and price, and a reason of two short sentences that names any bid you excluded and why. If no bid is responsive, call reportNoAward with the reason. If the accounting officer rejects the recommendation, call reportNoAward with the officer's reason. The result's status is AWARD_RECOMMENDED or NO_AWARD, and its reason is one short sentence.`},
    model: wso2ModelProvider,
    inputType: Evaluation,
    activities: [
        checkSupplier,
        {activity: recommendAward, approvalPolicy: {userRoles: "AccountingOfficer", title: "Approve the contract award"}},
        reportNoAward
    ],
    resultType: EvaluationResult
});

// One per supplier and tender: helps that supplier only, and never sees another supplier's bid.
final workflow:DurableAgent bidAssistant = check new ({
    systemPrompt: {role: string `Bid assistant`, instructions: string `You help one supplier bid on one public tender. The input is the supplier and the tender. When you start, reply only "Ready." and wait. The supplier writes to you on chat. Answer in one or two short sentences. Answer questions about the tender only from tenderDocuments; if the documents do not say, tell the supplier to ask the procuring agency, and never guess. When the supplier wants to submit, first read their draft with bidDraft. If any required document is missing, name it and do not submit. Otherwise submit it with submitBid, and confirm the bid ID and that it stays sealed until the closing time. Never reveal or discuss other suppliers. When the supplier says goodbye, end the conversation. The result's status is CLOSED, and its reason is one short sentence.`},
    model: wso2ModelProvider,
    inputType: SupplierSession,
    activities: [tenderDocuments, bidDraft, submitBid],
    events: {
        chat: {request: string, response: string}
    },
    resultType: SessionResult,
    eventTimeout: {days: 14}
});
