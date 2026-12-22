// Status of a claim as it moves through the flow.
public type ClaimStatus "BILL_REQUIRED"|"INFO_REQUESTED"|"WAITING_APPROVAL"|"REJECTED"|"PAID";

// A claim as filed by the employee, and as tracked while it is processed.
public type Claim record {|
    string claimId;
    string employee;
    string description;
    decimal amount;
    ClaimStatus status;
    string note;
|};

// One line item read off the bill image.
// Closed record: ai:generate needs a json-compatible type, and open records
// (rest type anydata) are not a subtype of json.
public type LineItem record {|
    string label;
    decimal amount;
|};

// What the model reads off the bill image. Closed for the same reason.
public type BillDetails record {|
    string vendor;
    string date;
    decimal total;
    string currency;
    LineItem[] lineItems;
|};

// The manager's decision on the managerApproval human task.
public type Decision record {
    boolean approved;
    string comment;
};

// Event payload: the employee uploaded a bill file.
public type BillEvent record {
    string fileName;
};

// Event payload: the employee answered a question.
public type ReplyEvent record {
    string message;
};

// Request body for POST /claims.
public type ClaimRequest record {
    string employee;
    string description;
    decimal amount;
};

// Response for GET /claims/{id}.
public type ClaimView record {
    string claimId;
    ClaimStatus status;
    string note;
};
