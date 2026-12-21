import ballerina/log;
import ballerinax/netsuite.billing;

public function main() returns error? {
    do {
        billing:Subscription subscription = check billingClient->getSubscription("18");
        log:printInfo(subscription.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
