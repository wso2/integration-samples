import ballerinax/commercetools.customizedata;

final customizedata:Client customizedataClient = check new ({auth: {clientId: clientId, clientSecret: clientSecret}}, serviceUrl);
