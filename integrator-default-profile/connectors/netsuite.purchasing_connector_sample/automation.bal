import ballerina/log;
import ballerinax/netsuite.purchasing;

public function main() returns error? {
    do {
        purchasing:PurchaseOrder purchaseOrder = check purchasingClient->getPurchaseOrder("4120");
        log:printInfo(purchaseOrder.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
