import ballerina/log;
import ballerinax/jira;

public function main() returns error? {
    do {
        log:printInfo("Fetching issues from Jira");

        Issue[] issues = [];
        string? nextPageToken = ();

        // The search returns results in pages; follow nextPageToken until the last page
        while true {
            jira:SearchAndReconsileIssuesUsingJqlQueries query = {
                jql: jiraConfig.jqlQuery,
                fields: ["key", "summary", "status", "priority", "assignee", "project", "duedate", "updated"]
            };
            if nextPageToken is string {
                query.nextPageToken = nextPageToken;
            }
            jira:SearchAndReconcileResults searchResults = check jiraClient->/api/'3/search/jql.get({}, query);

            foreach jira:IssueBean matchedIssue in searchResults.issues ?: [] {
                string? key = matchedIssue.key;
                record {|anydata...;|}? fields = matchedIssue.fields;
                if key is string && fields is record {|anydata...;|} {
                    Issue issue = check mapToIssue(key, fields);
                    issues.push(issue);
                }
            }

            nextPageToken = searchResults.nextPageToken;
            if nextPageToken is () {
                break;
            }
        }

        if issues.length() <= 0 {
            log:printInfo("No issues found");
        } else {
            log:printInfo(string `Found ${issues.length()} issue(s)`);

            check sendIssueSummary(issues);
        }
    } on fail error e {
        log:printError("Error occurred", 'error = e);
    }
}
