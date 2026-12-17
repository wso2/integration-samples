import ballerinax/ebay.listing;

final listing:Client listingClient = check new ({auth: {token: accessToken}}, string `${serviceUrl}`);
