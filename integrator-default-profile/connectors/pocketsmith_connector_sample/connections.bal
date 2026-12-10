import ballerinax/pocketsmith;

final pocketsmith:Client pocketsmithClient = check new ({auth: {xDeveloperKey: pocketsmithDeveloperKey}});
