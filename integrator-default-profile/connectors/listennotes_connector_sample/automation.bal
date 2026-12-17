import ballerina/log;
import ballerinax/listennotes;

public function main() returns error? {
    do {
        listennotes:SearchResponse searchResponse = check listennotesClient->search(q = searchQuery);
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("Search results retrieved");
}
