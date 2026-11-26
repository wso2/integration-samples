import ballerina/ai;
import ballerinax/ai.wso2.integration;

final ai:InMemoryShortTermMemoryStore helpdeskMemoryStore = check new (size = 20);
final ai:ShortTermMemory helpdeskMemory = check new (store = helpdeskMemoryStore);

final integration:CloudKnowledgeBase helpdeskKnowledgeBase = check new (helpdeskKnowledgeBase_ServiceURL,
    {auth: {apiKey: helpdeskKnowledgeBase_APIKey}});
