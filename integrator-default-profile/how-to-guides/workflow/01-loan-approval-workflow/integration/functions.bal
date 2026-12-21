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
import ballerina/workflow;

@workflow:Activity
function validate(LoanApplication application) returns error? {
    if application.amount <= 0d {
        return error("The amount must be more than zero");
    } else {
        return;
    }
}

@workflow:Activity
function checkCredit(LoanApplication application) returns int|error {
    return 712;
}

@workflow:Activity
function transfer(LoanApplication application) returns error? {
}

@workflow:Activity
function notify(LoanApplication application) returns error? {
    log:printInfo("Applicant notified");
}
