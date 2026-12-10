import ballerinax/karbon;

final karbon:Client karbonClient = check new ({authorization: apiAuthorization, accessKey: apiAccessKey}, serviceUrl = serviceUrl);
