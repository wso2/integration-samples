import ballerinax/cloudmersive.validate;

final validate:Client validateClient = check new ({apikey: apikey}, serviceUrl = string `${serviceUrl}`);
