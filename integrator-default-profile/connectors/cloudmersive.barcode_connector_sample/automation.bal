import ballerina/log;
import ballerinax/cloudmersive.barcode;

public function main() returns error? {
    do {
        barcode:BarcodeLookupResponse barcodeLookupResponse = check barcodeClient->lookupEanBarcode("012345678905");
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("Barcode lookup completed");
}
