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

// The season's steps: each one a call to the store systems.

@workflow:Activity
function openSeason(Season season) returns error? {
    json _ = check storeClient->post("/seasons/open", season);
}

@workflow:Activity
function scanStock(Season season) returns StockPosition|error {
    return storeClient->post("/stock/scan", {storeId: season.storeId, category: season.category});
}

// Hands the planning agent of the store a plan request. Its answer comes back to the season through recommend.
@workflow:Activity
function askPlanner(PlanRequest request) returns error? {
    string agentId = check planningAgent.runWithId(string `planner-${request.storeId}`, "Plan this store's seasonal stock",
            {storeId: request.storeId}, ifRunning = workflow:USE_EXISTING);
    string _ = check planningAgent.sendData(agentId, "plan", request);
}

@workflow:Activity
function moveStock(Season season, string fromLocation, int units) returns error? {
    json _ = check storeClient->post("/transfers", {seasonId: season.seasonId, fromLocation, toStore: season.storeId,
        category: season.category, units});
}

@workflow:Activity
function placeOrder(Season season, string supplierId, int units) returns PurchaseOrder|error {
    return storeClient->post("/orders", {seasonId: season.seasonId, storeId: season.storeId, category: season.category,
        supplierId, units});
}

@workflow:Activity
function receiveDelivery(Season season, string poId, int units) returns error? {
    json _ = check storeClient->post("/deliveries", {seasonId: season.seasonId, poId, units});
}

@workflow:Activity
function trackSellThrough(Season season, int week) returns SellThrough|error {
    return storeClient->post("/sell-through", {seasonId: season.seasonId, week});
}

@workflow:Activity
function closeSeason(Season season) returns string|error {
    record {|string summary;|} closed = check storeClient->post("/seasons/close", {seasonId: season.seasonId});
    return closed.summary;
}

// The planning agent's tools: read the store's data, then recommend. The rules live in recommend, not in the prompt.

@workflow:Activity
function salesHistory(string storeId, string category) returns SalesHistory|error {
    return storeClient->post("/sales/history", {storeId, category});
}

@workflow:Activity
function stockPosition(string storeId, string category) returns StockPosition|error {
    return storeClient->post("/stock/scan", {storeId, category});
}

@workflow:Activity
function nearbyStock(string storeId, string category) returns NearbyStock[]|error {
    return storeClient->post("/stock/nearby", {storeId, category});
}

@workflow:Activity
function supplierTerms(string category) returns SupplierTerms[]|error {
    return storeClient->post("/suppliers", {category});
}

@workflow:Activity
function remainingBudget(string storeId, string category) returns Budget|error {
    return storeClient->post("/budget", {storeId, category});
}

// Checks the recommendation against the rules and hands it to the season. A broken rule comes back to the agent as
// an error that says which one, so it can correct the plan.
@workflow:Activity
function recommend(string seasonId, string storeId, string category, int round, string? transferFrom,
        int transferUnits, string? supplierId, int orderUnits, string reason) returns string|error {
    StockPosition position = check stockPosition(storeId, category);
    int needed = round == 1 ? position.gapUnits : check shortfallOf(seasonId);
    if transferUnits + orderUnits > needed {
        return error(string `The plan covers ${transferUnits + orderUnits} units but only ${needed} are needed.`);
    }
    // Stock moves only from a location with real surplus, so one gap is not fixed by opening another.
    if transferUnits > 0 {
        NearbyStock[] nearby = check nearbyStock(storeId, category);
        NearbyStock[] matches = nearby.filter(n => n.locationId == transferFrom);
        if matches.length() == 0 || transferUnits > matches[0].surplus {
            int surplus = matches.length() == 0 ? 0 : matches[0].surplus;
            return error(string `${transferFrom ?: "That location"} has a surplus of ${surplus} units; it cannot give ${transferUnits}.`);
        }
    }
    decimal unitCost = 0;
    string? supplierName = ();
    if orderUnits > 0 {
        SupplierTerms[] terms = (check supplierTerms(category)).filter(s => s.supplierId == supplierId);
        if terms.length() == 0 {
            return error(string `There is no supplier ${supplierId ?: ""} for ${category}.`);
        }
        if terms[0].leadWeeks > position.weeksToSeason {
            return error(string `${terms[0].name} needs ${terms[0].leadWeeks} weeks; the season starts in ${position.weeksToSeason}.`);
        }
        // The category's remaining budget is a hard limit.
        Budget budget = check remainingBudget(storeId, category);
        if <decimal>orderUnits * terms[0].unitCost > budget.remaining {
            return error(string `The order costs €${<decimal>orderUnits * terms[0].unitCost}; the budget left is €${budget.remaining}.`);
        }
        unitCost = terms[0].unitCost;
        supplierName = terms[0].name;
    }
    Recommendation rec = {seasonId, round, gapUnits: needed, transferFrom, transferUnits, supplierId, supplierName,
        orderUnits, unitCost, reason};
    json _ = check storeClient->post("/recommendations", rec);
    check workflow:sendData(seasonPlan, seasonId, round == 1 ? "recommendation" : "replan", rec);
    return "Accepted. The store manager has it for approval.";
}

isolated function shortfallOf(string seasonId) returns int|error {
    record {|int shortfall;|} open = check storeClient->post("/orders/shortfall", {seasonId});
    return open.shortfall;
}

// The manager assistant's tools: each answers for the manager's own store only.

@workflow:Activity
function storePlan(string manager) returns json|error {
    return storeClient->post("/managers/plan", {manager});
}

@workflow:Activity
function storeSales(string manager) returns SalesHistory|error {
    return storeClient->post("/managers/sales", {manager});
}
