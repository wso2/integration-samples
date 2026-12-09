import ballerina/log;
import ballerinax/cloudmersive.security;

public function main() returns error? {
    do {
        security:IpThreatResponse securityIpthreatresponse = check securityClient->checkIpThreat("8.8.8.8");
        log:printInfo(securityIpthreatresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
