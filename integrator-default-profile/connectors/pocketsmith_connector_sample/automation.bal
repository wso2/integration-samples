import ballerina/log;
import ballerinax/pocketsmith;

public function main() returns error? {
    do {
        pocketsmith:User user = check pocketsmithClient->getAuthorisedUser();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("Authorised user retrieved");
}
