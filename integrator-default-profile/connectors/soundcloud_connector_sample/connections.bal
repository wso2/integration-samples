import ballerinax/soundcloud;

final soundcloud:Client soundcloudClient = check new ({auth: {token: soundcloudAccessToken}});
