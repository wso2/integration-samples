import ballerinax/cloudmersive.virusscan;

final virusscan:Client virusscanClient = check new ({apikey: apiKey}, serviceUrl = string `${serviceUrl}`);
