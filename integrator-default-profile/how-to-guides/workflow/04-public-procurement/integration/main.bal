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

service /tenders on httpDefaultListener {
    // The agency publishes a tender: its ID is the run's ID, so publishing twice never opens two tenders.
    resource function post .(@http:Payload Tender tender) returns string|error {
        return workflow:runWithId(tenderProcess, tender.tenderId, tender, ifRunning = workflow:USE_EXISTING);
    }

    // A supplier writes about a tender: their own bid assistant answers. It starts with the first message.
    resource function post [string tenderId]/suppliers/[string supplierId]/chat(@http:Payload SupplierMessage payload)
            returns string|error {
        SupplierSession session = check portalClient->post("/registry/supplier", {supplierId, tenderId});
        string sessionId = check bidAssistant.runWithId(string `bid-${tenderId}-${supplierId}`, "Help this supplier bid",
                session, ifRunning = workflow:USE_EXISTING);
        string token = check bidAssistant.sendData(sessionId, "chat", payload.text);
        return bidAssistant.waitForDataResult(sessionId, token);
    }
}
