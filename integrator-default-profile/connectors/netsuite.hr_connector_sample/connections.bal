import ballerinax/netsuite.hr;

final hr:Client hrClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
