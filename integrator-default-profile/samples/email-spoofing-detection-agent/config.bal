# OAuth 2.0 client ID of the Google Cloud app that has the Gmail API enabled.
configurable string gmailClientId = ?;
# OAuth 2.0 client secret of the Google Cloud app that has the Gmail API enabled.
configurable string gmailClientSecret = ?;
# OAuth 2.0 refresh token with the gmail.readonly and pubsub scopes for the mailbox to monitor.
configurable string gmailRefreshToken = ?;
# API key from ipqualityscore.com, used to look up the reputation (fraud score) of the sender IP address.
configurable string ipQualityScoreApiKey = ?;
# ID of the Google Cloud project where the Gmail trigger creates its Pub/Sub topic and subscription.
configurable string gcpProject = ?;
# Public HTTPS URL that forwards to port 8090 of this integration. Pub/Sub pushes Gmail notifications to it.
configurable string gmailCallbackUrl = ?;
