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

// One per breakdown: the grid side of the outage, from the first report to the line back on.
final workflow:DurableAgent breakdownAgent = check new ({
    systemPrompt: {role: string `Breakdown agent`, instructions: string `You restore power after a breakdown on a feeder. The input names the breakdown, the feeder, how it was noticed (by the street lights or by a customer) and where. Assess the fault with assessFault. Plan the switching with planSwitching. Tell every customer on the feeder once with notifyCustomers, in your own words, for example: "We have found the fault on your line and a crew is on the way." Dispatch a crew with dispatchCrew to the faultLocation that assessFault returned, not to where the outage was noticed. Then wait for the crew's report on crewReport. If the line is clear, re-energise the feeder with restoreLine, with the action "Re-energise", then tell every customer on the feeder that power is back on. If the line is not clear, or the operator rejects restoreLine, keep the feeder isolated and tell the customers the repair continues. The result's status is RESTORED or NOT_RESTORED, and its reason is one short sentence.`},
    model: wso2ModelProvider,
    inputType: OutageSignal,
    activities: [
        assessFault,
        planSwitching,
        notifyCustomers,
        // If the workforce system fails, an operator decides: run the call again, or let it fail.
        {activity: dispatchCrew, retryPolicy: {userRoles: "Operator", title: "Crew dispatch failed"}},
        {activity: restoreLine, approvalPolicy: {userRoles: "Operator"}}
    ],
    events: {
        crewReport: {request: CrewReport, cardinality: workflow:SINGLE_EVENT}
    },
    resultType: OutageResult,
    eventTimeout: {days: 2}
});

// One per customer: answers that customer only, from the feeder's status; it never sees another customer's data.
final workflow:DurableAgent customerAgent = check new ({
    systemPrompt: {role: string `Customer agent`, instructions: string `You help one customer of Riverside Power with power cuts. The input is that customer: their ID, name, address and feeder. When you start, reply only "Ready." and wait. The customer writes to you on chat. Answer by name, in one or two short sentences. Read their feeder's status with outageStatus for every message: it changes, so never answer from an earlier status. If the customer says their power is out, report it with reportOutage: it starts the work on their feeder, or adds the report to the work already going on. Tell them what is happening: the stage, the crew and its ETA. The ETA is when the crew arrives, not when power is back. Never guess times that the status does not give. When the customer says goodbye, end the conversation. The result's status is CLOSED, and its reason is one short sentence.`},
    model: wso2ModelProvider,
    inputType: CustomerSession,
    activities: [outageStatus, reportOutage],
    events: {
        chat: {request: string, response: string}
    },
    resultType: SessionResult,
    eventTimeout: {hours: 12}
});
