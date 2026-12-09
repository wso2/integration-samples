import ballerinax/storecove;

final storecove:Client storecoveClient = check new ({auth: {token: apiKey}});
