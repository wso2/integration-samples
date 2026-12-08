import ballerinax/ebay.inventory;

final inventory:Client inventoryClient =check new ({auth: {token: accessToken}}, string `${serviceUrl}`);
