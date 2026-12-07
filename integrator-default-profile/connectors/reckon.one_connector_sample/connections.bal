import ballerinax/reckon.one;

final one:Client oneClient = check new ({auth: {token: accessToken}}, string `${serviceUrl}`);
