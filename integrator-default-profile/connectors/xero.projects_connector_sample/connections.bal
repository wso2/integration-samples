import ballerinax/xero.projects;

final projects:Client projectsClient = check new ({auth: {clientId: projectsClientId, clientSecret: projectsClientSecret, refreshToken: projectsRefreshToken}}, projectsServiceUrl);
