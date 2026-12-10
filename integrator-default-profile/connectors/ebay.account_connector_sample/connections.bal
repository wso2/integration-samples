import ballerinax/ebay.account;

final account:Client accountClient = check new ({auth: {token: accessToken}}, string `${serviceUrl}`);
