import ballerina/log;
import ballerinax/ebay.finances;

public function main() returns error? {
    do {
        finances:Payouts|() financesPayouts = check financesClient->listPayouts({xEBAYCMARKETPLACEID: "EBAY_US"});
        log:printInfo(financesPayouts.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
