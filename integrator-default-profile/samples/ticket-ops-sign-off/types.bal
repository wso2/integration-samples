// Statuses the agent may propose for a ticket.
type TicketStatus "resolved"|"in_progress";

type DecisionAction "approve"|"reject";

type Ticket record {|
    int id;
    string correlation_id;
    string status;
    string subject;
    string updated_at;
|};

// An approve/reject button payload whose signature has been checked.
type DecisionCallback record {|
    DecisionAction action;
    int requestId;
|};

// A pending tool approval as stored in approval_requests, locked while it is decided.
type ApprovalRow record {|
    int id;
    string approval_id;
    string session_id;
    string requester_chat_id;
    string tool_name;
    string arguments;
    string state;
    boolean expired;
|};

// What happened when the manager pressed a button.
type DecisionOutcome record {|
    "approved"|"rejected"|"expired"|"already_decided"|"not_found" kind;
    ApprovalRow? row = ();
|};
