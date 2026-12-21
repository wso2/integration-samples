import ballerinax/netsuite.inventory;

final inventory:Client inventoryClient = check new ({accountId: accountId, auth: {clientId: clientId, certificateId: certificateId, privateKey: {path: privateKeyPath}}});
