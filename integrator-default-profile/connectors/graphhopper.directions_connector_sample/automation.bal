import ballerina/log;
import ballerinax/graphhopper.directions;

public function main() returns error? {
    do {
        directions:RouteResponse directionsRouteresponse = check directionsClient->getRoute(point = ["52.517037,13.388860", "52.529407,13.397634"]);
        log:printInfo(directionsRouteresponse.toString());
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
