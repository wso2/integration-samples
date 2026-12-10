import ballerina/log;
import ballerinax/runzero;

public function main() returns error? {
    do {
        runzero:Asset[] asset = check runzeroClient->getAssets();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("Assets retrieved successfully");
}
