import ballerinax/netsuite.billing;

final billing:Client billingClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
