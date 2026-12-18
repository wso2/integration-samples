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

// One run per store, season and category, from the first scan ten weeks out to the season's close. The lifecycle and
// the spending rules are code; the judgement calls are the planning agent's, and people approve what it costs.
@workflow:Workflow
function seasonPlan(workflow:Context ctx, Season season, SeasonData data) returns SeasonResult|error {
    () _ = check ctx->callActivity(openSeason, {season});
    // The weekly scan: a durable timer between scans, until a gap shows or the order window closes.
    StockPosition position = check ctx->callActivity(scanStock, {season});
    int scans = 1;
    while position.gapPercent < gapThreshold && scans < scanWeeks {
        check ctx.sleep(weeks(1));
        position = check ctx->callActivity(scanStock, {season});
        scans += 1;
    }
    if position.gapPercent < gapThreshold {
        return {status: "CLOSED", reason: "The stock on hand covers the season's forecast."};
    }

    () _ = check ctx->callActivity(askPlanner, {request: {seasonId: season.seasonId, storeId: season.storeId,
        category: season.category, season: season.season, round: 1, shortfall: 0, supplierNote: ""}});
    Recommendation plan = check wait data.recommendation;
    StoreApproval approval = check storeApproval(ctx, season, plan);
    if !approval.approved {
        return {status: "NOT_APPROVED", reason: approval.note ?: "The store manager did not approve the plan."};
    }
    // The manager may lower the quantities, never raise them past what the rules accepted.
    int transferUnits = int:min(approval.transferUnits, plan.transferUnits);
    int orderUnits = int:min(approval.orderUnits, plan.orderUnits);
    if transferUnits > 0 {
        () _ = check ctx->callActivity(moveStock, {season, fromLocation: plan.transferFrom ?: "", units: transferUnits});
    }

    // Orders above the buyer limit also need the category buyer.
    decimal orderValue = <decimal>orderUnits * plan.unitCost;
    if orderUnits > 0 && orderValue > buyerLimit {
        BuyerApproval|workflow:HumanTaskError buyer = ctx->awaitHumanTask("approve-order",
                {store: season.storeName, season: season.season, supplier: plan.supplierName, units: orderUnits,
                    value: orderValue, reason: plan.reason},
                userRoles = "Buyer", title = string `Approve ${orderUnits} units from ${plan.supplierName ?: ""}`,
                description = "Orders above €10,000 need the category buyer.");
        if buyer is workflow:HumanTaskError || !buyer.approved {
            orderUnits = 0;
        }
    }
    if orderUnits == 0 {
        return {status: "CLOSED", reason: string `Moved ${transferUnits} units; no order was placed.`};
    }

    PurchaseOrder po = check ctx->callActivity(placeOrder, {season, supplierId: plan.supplierId ?: "", units: orderUnits});
    // The supplier has a deadline to confirm. No answer counts as nothing confirmed.
    [SupplierConfirmation]|error answer = ctx->await([data.confirmation], timeout = supplierDeadline);
    int confirmedUnits = answer is error ? 0 : answer[0].confirmedUnits;
    string supplierNote = answer is error ? string `${plan.supplierName ?: ""} did not confirm in time.`
        : string `${plan.supplierName ?: ""} confirmed ${confirmedUnits} of ${orderUnits}: ${answer[0].note}`;
    if confirmedUnits < orderUnits {
        // The supplier left a shortfall: the agent re-plans it, and the manager approves again.
        () _ = check ctx->callActivity(askPlanner, {request: {seasonId: season.seasonId, storeId: season.storeId,
            category: season.category, season: season.season, round: 2, shortfall: orderUnits - confirmedUnits, supplierNote}});
        Recommendation replan = check wait data.replan;
        StoreApproval second = check storeApproval(ctx, season, replan);
        int units = int:min(second.transferUnits, replan.transferUnits);
        if second.approved && units > 0 {
            () _ = check ctx->callActivity(moveStock, {season, fromLocation: replan.transferFrom ?: "", units});
        }
    }

    // Delivery: a durable timer for the supplier's lead time, then the goods-in at the store.
    check ctx.sleep(weeks(po.leadWeeks));
    () _ = check ctx->callActivity(receiveDelivery, {season, poId: po.poId, units: confirmedUnits});

    // The season itself: sell-through every week, the last one the peak week.
    int stockouts = 0;
    foreach int week in 1 ... sellWeeks {
        check ctx.sleep(weeks(1));
        SellThrough sales = check ctx->callActivity(trackSellThrough, {season, week});
        if sales.stockout {
            stockouts += 1;
        }
    }
    string summary = check ctx->callActivity(closeSeason, {season});
    return {status: "CLOSED", reason: stockouts == 0 ? string `${summary} No stockout in peak week.` : summary};
}

// The store manager approves; no answer within the approval window goes to the area manager.
function storeApproval(workflow:Context ctx, Season season, Recommendation rec) returns StoreApproval|error {
    map<json> details = {store: season.storeName, season: season.season, gapUnits: rec.gapUnits,
        transferFrom: rec.transferFrom, transferUnits: rec.transferUnits, supplier: rec.supplierName,
        orderUnits: rec.orderUnits, orderValue: <decimal>rec.orderUnits * rec.unitCost, reason: rec.reason};
    string title = rec.round == 1 ? string `Approve the ${season.season} stock plan` : "Approve the re-plan";
    StoreApproval|workflow:HumanTaskError answer = ctx->awaitHumanTask(string `store-approval-${rec.round}`, details,
            users = season.manager, userRoles = (), administratorRoles = "AreaManager", title = title,
            description = "Lower the quantities if needed, then approve.", timeout = approvalTimeout);
    if answer is workflow:HumanTaskTimeoutError {
        answer = ctx->awaitHumanTask(string `escalated-approval-${rec.round}`, details, userRoles = "AreaManager",
                title = string `Escalated: ${title} for ${season.storeName}`,
                description = "The store manager did not answer within 48 hours.");
    }
    if answer is workflow:HumanTaskError {
        return {approved: false, transferUnits: 0, orderUnits: 0, note: answer.message()};
    }
    return answer;
}

function weeks(int count) returns workflow:Duration => {seconds: <decimal>(count * secondsPerWeek)};
