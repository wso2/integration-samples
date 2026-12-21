import ballerina/log;
import ballerinax/netsuite.company;

public function main() returns error? {
    do {
        company:Subsidiary subsidiary = check companyClient->getSubsidiary("1");
        log:printInfo(subsidiary.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
