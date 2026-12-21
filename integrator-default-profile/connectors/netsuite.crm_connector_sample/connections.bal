import ballerinax/netsuite.crm;

final crm:Client crmClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
