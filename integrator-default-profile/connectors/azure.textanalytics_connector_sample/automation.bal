import ballerina/log;
import ballerinax/azure.textanalytics;

public function main() returns error? {
    do {
        textanalytics:LanguageResult languageResult = check textanalyticsClient->detectLanguage({documents: [{id: "1", text: "Hello world"}]});
        log:printInfo(languageResult.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
