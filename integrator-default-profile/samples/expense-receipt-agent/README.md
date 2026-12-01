# Expense Receipt Agent

## Description

An expense claim process run by a durable AI agent in WSO2 Integrator. An employee files a claim over HTTP and uploads a photo of the bill. The agent reads the bill image, checks it against the expense policy, and asks the employee about anything the policy needs that is missing, such as who attended a client dinner. It then hands its assessment to a manager through a human task. After the manager approves, the payment itself waits for a separate finance review before it runs.

This sample shows the parts of a durable agent working together:

- **Events**: the agent pauses until the employee uploads the bill, and again until the employee answers a question.
- **A human task**: the manager approves or rejects the claim with the agent's assessment in front of them.
- **An approval policy on an activity**: the `payClaim` activity is held for the FINANCE role, so no payment runs without a person releasing it.
- **Tools for arithmetic**: the model never computes an amount itself. It uses the `subtract` and `perPerson` activities.

The [Claim Approval Agent](../claim-approval-agent) sample shows a simpler durable agent with one conditional approval and no document input.

## Prerequisites

- WSO2 Integrator, with the default WSO2 model provider configured. In WSO2 Integrator, run the **Configure default WSO2 model provider** command. It adds the provider's settings to `Config.toml`. The same provider reads the bill image, so it needs a model that accepts images.
- To keep running agents across restarts, a Temporal server, such as one started with `temporal server start-dev`. To try the sample without one, use the in-memory mode shown below.

## Configuration

Provide the configuration through a `Config.toml` file in the project root:

```toml
# Folder that holds the bill images. Defaults to "bills", which contains a sample bill.
billDir = "bills"
# Port of the claims HTTP service. Defaults to 9090.
claimsPort = 9090

# Added by the "Configure default WSO2 model provider" command.
[ballerina.ai.wso2ProviderConfig]
serviceUrl = "<SERVICE_URL>"
accessToken = "<ACCESS_TOKEN>"

# Runs the workflow engine inside the integration, so no server is needed. State lasts only
# while the integration runs. Remove this section to connect to a Temporal server on localhost:7233.
[ballerina.workflow]
mode = "IN_MEMORY"

# The management REST API serves the human tasks and activity reviews on port 8234.
# Authentication is off for this sample, so any caller can set its roles with the
# `x-user-roles` header. Do not run it this way in production.
[ballerina.workflow.management.rest]
port = 8234
enableBasicAuth = false
```

> **Note:** The access token of the default WSO2 model provider expires one hour after it is issued. The **Run** button gets a new token each time it starts the integration.

## Usage Instructions

The sample bill, `bills/dinner-bill.jpg`, is a dinner for two at a restaurant. It totals LKR 28,101.70, and LKR 6,700.00 of it is alcohol: two beers, a cocktail and a glass of wine. Without the alcohol, it comes to LKR 21,401.70, or LKR 10,700.85 per person, which is within the policy's limit of LKR 20,000 per person.

1. Run the integration. It starts the claims service on port 9090 and the Workflow Management REST API on port 8234.

2. File the claim. The response carries the claim ID, which is also the durable agent's run ID. Every step below uses it:

   ```bash
   curl -X POST http://localhost:9090/claims \
     -H "Content-Type: application/json" \
     -d '{"employee": "Jo Diaz", "description": "Client dinner with Acme Corp", "amount": 28101.70}'
   ```

3. Upload the bill. The bill is given as a file name in `billDir`:

   ```bash
   curl -X POST http://localhost:9090/claims/<claimId>/bill \
     -H "Content-Type: application/json" \
     -d '{"fileName": "dinner-bill.jpg"}'
   ```

4. Check the claim. A client meal needs the names of everyone who attended and the client's company, so the status is `INFO_REQUESTED`, with the agent's question in `note`:

   ```bash
   curl http://localhost:9090/claims/<claimId>
   ```

   Answer the question:

   ```bash
   curl -X POST http://localhost:9090/claims/<claimId>/reply \
     -H "Content-Type: application/json" \
     -d '{"message": "Jo Diaz and Sam Lee from Acme Corp attended."}'
   ```

   The status moves to `WAITING_APPROVAL`.

5. As the manager, list the pending human tasks. Tasks are listed only for callers whose role matches, so send the `x-user-roles` header:

   ```bash
   curl 'http://localhost:8234/workflow/human-tasks?status=PENDING' \
     -H 'x-user-id: manager1' -H 'x-user-roles: MANAGER'
   ```

   The task carries the agent's assessment: the claimed amount, the bill total, the amount it recommends paying, and a finding for each policy check. Approve it with the task's `taskId`:

   ```bash
   curl -X POST http://localhost:8234/workflow/human-tasks/<taskId>/complete \
     -H 'x-user-id: manager1' -H 'x-user-roles: MANAGER' \
     -H 'Content-Type: application/json' \
     -d '{"result": {"approved": true, "comment": "Looks right, alcohol excluded."}}'
   ```

6. As finance, release the payment. The agent now calls `payClaim`, but that activity has an approval policy for the FINANCE role, so it waits for a review:

   ```bash
   curl 'http://localhost:8234/workflow/review-activities?status=PENDING' \
     -H 'x-user-id: finance1' -H 'x-user-roles: FINANCE'
   ```

   Release it with the review's `taskId`:

   ```bash
   curl -X POST http://localhost:8234/workflow/review-activities/<taskId>/proceed \
     -H 'x-user-id: finance1' -H 'x-user-roles: FINANCE'
   ```

7. Check the claim again. The status is `PAID`, and `note` shows the amount paid, LKR 21,401.70, and the payment reference.

To try a rejection, complete the manager task with `"approved": false`. The claim ends as `REJECTED`, with the manager's comment in `note`.

## How It Works

- `POST /claims` records the claim and starts the `expenseAgent` durable agent with the claim ID as its run ID. `POST /claims/{claimId}/bill` and `POST /claims/{claimId}/reply` send the `bill` and `reply` events to that run, and `GET /claims/{claimId}` returns its status and note.
- The agent follows the steps and the expense policy in its instructions:
  - Client entertainment needs the names of everyone who attended and the client's company. Up to LKR 20,000 per person is reimbursed.
  - Alcohol is not reimbursed and is left out of the amount paid.
  - Taxis for business travel are reimbursed with no further detail.
  - The bill's total must match the amount claimed. If it does not, the manager is told.
- The agent uses the default WSO2 model provider and these activities:
  - **readBill**: Reads the bill image from `billDir` and asks the model to extract the vendor, date, total, currency and line items. This is the only place the model sees the bill.
  - **updateClaim**: Records the claim's status and a short note.
  - **askEmployee**: Sets the claim to `INFO_REQUESTED` with a question. The agent then waits for the `reply` event.
  - **subtract** and **perPerson**: Do the arithmetic, so amounts derived from the bill come from code, not from the model.
  - **payClaim**: Marks the claim `PAID` with a payment reference. It has an approval policy for the FINANCE role, so the runtime holds it until finance releases it.
- The `managerApproval` human task is assigned to the MANAGER role and returns a `Decision` with `approved` and `comment`.
- Claim records are kept in an in-memory map, so they are lost when the integration restarts, even when the agent's run is kept by a Temporal server. No real payment is made.

## Limitations

- The bill is given as a file name that already exists in `billDir`. The sample does not handle file uploads.
- The policy's limit is in LKR, to match the sample bill. Bills in other currencies are not converted.
- There is no database, authentication, user interface or notification. The manager and finance use the management REST API directly.
