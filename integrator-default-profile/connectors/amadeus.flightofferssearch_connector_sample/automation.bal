import ballerina/log;
import ballerinax/amadeus.flightofferssearch;

public function main() returns error? {
    do {
        flightofferssearch:FlightOffersResponse flightOffers = check flightofferssearchClient->getFlightOffers(destinationLocationCode = "PAR", max = 10, adults = 1, originLocationCode = "BOS", departureDate = "2027-01-15");
        log:printInfo("Flight offers retrieved", response = flightOffers.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
