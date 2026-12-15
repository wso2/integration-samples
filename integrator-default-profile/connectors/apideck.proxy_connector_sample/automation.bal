import ballerina/http;
import ballerina/log;

public function main() returns error? {
    do {
        http:Response httpResponse = check proxyClient->proxyGet({"x-apideck-app-id": appId});
        log:printInfo("Proxy response status: " + httpResponse.statusCode.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
