import ballerinax/ebay.metadata;

final metadata:Client metadataClient = check new ({auth: {clientId: ebayAppId, clientSecret: ebayCertId}});
