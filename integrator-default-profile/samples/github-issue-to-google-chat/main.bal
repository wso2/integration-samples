import ballerinax/github.trigger as github;

service github:IssuesService on githubListener {
    remote function onIssuesOpened(github:IssuesPayload payload) returns error|() {
        do {
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

    remote function onIssuesClosed(github:IssuesPayload payload) returns error|() {
        do {
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

    remote function onIssuesReopened(github:IssuesPayload payload) returns error|() {
        do {
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

    remote function onIssuesAssigned(github:IssuesPayload payload) returns error|() {
        do {
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

    remote function onIssuesUnassigned(github:IssuesPayload payload) returns error|() {
        do {
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

    remote function onIssuesLabeled(github:IssuesPayload payload) returns error|() {
        do {
            github:Label? label = payload.label;
            if label is github:Label {
                string labelName = label.name;
                if githubConfig.triggerLabels.indexOf(labelName) != () {
                    json _ = check gChatClient->/[googleChatConfig.spaceId]/messages.post(
                        {
                            cardsV2: [
                                {
                                    cardId: "issueCard", 
                                    card: getFormattedChatMessage(payload)
                                }
                            ]
                        }, key = googleChatConfig.key, token = googleChatConfig.token);
                }
            }
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

    remote function onIssuesUnlabeled(github:IssuesPayload payload) returns error|() {
        do {
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

    remote function onIssuesEdited(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesDeleted(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesTransferred(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesPinned(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesUnpinned(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesLocked(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesUnlocked(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesMilestoned(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesDemilestoned(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesTyped(github:IssuesPayload payload) returns error|() {
    }

    remote function onIssuesUntyped(github:IssuesPayload payload) returns error|() {
    }
}
