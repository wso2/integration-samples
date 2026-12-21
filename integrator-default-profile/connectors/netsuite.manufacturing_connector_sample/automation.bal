import ballerina/log;
import ballerinax/netsuite.manufacturing;

public function main() returns error? {
    do {
        manufacturing:WorkOrder workOrder = check manufacturingClient->getWorkOrder("6200");
        log:printInfo(workOrder.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
