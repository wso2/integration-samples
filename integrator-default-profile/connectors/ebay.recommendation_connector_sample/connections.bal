import ballerinax/ebay.recommendation;

final recommendation:Client recommendationClient = check new ({auth: {refreshToken: recommendationRefreshToken, clientId: recommendationClientId, clientSecret: recommendationClientSecret}});
