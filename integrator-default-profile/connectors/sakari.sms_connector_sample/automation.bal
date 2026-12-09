import ballerina/log;
import ballerinax/sakari.sms;

public function main() returns error? {
    do {
        sms:BalanceResponse smsBalanceresponse = check smsClient->getBalance(accountId);
        log:printInfo(smsBalanceresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
