import ballerina/log;
import ballerinax/webscraping.ai;

public function main() returns error? {
    do {
        ai:Account aiAccount = check aiClient->getAccount();

        log:printInfo("Account information retrieved successfully");
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
