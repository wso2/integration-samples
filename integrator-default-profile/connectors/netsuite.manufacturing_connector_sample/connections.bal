import ballerinax/netsuite.manufacturing;

final manufacturing:Client manufacturingClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
