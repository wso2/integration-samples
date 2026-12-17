import ballerina/log;
import ballerinax/ebay.metadata;

public function main() returns error? {
    do {
        metadata:CategoryPolicyResponse|() metadataCategorypolicyresponse = check metadataClient->getCategoryPolicies("EBAY_US");
        log:printInfo(metadataCategorypolicyresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
