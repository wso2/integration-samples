import ballerinax/apple.appstore;

final appstore:Client appstoreClient = check new ({auth: {token: appStoreConnectToken}}, string `${serviceUrl}`);
