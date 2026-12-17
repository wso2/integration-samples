import ballerina/log;
import ballerinax/clever.data;

public function main() returns error? {
    do {
        data:DistrictsResponse dataDistrictsresponse = check dataClient->getDistricts();
        log:printInfo(dataDistrictsresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
