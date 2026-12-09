import ballerinax/sakari.sms;

final sms:Client smsClient = check new ({auth: {clientId: clientId, clientSecret: clientSecret}}, serviceUrl);
