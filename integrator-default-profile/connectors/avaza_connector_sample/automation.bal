import ballerina/log;
import ballerinax/avaza;

public function main() returns error? {
    do {
        avaza:ProjectList avazaProjectlist = check avazaClient->listProjects();
        log:printInfo(avazaProjectlist.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
