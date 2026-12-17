import ballerinax/spotify;

final spotify:Client spotifyClient = check new ({auth: {token: spotifyToken}}, spotifyServiceUrl);
