import ballerina/log;
import ballerinax/netsuite.crm;

public function main() returns error? {
    do {
        crm:SupportCase supportCase = check crmClient->getSupportCase("2310");
        log:printInfo(supportCase.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
