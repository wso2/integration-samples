import ballerina/log;
import ballerinax/weaviate;

public function main() returns error? {
    do {
        weaviate:Schema weaviateSchema = check weaviateClient->listCollections();
        log:printInfo(weaviateSchema.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
