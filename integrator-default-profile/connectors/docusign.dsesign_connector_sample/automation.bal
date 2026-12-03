import ballerina/log;
import ballerinax/docusign.dsesign;

public function main() returns error? {
    do {
        dsesign:AccountInformation dsesignAccountinformation = check dsesignClient->getAccount(string `${accountId}`);
        log:printInfo(string `Retrieved DocuSign account: name=${dsesignAccountinformation.accountName ?: "unknown"}`);
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
