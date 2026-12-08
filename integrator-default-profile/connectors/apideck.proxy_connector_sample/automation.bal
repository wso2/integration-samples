import ballerina/http;
import ballerina/log;

public function main() returns error? {
    do {
        http:Response response = check apideck->proxyGet({"x-apideck-consumer-id": consumerId, "x-apideck-service-id": serviceId, "x-apideck-downstream-url": downstreamUrl});
        log:printInfo("Status: " + response.statusCode.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
