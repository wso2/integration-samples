import ballerina/log;
import ballerinax/ebay.browse;

public function main() returns error? {
    do {
        browse:SearchPagedCollection browseSearchpagedcollection = check browseClient->searchItems();
        log:printInfo(browseSearchpagedcollection.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
