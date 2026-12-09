import ballerinax/interzoid.currencyrate;

final currencyrate:Client currencyrateClient = check new ({license: licenseKey}, serviceUrl = string `${interzoidServiceUrl}`);
