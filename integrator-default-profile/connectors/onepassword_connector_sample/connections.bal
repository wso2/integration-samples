import ballerinax/onepassword;

final onepassword:Client onepasswordClient = check new ({auth: {token: connectToken}}, string `${connectServerUrl}`);
