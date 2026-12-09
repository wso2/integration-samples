import ballerina/log;
import ballerinax/ebay.listing;

public function main() returns error? {
    do {
        listing:ItemDraftResponse listingItemdraftresponse = check listingClient->createItemDraft({xEBAYCMARKETPLACEID: "EBAY_US"}, {condition: "NEW", format: "FIXED_PRICE"});
        log:printInfo(listingItemdraftresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
