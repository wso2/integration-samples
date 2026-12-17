import ballerinax/runzero;

final runzero:Client runzeroClient = check new ({auth: {token: runzeroApiToken}});
