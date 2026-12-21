import ballerinax/netsuite;

final netsuite:Client netsuiteClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
