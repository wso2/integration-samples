import ballerina/log;
import ballerinax/commercetools.pricingdiscount;

public function main() returns error? {
    do {
        pricingdiscount:CartDiscountPagedQueryResponse pricingdiscountCartdiscountpagedqueryresponse = check pricingdiscountClient->listCartDiscounts("my-project");
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
