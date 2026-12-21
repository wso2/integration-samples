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

configurable string portalUrl = "http://portal:8090";

// One week of the season, in seconds. A real week by default; a few seconds in the demo.
configurable int secondsPerWeek = 604800;
// How long the store manager has before the area manager decides. 48 hours by default.
configurable workflow:Duration approvalTimeout = {hours: 48};
// A gap this large, in percent of the forecast, starts a recommendation.
configurable int gapThreshold = 10;
// Weekly scans before the order window closes, and the season's selling weeks.
configurable int scanWeeks = 4;
configurable int sellWeeks = 4;
// How long a supplier has to confirm a purchase order. No answer counts as nothing confirmed.
configurable workflow:Duration supplierDeadline = {days: 7};
// Orders above this value also need the category buyer.
configurable decimal buyerLimit = 10000;
