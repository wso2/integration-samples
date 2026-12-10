import ballerina/log;
import ballerinax/botify;

public function main() returns error? {
    do {
        botify:UserProjectsList botifyUserprojectslist = check botifyClient->getUserProjects(username);
        log:printInfo(botifyUserprojectslist.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
