import ballerina/log;
import ballerinax/onepassword;

public function main() returns error? {
    do {
        onepassword:Vault[] vaults = check onepasswordClient->listVaults();
        log:printInfo("Retrieved " + vaults.length().toString() + " 1Password vaults");
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
