import ballerinax/shortcut;

final shortcut:Client shortcutClient = check new ({shortcutToken: shortcutToken}, serviceUrl = string `${serviceUrl}`);
