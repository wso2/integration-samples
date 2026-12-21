import ballerinax/netsuite.finance;

final finance:Client financeClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
