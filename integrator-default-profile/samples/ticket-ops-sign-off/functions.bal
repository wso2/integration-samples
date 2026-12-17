import ballerina/ai;
import ballerina/crypto;
import ballerina/log;
import ballerina/sql;
import ballerina/uuid;
import ballerinax/telegram;

const WORKFLOW_ID = "ticket-ops-sign-off";

// Keys of the values passed to tools through ai:Context.
const CTX_REQUESTER = "requesterChatId";
const CTX_APPROVER = "approverId";

// Telegram limits callback_data to 64 bytes, so the button carries a truncated HMAC.
const SIGNATURE_HEX_LENGTH = 32;

// Validated once at startup; the integration refuses to start with a short key.
final string signingKey = check validatedSecret(secretKey);

isolated function validatedSecret(string key) returns string|error {
    if key.length() < 32 {
        return error("secretKey must be at least 32 characters");
    }
    return key;
}

// ---------- Agent tools ----------

# Lists the tickets that belong to the user in this conversation.
# + ctx - Agent context carrying the requester's chat ID
# + return - The user's tickets
@ai:AgentTool
isolated function listMyTickets(ai:Context ctx) returns Ticket[]|error {
    string chatId = check ctx.get(CTX_REQUESTER).ensureType();
    stream<Ticket, sql:Error?> rows = db->query(`
        SELECT id, correlation_id::text AS correlation_id, status, subject,
               to_char(updated_at, 'YYYY-MM-DD HH24:MI') AS updated_at
        FROM tickets WHERE chat_id = ${chatId} ORDER BY id`);
    return from Ticket t in rows select t;
}

# Gets one of the user's tickets by its ID.
# + ctx - Agent context carrying the requester's chat ID
# + ticketId - The ticket's numeric ID
# + return - The ticket, or a message if the user has no such ticket
@ai:AgentTool
isolated function getTicket(ai:Context ctx, int ticketId) returns Ticket|string|error {
    string chatId = check ctx.get(CTX_REQUESTER).ensureType();
    Ticket? ticket = check findOwnedTicket(ticketId, chatId);
    return ticket ?: string `Ticket ${ticketId} was not found.`;
}

# Changes the status of one of the user's tickets. A manager must approve every call.
# + ctx - Agent context carrying the requester's chat ID and the approving manager's ID
# + ticketId - The ticket's numeric ID
# + status - The new status
# + reason - One line explaining why, taken from what the user said
# + return - A confirmation, or a message if the user has no such ticket
@ai:AgentTool {requiresApproval: true}
isolated function updateTicketStatus(ai:Context ctx, int ticketId, TicketStatus status, string reason)
        returns string|error {
    string chatId = check ctx.get(CTX_REQUESTER).ensureType();
    string approver = check ctx.get(CTX_APPROVER).ensureType();
    // One statement: the ticket update and its audit row commit together. The chat_id filter
    // keeps the agent from changing anyone else's ticket, whatever arguments it proposed.
    string|sql:Error updatedAt = db->queryRow(`
        WITH upd AS (
            UPDATE tickets SET status = ${status}, updated_at = NOW()
            WHERE id = ${ticketId} AND chat_id = ${chatId}
            RETURNING id, correlation_id, updated_at
        ), audit AS (
            INSERT INTO ticket_audit (ticket_id, correlation_id, action, new_status, actor_chat_id, detail)
            SELECT id, correlation_id, 'update', ${status}, ${approver}, ${reason} FROM upd
        )
        SELECT to_char(updated_at, 'YYYY-MM-DD HH24:MI') FROM upd`);
    if updatedAt is sql:NoRowsError {
        return string `Ticket ${ticketId} was not found. Nothing was changed.`;
    }
    return string `The manager approved the change and it has been applied: ticket ${ticketId} is now ${status} (updated ${check updatedAt}). Nothing is waiting for approval any more.`;
}

isolated function findOwnedTicket(int ticketId, string chatId) returns Ticket?|error {
    Ticket|sql:Error row = db->queryRow(`
        SELECT id, correlation_id::text AS correlation_id, status, subject,
               to_char(updated_at, 'YYYY-MM-DD HH24:MI') AS updated_at
        FROM tickets WHERE id = ${ticketId} AND chat_id = ${chatId}`);
    if row is sql:NoRowsError {
        return ();
    }
    return row;
}

// ---------- Signed button payloads ----------

isolated function sign(int requestId, string action) returns string|error {
    byte[] mac = check crypto:hmacSha256(string `${requestId}|${action}`.toBytes(), signingKey.toBytes());
    return mac.toBase16().substring(0, SIGNATURE_HEX_LENGTH);
}

// Builds the callback_data for a button: "<action>:<requestId>:<signature>".
isolated function callbackData(int requestId, DecisionAction action) returns string|error {
    return string `${action}:${requestId}:${check sign(requestId, action)}`;
}

// Returns the decision a button stands for, or an error if it was not issued by this service.
isolated function parseCallback(string? data) returns DecisionCallback|error {
    if data is () {
        return error("Missing callback data");
    }
    string[] parts = re `:`.split(data);
    if parts.length() != 3 {
        return error("Malformed callback data");
    }
    string action = parts[0];
    int requestId = check int:fromString(parts[1]);
    if !constantTimeEquals(check sign(requestId, action), parts[2]) {
        return error("Invalid signature");
    }
    if action !is DecisionAction {
        return error("Unsupported action");
    }
    return {action, requestId};
}

// Compares two strings in time that does not depend on where they first differ.
isolated function constantTimeEquals(string a, string b) returns boolean {
    byte[] x = a.toBytes();
    byte[] y = b.toBytes();
    if x.length() != y.length() {
        return false;
    }
    int diff = 0;
    foreach int i in 0 ..< x.length() {
        diff = diff | (<int>x[i] ^ <int>y[i]);
    }
    return diff == 0;
}

// ---------- Approval requests ----------

// Records a pending tool approval. Returns its row ID, or () if it was already recorded
// (the agent reports the same pending approval again until it is decided).
function recordApproval(ai:ApprovalRequest request, string requesterChatId) returns int?|error {
    int|sql:Error id = db->queryRow(`
        INSERT INTO approval_requests (approval_id, session_id, requester_chat_id, tool_name, arguments, expires_at)
        VALUES (${request.id}, ${request.sessionId}, ${requesterChatId}, ${request.toolName},
                ${request.arguments.toJsonString()}::jsonb, NOW() + (${approvalTtlSeconds} * INTERVAL '1 second'))
        ON CONFLICT (approval_id) DO NOTHING
        RETURNING id`);
    if id is sql:NoRowsError {
        return ();
    }
    int rowId = check id;
    _ = check db->execute(`
        INSERT INTO ticket_audit (request_id, action, actor_chat_id, detail)
        VALUES (${rowId}, 'requested', ${requesterChatId}, ${request.arguments.toJsonString()})`);
    return rowId;
}

function markApprovalFailed(int requestId) {
    sql:ExecutionResult|sql:Error result = db->execute(`
        UPDATE approval_requests SET state = 'failed', decided_by = 'system', decided_at = NOW()
        WHERE id = ${requestId} AND state = 'pending'`);
    if result is sql:Error {
        log:printError("Failed to mark approval request as failed", result, requestId = requestId);
    }
}

function setManagerMessage(int requestId, int messageId) returns error? {
    _ = check db->execute(`UPDATE approval_requests SET manager_message_id = ${messageId} WHERE id = ${requestId}`);
}

// Writes the manager's decision. A request can be decided once: the row is locked and must be pending.
function recordDecision(DecisionCallback decision, string actorId) returns DecisionOutcome|error {
    DecisionOutcome outcome = {kind: "not_found"};
    transaction {
        ApprovalRow|sql:Error locked = db->queryRow(`
            SELECT id, approval_id, session_id, requester_chat_id, tool_name, arguments::text AS arguments,
                   state, (expires_at < NOW()) AS expired
            FROM approval_requests WHERE id = ${decision.requestId} FOR UPDATE`);
        if locked is sql:NoRowsError {
            outcome = {kind: "not_found"};
        } else {
            ApprovalRow row = check locked;
            if row.state != "pending" {
                outcome = {kind: "already_decided", row};
            } else {
                string state = row.expired ? "expired" : decision.action == "approve" ? "approved" : "rejected";
                _ = check db->execute(`
                    UPDATE approval_requests SET state = ${state}, decided_by = ${actorId}, decided_at = NOW()
                    WHERE id = ${row.id}`);
                string auditAction = row.expired ? "expired" : decision.action;
                _ = check db->execute(`
                    INSERT INTO ticket_audit (request_id, action, actor_chat_id, detail)
                    VALUES (${row.id}, ${auditAction}, ${actorId}, ${row.arguments})`);
                outcome = {kind: row.expired ? "expired" : state == "approved" ? "approved" : "rejected", row};
            }
        }
        check commit;
    }
    return outcome;
}

// Marks this session's expired pending approvals as expired and returns them.
function expirePendingApprovals(string sessionId) returns ApprovalRow[]|error {
    stream<ApprovalRow, sql:Error?> rows = db->query(`
        UPDATE approval_requests SET state = 'expired', decided_by = 'system', decided_at = NOW()
        WHERE session_id = ${sessionId} AND state = 'pending' AND expires_at < NOW()
        RETURNING id, approval_id, session_id, requester_chat_id, tool_name, arguments::text AS arguments,
                  state, true AS expired`);
    ApprovalRow[] expired = check from ApprovalRow r in rows select r;
    foreach ApprovalRow row in expired {
        _ = check db->execute(`
            INSERT INTO ticket_audit (request_id, action, actor_chat_id, detail)
            VALUES (${row.id}, 'expired', 'system', ${row.arguments})`);
    }
    return expired;
}

// Audit row for a button press that was refused before any request was looked up.
function auditInvalid(string actorId, string reason) {
    sql:ExecutionResult|sql:Error result = db->execute(`
        INSERT INTO ticket_audit (action, actor_chat_id, detail) VALUES ('invalid', ${actorId}, ${reason})`);
    if result is sql:Error {
        log:printError("Failed to write audit row", result);
    }
}

function logWorkflowError(string context, error err, json payload) {
    sql:ExecutionResult|sql:Error result = db->execute(`
        INSERT INTO workflow_errors (workflow_id, workflow_name, execution_id, error_message, json_payload)
        VALUES (${WORKFLOW_ID}, ${context}, ${uuid:createType4AsString()}, ${err.message()}, ${payload.toJsonString()}::jsonb)`);
    if result is sql:Error {
        log:printError("Failed to write workflow_errors row", result);
    }
}

// ---------- Telegram ----------

// Sends a message (HTML when html is true); on failure logs it and records it in workflow_errors.
function notify(int|string chatId, string text, string context, boolean html = false) {
    telegram:Message|telegram:Error result;
    if html {
        result = telegramClient->sendMessage(chatId, text, parse_mode = "HTML", disable_web_page_preview = true);
    } else {
        result = telegramClient->sendMessage(chatId, text, disable_web_page_preview = true);
    }
    if result is telegram:Error {
        log:printError("Telegram notification failed", result, context = context);
        logWorkflowError(context, result, {chatId: chatId.toString(), text});
    }
}

isolated function esc(string s) returns string {
    string out = re `&`.replaceAll(s, "&amp;");
    out = re `<`.replaceAll(out, "&lt;");
    return re `>`.replaceAll(out, "&gt;");
}
