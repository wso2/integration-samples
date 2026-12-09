import ballerina/log;
import ballerinax/commercetools.auditlog;

public function main() returns error? {
    do {
        auditlog:RecordPagedQueryResponse changeHistoryPage = check commercetoolsAuditlog->listChangeHistory("my-project");
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
