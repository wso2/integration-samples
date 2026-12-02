import ballerina/ai;
import ballerinax/ai.wso2.integration;

final ai:InMemoryShortTermMemoryStore helpdeskMemoryStore = check new (size = 20);
final ai:ShortTermMemory helpdeskMemory = check new (store = helpdeskMemoryStore);
final ai:InMemoryShortTermMemoryStore approvalMemoryStore = check new (size = 20);
final ai:ShortTermMemory approvalMemory = check new (store = approvalMemoryStore);

// Matching articles score about 0.5-0.7 with OpenAI embeddings, so the 0.7 default would drop most of them.
final integration:CloudKnowledgeBase helpdeskKnowledgeBase = check new (helpdeskKnowledgeBase_ServiceURL,
    {auth: {apiKey: helpdeskKnowledgeBase_APIKey}}, minSimilarityThreshold = 0.4);
