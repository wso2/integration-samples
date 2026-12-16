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
final workflow:DurableAgent loanAgent = check new ({
    systemPrompt: {
        role: string `Loan underwriting assistant`,
        instructions: string `Check the credit score with checkCredit. Only if the score is 650 or more, pay out with payOut, passing the score. Otherwise decline. End with a one-line summary.`
    },
    model: wso2ModelProvider,
    inputType: LoanApplication,
    activities: [
        checkCredit,
        {activity: payOut, approvalPolicy: {userRoles: "Underwriter"}}
    ]
});
