import ballerinax/apideck.proxy;

final proxy:Client apideck = check new ({authorization: apiKey, xApideckAppId: appId}, serviceUrl = string `${serviceUrl}`);
