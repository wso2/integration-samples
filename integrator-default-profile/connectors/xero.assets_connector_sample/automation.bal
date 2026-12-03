import ballerina/log;
import ballerinax/xero.assets;

public function main() returns error? {
    do {
        assets:Setting assetsSetting = check assetsClient->getSettings({xeroTenantId: tenantId});
        log:printInfo("Retrieved Xero asset settings", settings = assetsSetting.toJsonString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
