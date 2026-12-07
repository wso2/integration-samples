import ballerina/log;
import ballerinax/reckon.one;

public function main() returns error? {
    do {
        one:Book oneBook = check oneClient->getBook(string `${bookId}`);
        log:printInfo("Book: " + oneBook.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
