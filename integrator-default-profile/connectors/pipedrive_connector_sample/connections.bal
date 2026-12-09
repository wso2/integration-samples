import ballerinax/pipedrive;

final pipedrive:Client pipedriveClient = check new ({auth: {xApiToken: pipedriveApiToken}}, pipedriveServiceUrl);
