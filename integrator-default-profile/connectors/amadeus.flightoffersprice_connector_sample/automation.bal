import ballerina/log;
import ballerinax/amadeus.flightoffersprice;

public function main() returns error? {
    do {
        flightoffersprice:QuoteAirOffersResponse flightofferspriceQuoteairoffersresponse = check flightofferspriceClient->quoteAirOffers({data: {'type: "flight-offers-pricing", flightOffers: [{'type: "flight-offer", id: "1"}]}}, {}, forceClass = false);
        log:printInfo("Flight offers priced", response = flightofferspriceQuoteairoffersresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
