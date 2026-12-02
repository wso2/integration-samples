import ballerina/log;
import ballerinax/xero.projects;

public function main() returns error? {
    do {
        projects:ProjectList projectList = check projectsClient->listProjects({xeroTenantId: projectsTenantId});
        log:printInfo(projectList.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
