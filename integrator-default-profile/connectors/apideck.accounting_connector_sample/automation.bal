import ballerina/log;
import ballerinax/apideck.accounting;

public function main() returns error? {
    do {
        accounting:GetInvoicesResponse invoices = check apideck->listInvoices({x\-apideck\-consumer\-id: apideckConsumerId, x\-apideck\-app\-id: apideckAppId});
        log:printInfo("Retrieved invoices: " + invoices.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
