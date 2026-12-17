import ballerina/ai;
import ballerina/log;
import ballerinax/telegram;

listener telegram:Listener telegramListener = new (port, accessToken = telegramBotToken, callbackUrl = webhookUrl);

service telegram:TelegramService on telegramListener {

    // A requester talks to the ticket agent in plain language.
    remote function onMessage(telegram:Message message) returns error? {
        string? text = message.text;
        if text is () {
            return;
        }
        string chatId = message.chat.id.toString();
        string command = re `@.*`.replace(text.trim(), "").toLowerAscii();
        if command == "/start" || command == "/help" {
            notify(chatId, helpText(chatId), "help", html = true);
            return;
        }
        string sessionId = string `telegram:${chatId}`;
        // A run paused on an approval nobody decided in time would block the conversation:
        // reject expired approvals first so the agent can carry on.
        ApprovalRow[]|error expired = expirePendingApprovals(sessionId);
        if expired is error {
            log:printError("Failed to expire stale approvals", expired, sessionId = sessionId);
        } else if expired.length() > 0 {
            map<ai:HumanDecision> decisions = {};
            foreach ApprovalRow row in expired {
                decisions[row.approval_id] = {outcome: ai:REJECT, reason: "The manager did not respond before the approval expired."};
            }
            runAgent({decisions: decisions.cloneReadOnly()}, sessionId, chatId);
        }
        runAgent(text, sessionId, chatId);
    }

    // The manager pressed Approve or Reject on a pending tool call.
    remote function onCallbackQuery(telegram:CallbackQuery callbackQuery) returns error? {
        string actorId = callbackQuery.'from.id.toString();
        DecisionCallback|error decision = parseCallback(callbackQuery.data);
        if decision is error {
            refuse(callbackQuery, actorId, decision.message());
            return;
        }
        if callbackQuery.'from.id != managerChatId {
            refuse(callbackQuery, actorId, "Not the approving manager");
            return;
        }
        DecisionOutcome|error outcome = recordDecision(decision, actorId);
        if outcome is error {
            log:printError("Failed to record decision", outcome, requestId = decision.requestId);
            logWorkflowError("record-decision", outcome, decision.toJson());
            answer(callbackQuery, "Something went wrong. Your decision was not recorded; please try again.");
            return;
        }
        ApprovalRow? row = outcome.row;
        if row is () {
            answer(callbackQuery, "This request no longer exists.");
            return;
        }
        string summary = describeCall(row.tool_name, parseArguments(row.arguments), row.requester_chat_id);
        ai:HumanDecision humanDecision;
        match outcome.kind {
            "already_decided" => {
                answer(callbackQuery, string `Already decided: ${row.state}.`);
                return;
            }
            "expired" => {
                answer(callbackQuery, "This request has expired.");
                closeManagerMessage(callbackQuery, string `⏰ <b>Expired</b> (nothing was changed)${"\n"}${summary}`);
                humanDecision = {outcome: ai:REJECT, reason: "The manager did not respond before the approval expired."};
            }
            "approved" => {
                answer(callbackQuery, "Approved.");
                closeManagerMessage(callbackQuery, string `✅ <b>Approved</b>${"\n"}${summary}`);
                humanDecision = {outcome: ai:APPROVE};
            }
            _ => {
                answer(callbackQuery, "Rejected.");
                closeManagerMessage(callbackQuery, string `❌ <b>Rejected</b>${"\n"}${summary}`);
                humanDecision = {outcome: ai:REJECT, reason: "The manager rejected this change."};
            }
        }
        // Resume the paused run: the agent runs the tool (or replans after a rejection) and replies.
        runAgent({decisions: {[row.approval_id]: humanDecision}.cloneReadOnly()}, row.session_id,
                row.requester_chat_id, actorId);
    }
}

// Runs the agent for a new message or a resume, and routes the outcome: a reply to the requester,
// or a pause for approval that is sent to the manager.
function runAgent(string|ai:Resume input, string sessionId, string requesterChatId, string approverId = "") {
    ai:Context ctx = new;
    ctx.set(CTX_REQUESTER, requesterChatId);
    ctx.set(CTX_APPROVER, approverId);
    string|ai:Error reply = ticketAgent.run(input, sessionId, ctx);
    if reply is string {
        notify(requesterChatId, reply, "agent-reply");
    } else if reply is ai:ApprovalRequiredError {
        requestApprovals(reply.detail().requests, sessionId, requesterChatId);
    } else {
        log:printError("Agent run failed", reply, sessionId = sessionId);
        logWorkflowError("agent-run", reply, {sessionId});
        notify(requesterChatId, "Sorry, something went wrong. Please try again in a moment.", "agent-error");
    }
}

// Sends each newly paused tool call to the manager with signed Approve/Reject buttons.
function requestApprovals(ai:ApprovalRequest[] requests, string sessionId, string requesterChatId) {
    string[] sent = [];
    map<ai:HumanDecision> undeliverable = {};
    foreach ai:ApprovalRequest request in requests {
        int?|error rowId = recordApproval(request, requesterChatId);
        if rowId is () {
            continue; // Already sent to the manager on an earlier turn.
        }
        string summary = describeCall(request.toolName, request.arguments, requesterChatId);
        if rowId is error {
            log:printError("Failed to record approval request", rowId, approvalId = request.id);
            logWorkflowError("record-approval", rowId, {approvalId: request.id});
            undeliverable[request.id] = {outcome: ai:REJECT, reason: "The approval request could not be recorded. Ask the user to try again later."};
            continue;
        }
        telegram:Message|error message = sendApprovalMessage(rowId, summary);
        if message is error {
            log:printError("Failed to send approval request", message, approvalId = request.id);
            logWorkflowError("manager-approval-request", message, {approvalId: request.id});
            markApprovalFailed(rowId);
            undeliverable[request.id] = {outcome: ai:REJECT, reason: "The approval request could not be delivered to the manager. Ask the user to try again later."};
            continue;
        }
        error? saved = setManagerMessage(rowId, message.message_id);
        if saved is error {
            log:printError("Failed to save the manager message ID", saved);
        }
        sent.push(request.toolName);
    }
    if undeliverable.length() > 0 {
        runAgent({decisions: undeliverable.cloneReadOnly()}, sessionId, requesterChatId);
        return;
    }
    notify(requesterChatId, sent.length() > 0
            ? "⏳ I've asked the manager to approve this change. I'll let you know as soon as they decide."
            : "⏳ Your earlier change is still waiting for the manager's approval.", "requester-waiting");
}

function sendApprovalMessage(int rowId, string summary) returns telegram:Message|error {
    return telegramClient->sendApprovalMessage(managerChatId,
            string `🔔 <b>Approval needed</b>${"\n"}${summary}${"\n"}Expires in ${approvalTtlSeconds / 3600} h.`,
            {text: "✅ Approve", callback_data: check callbackData(rowId, "approve")},
            {text: "❌ Reject", callback_data: check callbackData(rowId, "reject")},
            parse_mode = "HTML");
}

// Describes a proposed tool call for the manager, using the ticket as stored rather than the
// agent's words wherever possible.
function describeCall(string toolName, map<json> args, string requesterChatId) returns string {
    json ticketId = args["ticketId"];
    json status = args["status"];
    json reason = args["reason"];
    string requester = string `Requester: <code>${esc(requesterChatId)}</code>`;
    if toolName != "updateTicketStatus" || ticketId !is int {
        return string `${requester}${"\n"}Tool: <code>${esc(toolName)}</code>${"\n"}Arguments: <code>${esc(args.toJsonString())}</code>`;
    }
    Ticket?|error ticket = findOwnedTicket(ticketId, requesterChatId);
    string ticketLine = ticket is Ticket
        ? string `Ticket #${ticket.id} <code>${esc(ticket.correlation_id)}</code>${"\n"}Subject: ${esc(ticket.subject)}${"\n"}Change status: ${esc(ticket.status)} → <b>${esc(status.toString())}</b>`
        : string `⚠️ Ticket #${ticketId} doesn't belong to this requester. Approving will change nothing.`;
    return string `${requester}${"\n"}${ticketLine}${"\n"}Reason (from the agent): ${esc(reason.toString())}`;
}

function parseArguments(string argsJson) returns map<json> {
    map<json>|error args = argsJson.fromJsonStringWithType();
    return args is map<json> ? args : {};
}

// Refuses a button press that failed verification: audit it, alert the manager, tell the presser.
function refuse(telegram:CallbackQuery callbackQuery, string actorId, string reason) {
    log:printWarn("Refused approval button press", reason = reason, actorId = actorId);
    auditInvalid(actorId, reason);
    notify(managerChatId, string `⚠️ Refused approval attempt from user ${esc(actorId)}: ${esc(reason)}.`,
            "manager-invalid", html = true);
    answer(callbackQuery, "You are not allowed to make this decision.");
}

// Shows a short notice to whoever pressed the button.
function answer(telegram:CallbackQuery callbackQuery, string text) {
    telegram:Error? result = telegramClient->answerCallbackQuery(callbackQuery.id, text = text);
    if result is telegram:Error {
        log:printError("Failed to answer callback query", result);
    }
}

// Replaces the manager's approval message with the outcome, which also removes its buttons.
function closeManagerMessage(telegram:CallbackQuery callbackQuery, string html) {
    telegram:Message? message = callbackQuery.message;
    if message is () {
        return;
    }
    telegram:Message|telegram:Error? result = telegramClient->editMessageText(html, message.chat.id,
            message.message_id, parse_mode = "HTML");
    if result is telegram:Error {
        log:printError("Failed to update the manager's message", result);
        logWorkflowError("manager-message-update", result, {messageId: message.message_id});
    }
}

isolated function helpText(string chatId) returns string {
    return string `👋 I'm your ticket assistant. Ask me things like:
• What tickets do I have?
• What's the status of ticket 1?
• My VPN works now, please mark ticket 1 as resolved.

Status changes need the manager's approval.
Your chat ID: <code>${chatId}</code>`;
}
