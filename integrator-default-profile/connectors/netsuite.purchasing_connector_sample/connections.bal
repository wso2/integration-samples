import ballerinax/netsuite.purchasing;

final purchasing:Client purchasingClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
