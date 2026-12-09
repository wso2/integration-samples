import ballerinax/commercetools.auditlog;

final auditlog:Client commercetoolsAuditlog = check new ({auth: {clientId: clientId, clientSecret: clientSecret}}, serviceUrl);
