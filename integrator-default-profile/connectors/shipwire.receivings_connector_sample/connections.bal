import ballerinax/shipwire.receivings;

final receivings:Client receivingsClient = check new ({auth: {username: shipwireUsername, password: shipwirePassword}}, string `${shipwireServiceUrl}`);
