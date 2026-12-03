import ballerina/log;
import ballerinax/pandadoc;

public function main() returns error? {
    do {
        pandadoc:DocumentListResponse pandadocDocumentlistresponse = check pandadocClient->listDocuments();
        log:printInfo(pandadocDocumentlistresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
