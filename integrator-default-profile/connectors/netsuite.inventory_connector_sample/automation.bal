import ballerina/log;
import ballerinax/netsuite.inventory;

public function main() returns error? {
    do {
        inventory:InventoryItem inventoryItem = check inventoryClient->getInventoryItem("310");
        log:printInfo(inventoryItem.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
