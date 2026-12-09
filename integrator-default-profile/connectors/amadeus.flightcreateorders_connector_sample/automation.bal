import ballerina/log;
import ballerinax/amadeus.flightcreateorders;

public function main() returns error? {
    do {
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    flightcreateorders:Success_Booking flightcreateordersSuccessBooking = check flightcreateordersClient->createFlightOrder({data: {'type: "flight-order", flightOffers: [], travelers: [{id: "1", dateOfBirth: "1990-01-15", name: {firstName: "John", lastName: "Doe"}, contact: {emailAddress: "john.doe@example.com", phones: [{deviceType: "MOBILE", countryCallingCode: "1", number: "5551234567"}]}}]}});
    log:printInfo(flightcreateordersSuccessBooking.toString());
}
