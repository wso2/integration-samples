import ballerinax/themoviedb;

final themoviedb:Client themoviedbClient = check new ({auth: {token: themoviedbToken}}, themoviedbServiceUrl);
