import ballerina/log;
import ballerinax/soundcloud;

public function main() returns error? {
    do {
        soundcloud:Me me = check soundcloudClient->getMe();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("User profile retrieved successfully");
}
