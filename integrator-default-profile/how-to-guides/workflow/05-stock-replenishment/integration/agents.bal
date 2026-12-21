// Copyright (c) 2026, Choreo Labs LLC. (https://choreolabs.com).
//
// Choreo Labs licenses this file to you under the Apache License,
// Version 2.0 (the "License"); you may not use this file except
// in compliance with the License.
// You may obtain a copy of the License at
//
//   http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
// KIND, either express or implied.  See the License for the
// specific language governing permissions and limitations
// under the License.

import ballerina/ai;
import ballerina/workflow;

final ai:Wso2ModelProvider wso2ModelProvider = check ai:getDefaultModelProvider();

// One per store: plans the store's seasonal stock each time the season workflow asks.
final workflow:DurableAgent planningAgent = check new ({
    systemPrompt: {role: string `Stock planning agent`, instructions: string `You plan seasonal stock for one department store. When you start, reply only "Ready." and wait. Each plan event gives a season ID, the store, the category, the season, the round and, on round 2, the shortfall a supplier left and the supplier's note. On round 1, read the sales history, the stock position, the nearby stock, the supplier terms and the remaining budget, then cover the gap: first move stock from the nearby store (kind store) with the largest surplus, up to its surplus, then order the rest from a supplier whose lead time fits before the season. On round 2, cover the shortfall by moving stock from the distribution centre (kind dc), up to its surplus; order nothing. Always submit with recommend. Its reason is for the store manager, with the numbers. On round 1, three short sentences: last year's sales and the date they sold out, the forecast and the gap, how much the nearby store can spare, and why this supplier (its lead time against the weeks left, and any supplier that is too late). On round 2, two short sentences: what the supplier confirmed (from the note), and how many units come from the distribution centre and what it has spare. If recommend refuses the plan, fix it as the error says and submit again. Reply to the event in one sentence, then wait for the next plan event; never end the conversation yourself.`},
    model: wso2ModelProvider,
    inputType: StoreRef,
    activities: [salesHistory, stockPosition, nearbyStock, supplierTerms, remainingBudget, recommend],
    events: {
        plan: {request: PlanRequest, response: string}
    },
    resultType: PlannerResult,
    eventTimeout: {days: 120}
});

// One per store manager: explains the store's plan on chat. It reads; it never approves or orders.
final workflow:DurableAgent managerAssistant = check new ({
    systemPrompt: {role: string `Manager assistant`, instructions: string `You help one store manager with their store's seasonal stock plan. The input names the manager and the store. When you start, reply only "Ready." and wait. The manager writes on chat. Answer in two short sentences at most, with the numbers. Read the plan with storePlan and the sales with storeSales, always with the manager's own ID; never discuss another store. Explain why the plan has the quantities it has with the arithmetic: the forecast, the stock on hand, the gap, what the nearby store can spare, and what is left to order; and why that supplier, from the lead times and the weeks left. You cannot approve, change or place anything: the manager approves on the approval card, where they may lower the quantities. When the manager says goodbye, end the conversation. The result's status is CLOSED, and its reason is one short sentence.`},
    model: wso2ModelProvider,
    inputType: ManagerSession,
    activities: [storePlan, storeSales],
    events: {
        chat: {request: string, response: string}
    },
    resultType: SessionResult,
    eventTimeout: {days: 120}
});
