import ballerinax/apideck.proxy;

final proxy:Client proxyClient = check new ({auth: {token: apiKey}}, string `${serviceUrl}`);
