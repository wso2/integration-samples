import ballerinax/zuora.revenue;

final revenue:Client revenueClient = check new ({auth: {username: revenueUsername, password: revenuePassword}}, revenueServiceUrl);
