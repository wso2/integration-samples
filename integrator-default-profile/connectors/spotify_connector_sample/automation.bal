import ballerina/log;
import ballerinax/spotify;

public function main() returns error? {
    do {
        spotify:PrivateUserObject spotifyPrivateuserobject = check spotifyClient->getCurrentUserProfile();
        log:printInfo(spotifyPrivateuserobject.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
