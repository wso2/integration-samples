import ballerina/log;
import ballerinax/apple.appstore;

public function main() returns error? {
    do {
        appstore:AppsResponse appstoreAppsresponse = check appstoreClient->listApps();
        log:printInfo(appstoreAppsresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
