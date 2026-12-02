import ballerinax/constantcontact;

final constantcontact:Client constantcontactClient = check new ({auth: {token: constantContactAccessToken}}, constantContactServiceUrl);
