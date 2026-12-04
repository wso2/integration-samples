import ballerina/log;
import ballerinax/jira;

public function main() returns error? {
    do {
        log:printInfo("Fetching issues from Jira");

        jira:SearchAndReconcileResults searchResults = check jiraClient->/api/'3/search/jql.get(jql = jiraConfig.jqlQuery, fields = ["key"]);
        jira:IssueBean[]? matchedIssues = searchResults.issues;

        Issue[] issues = [];

        if matchedIssues is jira:IssueBean[] {
            foreach jira:IssueBean matchedIssue in matchedIssues {
                string? key = matchedIssue.key;
                if key is string {
                    jira:IssueBean issueDetails = check jiraClient->/api/'3/issue/[key].get();

                    record {|anydata...;|}? fields = issueDetails.fields;
                    if fields is record {|anydata...;|} {
                        Issue issue = check mapToIssue(key, fields);
                        issues.push(issue);
                    }
                }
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
