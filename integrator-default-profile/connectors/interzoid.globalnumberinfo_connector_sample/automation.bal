import ballerina/log;
import ballerinax/interzoid.globalnumberinfo;

public function main() returns error? {
    do {
        globalnumberinfo:GlobalNumberInfo globalnumberinfoGlobalnumberinfo = check globalnumberinfoClient->getGlobalNumberInfo(intlnumber = internationalNumber);
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("Number information retrieved successfully");
}
