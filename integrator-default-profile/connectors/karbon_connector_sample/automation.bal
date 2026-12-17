import ballerina/log;
import ballerinax/karbon;

public function main() returns error? {
    do {
        karbon:GetContacts karbonGetcontacts = check karbonClient->listContacts();
        log:printInfo(karbonGetcontacts.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
