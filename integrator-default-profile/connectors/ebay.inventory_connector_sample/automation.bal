import ballerina/log;
import ballerinax/ebay.inventory;

public function main() returns error? {
    do {
        inventory:InventoryItemWithSkuLocaleGroupid inventoryInventoryitemwithskulocalegroupid = check inventoryClient->getInventoryItem(string `${sku}`);
        log:printInfo("Item: " + inventoryInventoryitemwithskulocalegroupid.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
