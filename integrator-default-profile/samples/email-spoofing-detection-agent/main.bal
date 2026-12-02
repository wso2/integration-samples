import ballerina/http;
import ballerina/log;
import ballerinax/trigger.google.mail;

listener http:Listener httpDefaultListener = http:getDefaultListener();

service /email\-header\-analyzer on httpDefaultListener {
    resource function post analyze(@http:Payload AnalyzeRequest request) returns record {|
        *http:Ok;
        EmailSecurityReport body;
        "application/json" mediaType = "application/json";
        record {|
            (string|int|boolean|string[]|int[]|boolean[])...;
        |} headers?;
    |}|error {
        do {
            // Only the validated message IDs or search query reach the agent, never the raw request body.
            string[]? messageIds = request.messageIds;
            string prompt;
            if messageIds is string[] && messageIds.length() > 0 {
                foreach string id in messageIds {
                    if !re `[0-9A-Za-z]{1,64}`.isFullMatch(id) {
                        return error(string `Invalid Gmail message ID: ${id}`);
                    }
                }
                prompt = string `Analyze the emails with these Gmail message IDs: ${string:'join(", ", ...messageIds)}`;
            } else {
                string query = request.query ?: DEFAULT_QUERY;
                if query.length() > 200 || query.includes("\n") {
                    return error("The query must be a single-line Gmail search query of at most 200 characters");
                }
                prompt = string `Analyze the emails that match this Gmail search query: ${query}`;
            }
            json result = check emailSecurityAgent.run(prompt);
            return {body: check result.cloneWithType(EmailSecurityReport)};
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

}

// Gmail pushes a notification through Google Cloud Pub/Sub for each email that arrives in the inbox.
// On startup the listener creates the Pub/Sub topic and subscription in gcpProject and points them at gmailCallbackUrl,
// which must be a public HTTPS URL that forwards to port 8090.
// Note: the WSO2 default model provider token expires 1 hour after you click Run. After that, model calls fail
// until you stop the integration and click Run again (debug Restart keeps the old token). See README.md.
listener mail:Listener mailListener = new (
    {
        clientId: gmailClientId,
        clientSecret: gmailClientSecret,
        refreshToken: gmailRefreshToken,
        refreshUrl: "https://oauth2.googleapis.com/token",
        project: gcpProject,
        callbackURL: check requireHttpsUrl(gmailCallbackUrl)
    },
    8090
);

service mail:GmailService on mailListener {
    remote function onNewEmail(mail:Message message) returns error? {
        // Analyze in a new strand, so that the Pub/Sub push is acknowledged at once. Emails that arrive close together
        // run the agent concurrently. That is safe: ai:Agent is an isolated class, and with memory = () the runs share
        // no chat history.
        _ = start self.runAgentOnNewEmail(message);
    }

    remote function onNewThread(mail:MailThread thread) returns error? {
    }

    remote function onEmailLabelAdded(mail:ChangedLabel changedLabel) returns error? {
    }

    remote function onEmailStarred(mail:Message message) returns error? {
    }

    remote function onEmailLabelRemoved(mail:ChangedLabel changedLabel) returns error? {
    }

    remote function onEmailStarRemoved(mail:Message message) returns error? {
    }

    remote function onNewAttachment(mail:MailAttachment attachment) returns error? {
    }

    function runAgentOnNewEmail(mail:Message message) {
        // Validate the ID the same way as the HTTP service does before it goes into the prompt.
        if !re `[0-9A-Za-z]{1,64}`.isFullMatch(message.id) {
            log:printError("Unexpected Gmail message ID format", messageId = message.id);
            return;
        }
        // Only the message ID reaches the agent. The email itself is untrusted, so its content never goes into the prompt.
        json|error result = emailSecurityAgent.run(string `Analyze the email with this Gmail message ID: ${message.id}`);
        if result is error {
            log:printError("Agent run failed", result, messageId = message.id);
            return;
        }
        EmailSecurityReport|error report = result.cloneWithType();
        if report is error {
            log:printError("The agent returned an unexpected report", report, messageId = message.id);
            return;
        }
        foreach EmailHeaderAnalysis email in report.emails {
            string summary = string `${email.spoofingRisk} spoofing risk: "${email.subject}" from ${email.sender}`;
            if email.spoofingRisk == "LOW" {
                log:printInfo(summary, analysis = email.toJson());
            } else {
                log:printWarn(summary, analysis = email.toJson());
            }
        }
    }
}
