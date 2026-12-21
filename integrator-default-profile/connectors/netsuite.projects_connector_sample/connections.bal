import ballerinax/netsuite.projects;

final projects:Client projectsClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
