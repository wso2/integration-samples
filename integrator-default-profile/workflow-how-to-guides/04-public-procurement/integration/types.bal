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

// A tender as the procuring agency publishes it. The tender ID is the tender workflow's ID.
type Tender record {|
    string tenderId;
    string agency;
    string title;
    int quantity;
    string[] requiredDocuments;
    // 14 days each in a real tender; shortened for the demo.
    workflow:Duration bidWindow;
    workflow:Duration standstill;
|};

// A sealed bid, as the portal hands it over after the closing time.
type Bid record {|
    string bidId;
    string supplierId;
    string supplierName;
    decimal price;
    int deliveryWeeks;
    string[] documents;
|};

// What the evaluation agent starts with: the tender's terms and the opened bids. No supplier chats.
type Evaluation record {|
    string tenderId;
    string title;
    int quantity;
    string[] requiredDocuments;
    Bid[] bids;
|};

// The public registers: tax compliance and the debarment list.
type SupplierCheck record {|
    string supplierId;
    boolean taxCompliant;
    boolean debarred;
    string? debarmentReason;
|};

// What the evaluation sends back to the tender: an approved award, or no award.
type AwardDecision record {|
    boolean awarded;
    string? supplierId;
    string? supplierName;
    decimal? price;
    string reason;
|};

type EvaluationResult record {|
    "AWARD_RECOMMENDED"|"NO_AWARD" status;
    string reason;
|};

type TenderResult record {|
    "CONTRACT_SIGNED"|"NO_AWARD"|"NO_BIDS" status;
    string reason;
|};

// One supplier on one tender: the only supplier data a bid assistant holds.
type SupplierSession record {|
    string supplierId;
    string name;
    string tenderId;
|};

// What any supplier may read about a tender.
type TenderDocuments record {|
    string tenderId;
    string title;
    int quantity;
    string[] requiredDocuments;
    string closesAt;
    string[] terms;
|};

// The supplier's own draft bid, kept by the portal until it is submitted.
type BidDraft record {|
    string supplierId;
    string tenderId;
    decimal price;
    int deliveryWeeks;
    string[] documents;
    string[] missingDocuments;
|};

type BidReceipt record {|
    string bidId;
    boolean sealed;
|};

type SupplierMessage record {|
    string text;
|};

type SessionResult record {|
    "CLOSED" status;
    string reason;
|};

# The data the tender workflow waits for: the award decision, after the accounting officer approves it.
type TenderProcessData record {|
    future<AwardDecision> decision;
|};
