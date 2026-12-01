import ballerina/log;
import ballerinax/square;

public function main() returns error? {
    square:ListLocationsResponse locations;
    do {
        locations = check squareClient->listLocations();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo(locations.toString());
}
