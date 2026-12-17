import ballerina/log;
import ballerinax/cloudmersive.virusscan;

public function main() returns error? {
    do {
        virusscan:WebsiteScanResult websiteScanResult = check virusscanClient->scanWebsite({url: websiteUrl});
        log:printInfo(websiteScanResult.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
