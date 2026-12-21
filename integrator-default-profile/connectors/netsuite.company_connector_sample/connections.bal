import ballerinax/netsuite.company;

final company:Client companyClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
