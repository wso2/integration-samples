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

service /customers on httpDefaultListener {
    // A customer writes: their own agent answers. It starts with the first message and stays for the next ones.
    resource function post [string customerId]/chat(@http:Payload CustomerMessage payload) returns string|error {
        CustomerSession customer = check gridClient->post("/crm/customer", {customerId});
        string sessionId = check customerAgent.runWithId(string `customer-${customerId}`, "Help this customer", customer,
                ifRunning = workflow:USE_EXISTING);
        string token = check customerAgent.sendData(sessionId, "chat", payload.text);
        return customerAgent.waitForDataResult(sessionId, token);
    }
}

service /breakdowns on httpDefaultListener {
    resource function post [string breakdownId]/crew\-report(@http:Payload CrewReport payload) returns error? {
        _ = check breakdownAgent.sendData(breakdownId, "crewReport", payload);
    }
}
