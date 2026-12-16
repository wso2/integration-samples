import ballerina/http;
import ballerina/log;

public function main() returns error? {
    do {
        http:Response httpResponse = check proxyClient->proxyGet({
            "x-apideck-app-id": appId,
            "x-apideck-consumer-id": consumerId,
            "x-apideck-service-id": serviceId,
            "x-apideck-downstream-url": downstreamUrl
        });
        log:printInfo("Proxy response status: " + httpResponse.statusCode.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
