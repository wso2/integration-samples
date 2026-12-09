import ballerinax/ebay.browse;

final browse:Client browseClient = check new ({auth: {clientId: clientId, clientSecret: clientSecret}}, string `${serviceUrl}`);
