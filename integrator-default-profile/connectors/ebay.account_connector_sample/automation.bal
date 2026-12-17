import ballerina/log;
import ballerinax/ebay.account;

public function main() returns error? {
    do {
        account:SellingPrivileges accountSellingprivileges = check accountClient->getPrivileges();
        log:printInfo(accountSellingprivileges.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
