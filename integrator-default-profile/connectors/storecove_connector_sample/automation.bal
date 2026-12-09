import ballerina/log;
import ballerinax/storecove;

public function main() returns error? {
    do {
        storecove:CountrySpecifications storecoveCountryspecifications = check storecoveClient->discoverIdentifiers();
        log:printInfo(storecoveCountryspecifications.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
