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

// A season's stock plan for one store and one category, as head office starts it. The ID is the run's ID:
// replen-VLC-MOTHERSDAY.
type Season record {|
    string seasonId;
    string storeId;
    string storeName;
    string season;
    string category;
    // The store manager who approves this store's recommendations, as the identity provider names them.
    string manager;
|};

// What the planning agent is asked: the first plan, or a re-plan for a shortfall the supplier left.
type PlanRequest record {|
    string seasonId;
    string storeId;
    string category;
    string season;
    int round;
    // Units still missing after the supplier's confirmation, on a re-plan, and what the supplier said.
    int shortfall;
    string supplierNote;
|};

// The agent's recommendation, after the rules in the recommend tool accepted it.
type Recommendation record {|
    string seasonId;
    int round;
    int gapUnits;
    string? transferFrom;
    int transferUnits;
    string? supplierId;
    string? supplierName;
    int orderUnits;
    decimal unitCost;
    string reason;
|};

// The store manager's answer. The quantities may be lowered before approving, never raised.
type StoreApproval record {|
    boolean approved;
    int transferUnits;
    int orderUnits;
    string note?;
|};

// The buyer's answer on an order above the buyer limit.
type BuyerApproval record {|
    boolean approved;
    string note?;
|};

type PurchaseOrder record {|
    string poId;
    string supplierId;
    int units;
    decimal value;
    int leadWeeks;
|};

// The supplier's answer to a purchase order.
type SupplierConfirmation record {|
    string poId;
    int confirmedUnits;
    string note;
|};

type SellThrough record {|
    int week;
    int sold;
    int onHand;
    boolean stockout;
|};

type SeasonResult record {|
    "CLOSED"|"NOT_APPROVED" status;
    string reason;
|};

# The data the season workflow waits for.
#
# + recommendation - The planning agent's first plan, accepted by the rules
# + replan - The plan for a supplier's shortfall
# + confirmation - The supplier's answer to the purchase order
type SeasonData record {|
    future<Recommendation> recommendation;
    future<Recommendation> replan;
    future<SupplierConfirmation> confirmation;
|};

// The planning agent's data, all for one store and one category.
type SalesHistory record {|
    string storeId;
    string category;
    record {|int year; int sold; int stocked; string? soldOutOn;|}[] seasons;
    int forecast;
|};

type StockPosition record {|
    string storeId;
    string category;
    int onHand;
    int onOrder;
    int forecast;
    int gapUnits;
    int gapPercent;
    int weeksToSeason;
|};

type NearbyStock record {|
    string locationId;
    string name;
    "store"|"dc" kind;
    int onHand;
    int ownForecast;
    // What it can give without opening its own gap; the transfer rule uses this number.
    int surplus;
|};

type SupplierTerms record {|
    string supplierId;
    string name;
    decimal unitCost;
    int leadWeeks;
    int minUnits;
|};

type Budget record {|
    string storeId;
    string category;
    decimal remaining;
|};

// One store manager talking to their assistant.
type ManagerSession record {|
    string manager;
    string storeId;
    string storeName;
|};

type ManagerMessage record {|
    string text;
|};

type SessionResult record {|
    "CLOSED" status;
    string reason;
|};

type PlannerResult record {|
    "CLOSED" status;
    string reason;
|};

type StoreRef record {|
    string storeId;
|};
