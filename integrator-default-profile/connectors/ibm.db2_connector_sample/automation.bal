import ballerina/log;
import ballerina/sql;

public function main() returns error? {
    do {
        sql:ExecutionResult sqlExecutionresult = check db2Client->execute(`INSERT INTO EMPLOYEES (FIRST_NAME, LAST_NAME, SALARY) VALUES ('Peter', 'Parker', 65000)`);
        log:printInfo(sqlExecutionresult.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
