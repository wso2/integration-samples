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


import ballerina/log;
import ballerina/mqtt;
import ballerina/workflow;

listener mqtt:Listener streetLights = new (mqttBrokerUrl, "outage-restoration", "streetlights/+/fault");

service on streetLights {
    remote function onMessage(mqtt:Message message) returns error? {
        StreetLightFault fault = check (check string:fromBytes(message.payload)).fromJsonStringWithType(StreetLightFault);
        // Only a lost supply is an outage: every light on the feeder reports it, the first starts the breakdown agent
        // and the rest join it. Anything else, such as a lamp fault, goes to maintenance.
        if fault.errorCode == "NO_SUPPLY" {
            OutageSignal signal = {breakdownId: string `breakdown-feeder-${fault.feederId}`, feederId: fault.feederId,
                channel: "street lights", noticedAt: fault.location};
            _ = check breakdownAgent.runWithId(signal.breakdownId, "Restore power on this feeder", signal,
                    ifRunning = workflow:USE_EXISTING);
        } else {
            log:printInfo("Not an outage", lightId = fault.lightId, errorCode = fault.errorCode);
        }
    }
}
