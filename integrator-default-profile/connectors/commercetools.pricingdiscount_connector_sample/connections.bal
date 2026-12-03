import ballerinax/commercetools.pricingdiscount;

final pricingdiscount:Client pricingdiscountClient = check new ({auth: {clientId: clientId, clientSecret: clientSecret}}, serviceUrl);
