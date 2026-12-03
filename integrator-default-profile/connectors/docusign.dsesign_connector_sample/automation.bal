import ballerina/log;
import ballerinax/docusign.dsesign;

public function main() returns error? {
    do {
        dsesign:AccountInformation dsesignAccountinformation = check dsesignClient->getAccount(string `${accountId}`);
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
