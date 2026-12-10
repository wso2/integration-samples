import ballerina/log;
import ballerinax/bitly;

public function main() returns error? {
    do {
        bitly:ShortenBitlinkBody shortenedBitlink = check bitlyClient->createBitlink({longUrl: "https://example.com/wso2-integrator-docs"});
        log:printInfo(shortenedBitlink.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
