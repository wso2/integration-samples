import ballerina/log;
import ballerinax/ebay.negotiation;

public function main() returns error? {
    do {
        negotiation:PagedEligibleItemCollection|() negotiationPagedeligibleitemcollection = check negotiationClient->findEligibleItems({xEBAYCMARKETPLACEID: marketplaceId});
        log:printInfo(negotiationPagedeligibleitemcollection.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
