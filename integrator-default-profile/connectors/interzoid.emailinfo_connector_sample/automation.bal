import ballerina/log;
import ballerinax/interzoid.emailinfo;

public function main() returns error? {
    do {
        emailinfo:EmailInfo emailinfoEmailinfo = check emailinfoClient->getEmailInfo(email = emailAddress);
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("Email info retrieved");
}
