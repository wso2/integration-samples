import ballerinax/ynab;

final ynab:Client ynabClient = check new ({auth: {token: ynabAccessToken}});
