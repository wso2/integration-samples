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

listener http:Listener httpDefaultListener = http:getDefaultListener();

service /loans on httpDefaultListener {
    resource function post .(@http:Payload LoanApplication payload) returns json|error {
        do {
            string workflowId = check workflow:run(loanWorkflow, payload);
            return workflowId;
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

    resource function post [string id]/funds(@http:Payload FundsRelease payload) returns json|error {
        do {
            check workflow:sendData(loanWorkflow, id, "fundsRelease", payload);
        } on fail error err {
            // handle error
            return error("unhandled error", err);
        }
    }

}
