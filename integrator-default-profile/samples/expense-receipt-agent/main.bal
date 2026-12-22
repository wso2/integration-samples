import ballerina/http;
import ballerina/uuid;
import ballerina/workflow.management.rest as _;

// Importing workflow.management.rest serves the built-in Workflow Management
// REST API (default port 8234). The manager and finance person use it
// directly - see the README - no UI is built for them here.

service /claims on new http:Listener(claimsPort) {

    // Employee files a claim. The claim id is also the durable agent's
    // instance id, so later requests can address the same run.
    resource function post .(ClaimRequest request) returns ClaimView|error {
        string claimId = uuid:createType1AsString();
        Claim claim = {
            claimId,
            employee: request.employee,
            description: request.description,
            amount: request.amount,
            status: "BILL_REQUIRED",
            note: "Waiting for the bill to be uploaded."
        };
        lock {
            claims[claimId] = claim.clone();
        }
        string _ = check expenseAgent.runWithId(claimId, "Process this expense claim.", claim);
        return {claimId, status: claim.status, note: claim.note};
    }

    // Employee uploads the bill (as a file name already present in billDir).
    resource function post [string claimId]/bill(BillEvent event) returns http:Accepted|error {
        _ = check expenseAgent.sendData(claimId, "bill", event);
        return http:ACCEPTED;
    }

    // Employee answers a question the agent asked.
    resource function post [string claimId]/reply(ReplyEvent event) returns http:Accepted|error {
        _ = check expenseAgent.sendData(claimId, "reply", event);
        return http:ACCEPTED;
    }

    // Current status and note for a claim.
    resource function get [string claimId]() returns ClaimView|error {
        Claim claim;
        lock {
            Claim? existing = claims[claimId];
            if existing is () {
                return error("Claim not found: " + claimId);
            }
            claim = existing.clone();
        }
        return {claimId: claim.claimId, status: claim.status, note: claim.note};
    }
}
