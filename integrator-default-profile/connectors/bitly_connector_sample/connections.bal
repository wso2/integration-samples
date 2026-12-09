import ballerinax/bitly;

final bitly:Client bitlyClient = check new ({auth: {token: token}}, string `${serviceUrl}`);
