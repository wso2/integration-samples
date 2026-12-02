import ballerina/log;
import ballerinax/constantcontact;

public function main() returns error? {
    do {
        constantcontact:Customer accountSummary = check constantcontactClient->getAccountSummary();
        log:printInfo(accountSummary.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
