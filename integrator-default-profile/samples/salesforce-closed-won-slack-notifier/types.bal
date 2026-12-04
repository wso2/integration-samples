// Define a record type for the opportunity details
type OpportunityDetails record {
    string name;
    decimal amount;
    string owner;
    string account;
    string wonReason;
    string stageName;
    string closeDate;
    string opportunityType;
    string leadSource;
    string competitorInfo;
    string description;
};

// Name of a related record (Owner, Account) in a SOQL result
type RelatedName record {
    string? Name;
};

// Opportunity row as returned by the SOQL query.
// Salesforce sends null for empty fields, so every field except Id is nilable.
type OpportunityRow record {
    string Id;
    string? Name;
    decimal? Amount;
    string? StageName;
    string? CloseDate;
    string? Type;
    string? LeadSource;
    RelatedName? Owner;
    RelatedName? Account;
    string? MainCompetitors__c;
    string? Description;
};
