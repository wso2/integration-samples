import ballerinax/weaviate;

final weaviate:Client weaviateClient = check new ({auth: {token: apiKey}}, string `${serviceUrl}`);
