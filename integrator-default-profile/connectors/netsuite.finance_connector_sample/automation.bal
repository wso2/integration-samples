import ballerina/log;
import ballerinax/netsuite.finance;

public function main() returns error? {
    do {
        finance:Account account = check financeClient->getAccount("54");
        log:printInfo(account.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
