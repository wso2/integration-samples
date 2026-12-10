import ballerina/log;
import ballerinax/ynab;

public function main() returns error? {
    do {
        ynab:UserResponse userResponse = check ynabClient->getUser();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("User profile retrieved");
}
