import ballerinax/recurly;

final recurly:Client recurlyClient = check new ({auth: {username: recurlyApiKey, password: " "}}, recurlyServiceUrl);
