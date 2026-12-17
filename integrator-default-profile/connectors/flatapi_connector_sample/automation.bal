import ballerina/log;
import ballerinax/flatapi;

public function main() returns error? {
    do {
        flatapi:UserDetails userDetails = check flatapiClient->getAuthenticatedUser();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("User profile retrieved successfully");
}
