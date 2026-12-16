import ballerinax/huggingface.tgi;

final tgi:Client tgiClient = check new ({
    auth: {
        token: hfToken
    }
}, serviceUrl);
