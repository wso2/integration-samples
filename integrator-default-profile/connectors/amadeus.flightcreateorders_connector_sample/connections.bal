import ballerinax/amadeus.flightcreateorders;

final flightcreateorders:Client flightcreateordersClient = check new ({auth: {clientId, clientSecret}}, string `${serviceUrl}`);
