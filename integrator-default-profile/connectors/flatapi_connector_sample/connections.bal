import ballerinax/flatapi;

final flatapi:Client flatapiClient = check new ({auth: {token: flatAccessToken}});
