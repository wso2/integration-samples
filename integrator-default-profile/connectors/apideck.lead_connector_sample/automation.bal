import ballerina/log;
import ballerinax/apideck.lead;

public function main() returns error? {
    do {
        lead:GetLeadsResponse leadGetleadsresponse = check leadClient->listLeads({authorization: "Bearer " + apiKey, xApideckConsumerId: consumerId, xApideckAppId: appId});
        log:printInfo(string `Leads: ${leadGetleadsresponse.toString()}`);
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
