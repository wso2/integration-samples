import ballerinax/interzoid.weatherzip;

final weatherzip:Client weatherzipClient = check new ({license: weatherzipLicense}, serviceUrl = weatherzipServiceUrl);
