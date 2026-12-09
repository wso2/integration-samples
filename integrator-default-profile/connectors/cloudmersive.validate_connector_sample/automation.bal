import ballerina/log;
import ballerinax/cloudmersive.validate;

public function main() returns error? {
    do {
        validate:AddressVerifySyntaxOnlyResponse emailValidationResponse = check validateClient->validateEmailSyntax("user@example.com");
        log:printInfo(emailValidationResponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
