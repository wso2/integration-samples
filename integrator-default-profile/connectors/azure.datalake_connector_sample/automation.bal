import ballerina/log;
import ballerinax/azure.datalake;

public function main() returns error? {
    datalake:FilesystemList filesystems;
    do {
        filesystems = check datalakeClient->listFilesystems();
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
    log:printInfo(filesystems.toString());
}
