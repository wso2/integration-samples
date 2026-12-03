import ballerina/log;
import ballerinax/commercetools.customizedata;

public function main() returns error? {
    do {
        customizedata:ProductTypePagedQueryResponse customizedataProducttypepagedqueryresponse = check customizedataClient->listProductTypes("my-project");
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
