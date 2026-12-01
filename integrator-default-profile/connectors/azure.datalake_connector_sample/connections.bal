import ballerinax/azure.datalake;

final datalake:Client datalakeClient = check new ({auth: {clientId: datalakeClientId, clientSecret: datalakeClientSecret, refreshToken: datalakeRefreshToken, refreshUrl: string `https://login.microsoftonline.com/${datalakeTenantId}/oauth2/v2.0/token`, scopes: ["https://storage.azure.com/user_impersonation", "offline_access"]}}, string `https://${datalakeStorageAccount}.dfs.core.windows.net`);
