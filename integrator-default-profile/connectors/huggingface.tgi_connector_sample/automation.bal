import ballerina/log;
import ballerinax/huggingface.tgi;

public function main() returns error? {
    do {
        tgi:GenerateResponse tgiGenerateresponse = check tgiClient->generateTokens({inputs: "What is the capital of France?"});
        log:printInfo(tgiGenerateresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
