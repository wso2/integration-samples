# Seasonal stock replenishment: durable workflow and agents

A department store has to decide its stock for a season eight to ten weeks ahead, because that is how long suppliers
take. The plan then runs for weeks: spot the gap, get approvals, order, wait for the supplier, track the delivery and
the sell-through. This sample runs that whole lifecycle on a durable workflow, with AI agents for the judgement calls
and people approving every euro.

- **Season workflow**, one per store and season (`replen-VLC-MOTHERSDAY`). The fixed lifecycle in code: weekly scans
  (a durable timer between them), the recommendation, the store manager's approval, the transfer, the buyer's
  approval for large orders, the purchase order, a deadline for the supplier's confirmation, a re-plan for any
  shortfall, the delivery, the selling weeks and the close.
- **Stock planning agent**, one durable agent per store. It reads last year's sales, the stock, nearby stores and the
  distribution centre, the supplier terms and the budget, and recommends a transfer and an order, with its reasons.
- **Manager assistant**, one durable agent per store manager. The manager chats with it about the plan ("why 80?"). It
  reads; it never approves or orders.

The rules stay in code, in the workflow and in the agent's `recommend` tool:

- Nothing moves or is ordered without the store manager's approval. Orders above €10,000 also need the category buyer.
- The category's remaining budget is a hard limit, and a supplier must deliver before the season.
- Stock is moved only from a location with real surplus, so one store's gap is not fixed by opening another.
- No answer from the store manager in 48 hours sends the approval to the area manager.

Illustrative scenario. All names and data are synthetic.

## Prerequisites

- Docker with Compose 2.17 or later.
- A model provider token for the agents: in Choreo Integrator, configure the default WSO2 model provider.
- To build or change the integration: Choreo Integrator.

## Layout

| Folder | What it holds |
|---|---|
| `integration/` | The integration project, `stock_replenishment`, as Choreo Integrator writes it |
| `docker-compose/` | The stack: `docker-compose.yml`, the simulated store systems, the store page and the buying desk (`portal/`), ICP, Thunder and database settings, and scripts |

## What runs

| Service | What it is | Address |
|---|---|---|
| `portal` | The store systems (simulated), the store page and the buying desk | http://localhost:8090 |
| `integration` | `stock_replenishment`: the season workflow, the two agents and the HTTP services | http://localhost:9090 |
| `thunder` | Thunder, the identity provider: sign-in for the store page, the buying desk and ICP | https://localhost:8095 |
| `icp` | Integration Control Plane 2.1.0: runs, traces and human tasks | https://localhost:9446 (Sign in with SSO, or admin / admin) |
| `temporal` | The durable workflow runtime | localhost:7233 |
| `mysql` | ICP and Temporal data | localhost:3306 |

Thunder and ICP use a TLS certificate the stack makes on first start: accept it in the browser on first visit to
https://localhost:8095 and https://localhost:9446.

The people, all with the password `demo12345`:

| User | Role | Where they act |
|---|---|---|
| `lucia@example.com` | Store manager, Alameda Valencia | The store page: chat and approvals |
| `elena@example.com` | Category buyer (`Buyer`) | Buying desk (http://localhost:8090/buyer): orders above €10,000 |
| `marcos@example.com` | Area manager (`AreaManager`) | ICP, Human Tasks: escalated approvals |

## Configuration

1. Give the agents their model. In Choreo Integrator, configure the default model provider, then copy the
   `[ballerina.ai.wso2ProviderConfig]` section it writes into `docker-compose/config/ai-provider.toml` (see
   `docker-compose/config/ai-provider.example.toml`). The file is not in git. The access token expires; refresh it
   before a demo.
2. The season runs in minutes: in `docker-compose/config/integration.toml`, a week is 3 seconds (`secondsPerWeek`),
   the store manager has 10 minutes before the area manager decides (`approvalTimeout`, 48 hours by default), and a
   supplier has 1 minute to confirm (`supplierDeadline`, 7 days by default).
3. What Aurelia confirms of an order (50 by default) and how fast it answers are the `AURELIA_CONFIRMS` and
   `SUPPLIER_ANSWER_SECONDS` environment variables of the portal.

## Usage Instructions

1. Start the stack from `docker-compose/`:

   ```sh
   docker compose up -d --build
   ```

2. Open the store page at http://localhost:8090 and sign in as `lucia@example.com`.
3. **Start Mother's Day plan.** The first scan finds fragrance gift sets 35% short, and the planning agent
   recommends moving 40 units from Alicante and ordering 80 from Aurelia Fragrances. The approval card appears.
4. Ask the assistant *Why 80?* It explains the gap, what Alicante can spare, and why Aurelia and not Costa.
5. **Approve.** The transfer is booked. The order is €10,800, so it also waits for the buyer: open the buying desk at
   http://localhost:8090/buyer in another browser (or a private window), sign in as `elena@example.com` and click
   **Approve order**. The same task is also in ICP under **Human Tasks**.
6. Aurelia confirms only 50 of the 80. The agent re-plans the other 30 from the distribution centre; approve it on the
   store page.
7. The delivery arrives, the four selling weeks run, and the season closes: 325 of 340 sold, no stockout in the peak
   week.
8. In ICP, **Workflows** shows the season run, the planning agent and the assistant, each with its timeline of steps,
   timers, model calls, tool calls and approvals.

To see the escalation, set `approvalTimeout = {seconds = 45}` in `docker-compose/config/integration.toml`, restart the
integration, start a plan and leave the approval card alone: the task goes to `marcos@example.com` in ICP.

`docker-compose/scripts/reset.sh` starts the demo over: it terminates the running season, planner and assistant runs
and clears the store page. `docker-compose/scripts/token.sh lucia@example.com` prints a user's access token for
scripts. Stop the stack with `docker compose down`, or `docker compose down -v` to delete its data too.

## Build it yourself

Open `integration/` in Choreo Integrator. The season workflow is `season.bal`, the two agents and their prompts are in
`agents.bal`, and the activities and agent tools, including the rules in `recommend`, are in `activities.bal`. To run it
from Choreo Integrator against this stack, start only `temporal` and the `portal` and put the settings from
`docker-compose/config/integration.toml` in `integration/Config.toml`, with `portalUrl = "http://localhost:8090"` and
`url = "localhost:7233"`.
