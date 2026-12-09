import ballerinax/apideck.accounting;

final accounting:Client apideck = check new ({auth: {token: apideckApiKey}}, string `${apideckServiceUrl}`);
