import ballerinax/amadeus.flightofferssearch;

final flightofferssearch:Client flightofferssearchClient = check new ({auth: {clientId: clientId, clientSecret: clientSecret}}, string `${serviceUrl}`);
