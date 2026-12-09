import ballerinax/docusign.dsesign;

final dsesign:Client dsesignClient = check new ({auth: {token: accessToken}}, string `${serviceUrl}`);
