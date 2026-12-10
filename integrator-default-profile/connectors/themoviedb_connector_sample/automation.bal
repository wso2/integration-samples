import ballerina/log;
import ballerinax/themoviedb;

public function main() returns error? {
    do {
        themoviedb:GetConfigurationResponse themoviedbGetconfigurationresponse = check themoviedbClient->getConfiguration();
        log:printInfo(themoviedbGetconfigurationresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
