import ballerina/log;
import ballerinax/ebay.analytics;

public function main() returns error? {
    do {
        analytics:Report analyticsReport = check analyticsClient->getTrafficReport();
        log:printInfo(analyticsReport.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
