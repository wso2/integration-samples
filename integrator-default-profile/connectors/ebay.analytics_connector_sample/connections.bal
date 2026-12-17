import ballerinax/ebay.analytics;

final analytics:Client analyticsClient = check new ({auth: {token: analyticsToken}}, serviceUrl);
