import ballerina/log;
import ballerinax/interzoid.weatherzip;

public function main() returns error? {
    do {
        weatherzip:WeatherResponse weatherzipWeatherresponse = check weatherzipClient->getWeatherByZipCode(zip = "90210");
        log:printInfo("Weather data retrieved successfully");
    } on fail error e {
        log:printError("Error occurred", 'error = e);
        return e;
    }
}
