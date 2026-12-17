import ballerinax/graphhopper.directions;

final directions:Client directionsClient = check new ({'key: graphhopperDirectionsApiKey}, serviceUrl = graphhopperDirectionsServiceUrl);
