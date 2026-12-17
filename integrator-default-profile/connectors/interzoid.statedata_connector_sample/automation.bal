import ballerina/log;
import ballerinax/interzoid.statedata;

public function main() returns error? {
    do {
        statedata:StateAbbreviationResponse statedataStateabbreviationresponse = check statedataClient->getStateAbbreviation(state = "Ohio", algorithm = "ai-medium");
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("State abbreviation retrieved successfully");
}
