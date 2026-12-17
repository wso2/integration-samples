import ballerina/log;
import ballerinax/interzoid.currencyrate;

public function main() returns error? {
    do {
        currencyrate:CurrencyRate currencyrateCurrencyrate = check currencyrateClient->getCurrencyRate(symbol = "EUR");
        log:printInfo(currencyrateCurrencyrate.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
