import ballerinax/amadeus.flightoffersprice;

final flightoffersprice:Client flightofferspriceClient = check new ({auth: {clientId: clientId, clientSecret: clientSecret}}, string `${serviceUrl}`);
