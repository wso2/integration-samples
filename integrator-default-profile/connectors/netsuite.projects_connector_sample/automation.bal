import ballerina/log;
import ballerinax/netsuite.projects;

public function main() returns error? {
    do {
        projects:Job project = check projectsClient->getJob("845");
        log:printInfo(project.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
