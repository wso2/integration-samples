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


import ballerina/workflow;

// The grid side: a breakdown agent finds the fault, isolates it, sends a crew and re-energises the line.

@workflow:Activity
function assessFault(string breakdownId, string feederId) returns FaultAssessment|error {
    FaultAssessment assessment = check gridClient->post("/oms/assess", {caseId: breakdownId, feederId});
    return assessment;
}

@workflow:Activity
function planSwitching(string breakdownId, string feederId) returns SwitchingPlan|error {
    SwitchingPlan plan = check gridClient->post("/scada/switching-plan", {caseId: breakdownId, feederId});
    return plan;
}

@workflow:Activity
function notifyCustomers(string breakdownId, string feederId, string message) returns error? {
    json _ = check gridClient->post("/crm/notify", {caseId: breakdownId, feederId, message});
}

@workflow:Activity
function dispatchCrew(string breakdownId, string feederId, string faultLocation) returns CrewDispatch|error {
    CrewDispatch dispatch = check gridClient->post("/wfm/dispatch", {caseId: breakdownId, feederId, faultLocation});
    return dispatch;
}

@workflow:Activity
function restoreLine(string breakdownId, string feederId, string action) returns error? {
    json _ = check gridClient->post("/scada/restore", {caseId: breakdownId, feederId, action});
}

// The customer side: a customer agent reads the feeder's status and reports an outage the grid has not seen.

@workflow:Activity
function outageStatus(string feederId) returns OutageStatus|error {
    OutageStatus status = check gridClient->post("/oms/status", {feederId});
    return status;
}

@workflow:Activity
function reportOutage(string customerId, string feederId) returns string|error {
    json _ = check gridClient->post("/oms/report", {customerId, feederId});
    OutageSignal signal = {breakdownId: string `breakdown-feeder-${feederId}`, feederId,
        channel: "customer", noticedAt: "reported by a customer"};
    return breakdownAgent.runWithId(signal.breakdownId, "Restore power on this feeder", signal,
            ifRunning = workflow:USE_EXISTING);
}
