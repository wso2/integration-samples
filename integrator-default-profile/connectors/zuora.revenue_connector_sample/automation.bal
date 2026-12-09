import ballerina/log;
import ballerinax/zuora.revenue;

public function main() returns error? {
    do {
        revenue:TransferBatchListResponse|() transferBatches = check revenueClient->listTransferBatches({token: revenueToken});
        log:printInfo(transferBatches.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
