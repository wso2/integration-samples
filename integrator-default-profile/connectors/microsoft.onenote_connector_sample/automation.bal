import ballerina/log;
import ballerinax/microsoft.onenote;

public function main() returns error? {
    do {
        onenote:Onenote onenoteInfo = check onenoteClient->getOnenote();
        log:printInfo(onenoteInfo.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
