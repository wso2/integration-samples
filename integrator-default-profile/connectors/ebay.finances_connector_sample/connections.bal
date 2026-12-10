import ballerinax/ebay.finances;

final finances:Client financesClient = check new ({auth: {token: token}}, serviceUrl);
