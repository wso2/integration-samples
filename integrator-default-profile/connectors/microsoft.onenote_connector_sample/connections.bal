import ballerinax/microsoft.onenote;

final onenote:Client onenoteClient = check new ({auth: {token: onenoteToken}}, onenoteServiceUrl);
