import ballerinax/netsuite.sales;

final sales:Client salesClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
