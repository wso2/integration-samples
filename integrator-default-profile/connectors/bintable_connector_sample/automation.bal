import ballerina/log;
import ballerinax/bintable;

public function main() returns error? {
    do {
        bintable:ResponseItem responseItem = check bintableClient->getBalance();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("Balance retrieved successfully");
}
