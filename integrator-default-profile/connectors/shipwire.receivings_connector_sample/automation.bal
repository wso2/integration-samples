import ballerina/log;
import ballerinax/shipwire.receivings;

public function main() returns error? {
    do {
        receivings:ListReceivingsResponse receivingsListreceivingsresponse = check receivingsClient->listReceivings();
        log:printInfo(receivingsListreceivingsresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
