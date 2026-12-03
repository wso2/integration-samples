import ballerina/log;
import ballerinax/shortcut;

public function main() returns error? {
    do {
        shortcut:Category[] shortcutCategory = check shortcutClient->listCategories();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo("Shortcut categories listed");
}
