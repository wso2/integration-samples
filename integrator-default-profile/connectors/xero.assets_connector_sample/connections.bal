import ballerinax/xero.assets;

final assets:Client assetsClient = check new ({auth: {clientId: clientId, clientSecret: clientSecret, refreshToken: refreshToken}}, serviceUrl);
