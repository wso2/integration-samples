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

import ballerina/http;
import ballerina/workflow;
import ballerina/workflow.management.rest as _;

listener http:Listener httpDefaultListener = http:getDefaultListener();

service /seasons on httpDefaultListener {
    // Head office starts a store's season plan. The ID names the store and season, so starting twice never opens two.
    resource function post .(@http:Payload Season season) returns string|error {
        return workflow:runWithId(seasonPlan, season.seasonId, season, ifRunning = workflow:USE_EXISTING);
    }

    // A supplier answers a purchase order.
    resource function post [string seasonId]/confirmations(@http:Payload SupplierConfirmation confirmation)
            returns error? {
        check workflow:sendData(seasonPlan, seasonId, "confirmation", confirmation);
    }
}

service /managers on httpDefaultListener {
    // A store manager writes: their own assistant answers. It starts with the first message.
    resource function post [string managerId]/chat(@http:Payload ManagerMessage payload) returns string|error {
        ManagerSession session = check storeClient->post("/managers/session", {managerId});
        string sessionId = check managerAssistant.runWithId(string `assistant-${managerId}`, "Help this store manager",
                session, ifRunning = workflow:USE_EXISTING);
        string token = check managerAssistant.sendData(sessionId, "chat", payload.text);
        return managerAssistant.waitForDataResult(sessionId, token);
    }
}
