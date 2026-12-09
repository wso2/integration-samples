import ballerinax/pandadoc;

final pandadoc:Client pandadocClient = check new ({auth: {token: accessToken}}, string `${serviceUrl}`);
