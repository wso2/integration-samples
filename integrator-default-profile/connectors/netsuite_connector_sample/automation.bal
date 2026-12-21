import ballerina/log;

public function main() returns error? {
    do {
        map<json> customer = check netsuiteClient->getRecord("customer", "107");
        log:printInfo(customer.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
