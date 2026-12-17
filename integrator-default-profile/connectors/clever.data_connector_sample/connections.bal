import ballerinax/clever.data;

final data:Client dataClient = check new ({auth: {token: cleverDataToken}}, string `${cleverDataServiceUrl}`);
