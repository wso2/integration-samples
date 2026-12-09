import ballerinax/azure.textanalytics;

final textanalytics:Client textanalyticsClient = check new ({ocpApimSubscriptionKey: textAnalyticsSubscriptionKey}, serviceUrl = textAnalyticsServiceUrl);
