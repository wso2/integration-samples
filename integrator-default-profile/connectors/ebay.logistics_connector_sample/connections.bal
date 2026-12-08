import ballerinax/ebay.logistics;

final logistics:Client ebay = check new ({auth: {token: accessToken}}, string `${serviceUrl}`);
