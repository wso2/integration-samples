import ballerina/log;
import ballerinax/googleapis.gmail;
import ballerinax/trigger.google.mail as gmailTrigger;

// Gmail trigger (Choreo Agent Builder "Google Mail" trigger). It subscribes to the mailbox
// via Google Cloud Pub/Sub and invokes onNewEmail for every new INBOX message — this replaces
// the task-polling listener with a real push trigger (no interval, no manual inbox scan).
listener gmailTrigger:Listener emailListener = new (
    listenerConfig = {
        clientId: googleClientId,
        clientSecret: googleClientSecret,
        refreshUrl: "https://oauth2.googleapis.com/token",
        refreshToken: googleRefreshToken,
        project: gmailProject,
        callbackURL: gmailCallbackUrl
    },
    listenOn = gmailListenPort
);

service gmailTrigger:GmailService on emailListener {

    // Fires once for each new email that lands in the INBOX.
    remote function onNewEmail(gmailTrigger:Message message) returns error? {
        string sender = extractEmailAddress(message.'from ?: "");
        string subject = message.subject ?: "";

        if subject.toLowerAscii().includes(intakeSubject.toLowerAscii()) {
            // Phase 1 — a new candidate-intake email from HR. Run the offer-letter agent on it.
            string body = extractBodyText(message);
            string prompt = string `Candidate intake email from ${sender}. Subject: ${subject}.Body:${body}`;
            string result = check offerLetterAgent.run(prompt);
            log:printInfo("Offer letter agent completed", result = result, messageId = message.id);
        } else {
            // Phase 2 — any other new mail may be an offer-acceptance reply. The acceptance agent
            // scans unread "Re: Your Offer Letter" replies and provisions accounts. It is
            // idempotent: already-provisioned candidates are skipped via the Sheets status column.
            string result = check acceptanceAgent.run(
                "Check unread emails for job offer acceptances and provision workspace accounts."
            );
            log:printInfo("Acceptance agent completed", result = result, messageId = message.id);
        }
    }

    // The Google Mail trigger service type also declares these events; unused in this workflow.
    remote function onNewThread(gmailTrigger:MailThread thread) returns error? {
    }

    remote function onEmailLabelAdded(gmailTrigger:ChangedLabel changedLabel) returns error? {
    }

    remote function onEmailStarred(gmailTrigger:Message message) returns error? {
    }

    remote function onEmailLabelRemoved(gmailTrigger:ChangedLabel changedLabel) returns error? {
    }

    remote function onEmailStarRemoved(gmailTrigger:Message message) returns error? {
    }

    remote function onNewAttachment(gmailTrigger:MailAttachment attachment) returns error? {
    }
}

// Extracts the plain-text body from a Gmail message, walking nested MIME parts.
// Falls back to the message snippet when no text/plain part carries inline data.
isolated function extractBodyText(gmail:Message message) returns string {
    gmail:MessagePart? payload = message.payload;
    if payload is gmail:MessagePart {
        string? text = findTextPart(payload);
        if text is string && text.trim().length() > 0 {
            return text;
        }
    }
    return message.snippet ?: "";
}

// Depth-first search for the first text/plain part that carries inline data.
isolated function findTextPart(gmail:MessagePart part) returns string? {
    string mimeType = part.mimeType ?: "";
    string data = part.data ?: "";
    if mimeType.startsWith("text/plain") && data.length() > 0 {
        return data;
    }
    foreach gmail:MessagePart child in part.parts ?: [] {
        string? nested = findTextPart(child);
        if nested is string {
            return nested;
        }
    }
    return ();
}
