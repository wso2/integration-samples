import ballerina/log;
import ballerinax/ebay.logistics;

public function main() returns error? {
    do {
        logistics:Shipment logisticsShipment = check ebay->getShipment(string `${shipmentId}`);
        log:printInfo("Shipment: " + logisticsShipment.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
