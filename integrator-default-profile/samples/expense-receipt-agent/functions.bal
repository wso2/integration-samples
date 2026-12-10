import ballerina/ai;
import ballerina/io;
import ballerina/workflow;

// In-memory claim store. Resets on restart - see README.
isolated map<Claim> claims = {};

// Reads the bill image from billDir and asks the model to extract the details.
// This is the only place the model sees the bill; the amounts it returns are
// then used by the subtract/perPerson tools, never computed by the model itself.
@workflow:Activity
function readBill(string claimId, string fileName) returns BillDetails|error {
    string path = billDir + "/" + fileName;
    byte[] content = check io:fileReadBytes(path);
    string mimeType = fileName.toLowerAscii().endsWith(".png") ? "image/png" : "image/jpeg";
    ai:ImageDocument bill = {content, metadata: {mimeType}};
    ai:ModelProvider model = check ai:getDefaultModelProvider();
    BillDetails details = check model->generate(
        `Read this bill image and extract: vendor, date (as written on the bill),
        total amount, currency, and a line item for every charge listed, each
        with its own label and amount. ${bill}`, BillDetails);
    return details;
}

// Records the claim's current status and a short note about it.
@workflow:Activity
function updateClaim(string claimId, ClaimStatus status, string note) returns Claim|error {
    lock {
        Claim? existing = claims[claimId];
        if existing is () {
            return error("Claim not found: " + claimId);
        }
        existing.status = status;
        existing.note = note;
        return existing.clone();
    }
}

// Asks the employee a question by putting the claim into INFO_REQUESTED.
@workflow:Activity
function askEmployee(string claimId, string question) returns Claim|error {
    Claim updated = check updateClaim(claimId, "INFO_REQUESTED", question);
    return updated;
}

// Marks the claim PAID and returns a payment reference.
// No real payment is made here - this only records the outcome of the sample.
@workflow:Activity
function payClaim(string claimId, decimal amount) returns string|error {
    string reference = "PAY-" + claimId;
    Claim _ = check updateClaim(claimId, "PAID", "Paid " + amount.toString() + " (ref " + reference + ")");
    return reference;
}

// Subtracts a list of amounts (e.g. disallowed items) from a total. A tool so
// the model never does this arithmetic itself.
@workflow:Activity
function subtract(decimal total, decimal[] amounts) returns decimal|error {
    decimal result = total;
    foreach decimal amount in amounts {
        result = result - amount;
    }
    return result;
}

// Divides an amount evenly across a number of people. A tool so the model
// never does this arithmetic itself.
@workflow:Activity
function perPerson(decimal amount, int people) returns decimal|error {
    if people <= 0 {
        return error("people must be positive");
    }
    return amount / <decimal>people;
}
