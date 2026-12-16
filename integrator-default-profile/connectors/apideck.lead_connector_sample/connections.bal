import ballerinax/apideck.lead;

final lead:Client leadClient = check new ({auth: {token: apiKey}}, serviceUrl);
