import ballerina/log;
import ballerinax/netsuite.sales;

public function main() returns error? {
    do {
        sales:SalesOrder salesOrder = check salesClient->getSalesOrder("5012");
        log:printInfo(salesOrder.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
