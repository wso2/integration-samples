import ballerina/log;
import ballerinax/netsuite.hr;

public function main() returns error? {
    do {
        hr:Employee employee = check hrClient->getEmployee("212");
        log:printInfo(employee.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
