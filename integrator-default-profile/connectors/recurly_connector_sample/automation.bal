import ballerina/log;
import ballerinax/recurly;

public function main() returns error? {
    do {
        recurly:AccountList accountList = check recurlyClient->listAccounts({"Accept": "application/vnd.recurly.v2021-02-25+json"});
        log:printInfo(accountList.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
