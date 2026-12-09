import ballerina/log;
import ballerinax/pipedrive;

public function main() returns error? {
    do {
        pipedrive:GetPipelinesResponse pipelines = check pipedriveClient->getPipelines();
        log:printInfo(pipelines.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
