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

// The tender's steps: each one a call to the procurement systems.

@workflow:Activity
function publishTender(Tender tender) returns error? {
    json _ = check portalClient->post("/tenders/publish", tender);
}

@workflow:Activity
function openBids(string tenderId) returns Bid[]|error {
    Bid[] bids = check portalClient->post("/bids/open", {tenderId});
    return bids;
}

@workflow:Activity
function startEvaluation(Tender tender, Bid[] bids) returns string|error {
    Evaluation evaluation = {tenderId: tender.tenderId, title: tender.title, quantity: tender.quantity,
        requiredDocuments: tender.requiredDocuments, bids};
    return evaluationAgent.runWithId(string `evaluation-${tender.tenderId}`, "Evaluate the bids and recommend an award",
            evaluation, ifRunning = workflow:USE_EXISTING);
}

@workflow:Activity
function notifyBidders(string tenderId, AwardDecision decision) returns error? {
    json _ = check portalClient->post("/notices/standstill", {tenderId, decision});
}

@workflow:Activity
function signContract(string tenderId, AwardDecision decision) returns string|error {
    record {|string contractId;|} contract = check portalClient->post("/contracts/sign", {tenderId, decision});
    return contract.contractId;
}

// The evaluation agent's tools.

@workflow:Activity
function checkSupplier(string supplierId) returns SupplierCheck|error {
    SupplierCheck result = check portalClient->post("/registry/check", {supplierId});
    return result;
}

@workflow:Activity
function recommendAward(string tenderId, string supplierId, string supplierName, decimal price, string reason)
        returns error? {
    json _ = check portalClient->post("/awards/approved", {tenderId, supplierId, supplierName, price, reason});
    AwardDecision decision = {awarded: true, supplierId, supplierName, price, reason};
    check workflow:sendData(tenderProcess, tenderId, "decision", decision);
}

@workflow:Activity
function reportNoAward(string tenderId, string reason) returns error? {
    json _ = check portalClient->post("/awards/none", {tenderId, reason});
    AwardDecision decision = {awarded: false, supplierId: (), supplierName: (), price: (), reason};
    check workflow:sendData(tenderProcess, tenderId, "decision", decision);
}

// The bid assistant's tools: each reads or changes only its own supplier's bid.

@workflow:Activity
function tenderDocuments(string tenderId) returns TenderDocuments|error {
    TenderDocuments documents = check portalClient->post("/tenders/documents", {tenderId});
    return documents;
}

@workflow:Activity
function bidDraft(string supplierId, string tenderId) returns BidDraft|error {
    BidDraft draft = check portalClient->post("/bids/draft", {supplierId, tenderId});
    return draft;
}

@workflow:Activity
function submitBid(string supplierId, string tenderId) returns BidReceipt|error {
    BidReceipt receipt = check portalClient->post("/bids/submit", {supplierId, tenderId});
    return receipt;
}
