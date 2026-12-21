# Loan underwriting: a durable agent with a human approval step

An AI agent assesses a loan application: it checks the credit score and, only if the score is 650 or more, pays the
loan out. The model picks the path, but it cannot move money alone. The `payOut` tool has a human approval: every
call waits for an underwriter to approve it, whatever the model decides. The agent is durable: it survives a restart,
and it waits hours or days for the decision at no cost.

- **Loan agent** (`loanAgent`), a durable agent with two tools: `checkCredit`, and `payOut`, which waits for an
  approval from the `Underwriter` role.
- **HTTP service**: `POST /loans` starts one agent run per application and returns its ID.
- **Integration Control Plane (ICP)**: the underwriter approves or rejects in its Human Tasks, and every run shows
  the model's turns, the tool calls and who approved what.

Illustrative scenario. All names and data are synthetic.


## Prerequisites

- Docker with Compose 2.17 or later.
- A model provider token for the agent: in Choreo Integrator, configure the default WSO2 model provider.
- To build or change the integration: Choreo Integrator.

## Layout

| Folder | What it holds |
|---|---|
| `integration/` | The integration project, `loan_underwriting`, as Choreo Integrator writes it |
| `docker-compose/` | The stack: `docker-compose.yml`, the integration's settings, and the ICP and database settings |

## What runs

| Service | What it is | Address |
|---|---|---|
| `integration` | `loan_underwriting`: the HTTP service and the durable agent | http://localhost:9090 |
| `icp` | Integration Control Plane 2.1.0: runs, traces and human tasks | https://localhost:9446 (admin / admin) |
| `temporal` | The durable workflow runtime | localhost:7233 |
| `mysql` | ICP and Temporal data | localhost:3306 |

## Configuration

1. Give the agent its model. In Choreo Integrator, configure the default model provider, then copy the
   `[ballerina.ai.wso2ProviderConfig]` section it writes into `docker-compose/config/ai-provider.toml` (see
   `docker-compose/config/ai-provider.example.toml`). The file is not in git. The access token expires; refresh it
   before a demo.
2. The approval goes to the `Underwriter` role. The stack creates that role in ICP and gives it to the Super Admins
   group, so `admin` can approve (`docker-compose/db/05-underwriter-role.sql`). In a real deployment, give it to a
   group of underwriters instead.

The integration's other settings are in `docker-compose/config/integration.toml`: the Temporal server, and the
Workflow Management API, which ICP uses for the runs and the human tasks.

## Usage Instructions

1. Start the stack:

   ```sh
   cd docker-compose
   docker compose up -d --build
   ```

   The first start takes a few minutes: ICP and Temporal create their databases.
2. Submit an application. The response is the agent run's ID:

   ```sh
   curl -X POST http://localhost:9090/loans \
     -H "Content-Type: application/json" \
     -d '{"applicationId": "LN-2026-0002", "applicantId": "APP-0001", "amount": 25000, "accountNo": "ACC-0001"}'
   ```

3. Open ICP at https://localhost:9446 (accept the certificate, sign in as `admin` / `admin`), open the `loans`
   project and the `loan_underwriting` integration, and view its workflows. The agent checked the credit score and
   called `payOut`; the call waits for an underwriter.
4. Open Human Tasks, open the approval for `payOut`, check the amount and the credit score the model passed, and
   approve. A rejection needs a reason: the model is told the call was refused and why, and declines the loan instead.
5. Refresh the run. `payOut` ran, and the agent ended with a one-line summary.

To see that the wait survives a restart, run `docker compose restart integration` between steps 2 and 4.

To stop the stack, run `docker compose down` in `docker-compose/`. Add `-v` to delete its data too.

## Run it from Choreo Integrator

Open `integration/` in Choreo Integrator and configure the default WSO2 model provider. By default the agent's
workflow connects to a Temporal server on `localhost:7233`, so start only Temporal from this stack (`docker compose
up -d temporal`). Turn on ICP monitoring on the overview, start the Integrator's local ICP server, create the
`Underwriter` role there and give it to a group you are in, run the integration, and use the same curl command.
