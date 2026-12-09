import ballerinax/ebay.negotiation;

final negotiation:Client negotiationClient = check new ({auth: {token: accessToken}});
