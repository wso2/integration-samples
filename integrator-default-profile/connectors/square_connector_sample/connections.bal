import ballerinax/square;

final square:Client squareClient = check new ({auth: {token: squareAccessToken}}, squareServiceUrl);
