import ballerina/log;
import ballerinax/cloudmersive.currency;

public function main() returns error? {
    do {
        currency:AvailableCurrencyResponse currencyAvailablecurrencyresponse = check currencyClient->listAvailableCurrencies();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("Currency list retrieved successfully");
}
