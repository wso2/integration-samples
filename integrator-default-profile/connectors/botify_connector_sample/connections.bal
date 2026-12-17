import ballerinax/botify;

final botify:Client botifyClient = check new ({authorization: apiToken}, serviceUrl = serviceUrl);
