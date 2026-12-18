# Public procurement, tender to contract: durable workflow and agents

A public tender runs for weeks: a bid window, sealed bids, evaluation, an approval, a standstill period, then the
contract. This sample runs that whole lifecycle on a durable workflow, with AI agents doing the judgement calls.

- **Tender workflow**, one per tender. The fixed lifecycle in code: publish, wait out the bid window (a durable
  timer), open the bids, start the evaluation, wait for the approved award, send the standstill notices, wait out the
  standstill, sign the contract. The run's ID is the tender ID.
- **Bid assistant**, one durable agent per supplier and tender. The supplier chats with it: it answers from the
  tender documents, checks the draft bid for missing documents, and submits it. It sees only its own supplier's bid.
- **Evaluation agent**, one per tender, started after the bids are opened. It checks every bidder against the tax and
  debarment registers and recommends the lowest-priced responsive bid. The recommendation runs only after the
  accounting officer approves it.

The rules stay in code: bids are sealed until the closing time, a late bid is refused, and no award is made without
the accounting officer.

Illustrative scenario. All names and data are synthetic.


## Prerequisites

- Docker with Compose 2.17 or later.
- A model provider token for the agents: in Choreo Integrator, configure the default WSO2 model provider.
- To build or change the integration: Choreo Integrator.

## Layout

| Folder | What it holds |
|---|---|
| `integration/` | The integration project, `tender_to_contract`, as Choreo Integrator writes it |
| `docker-compose/` | The stack: `docker-compose.yml`, the simulated procurement systems and demo pages (`portal/`), ICP, Thunder and database settings, and scripts |

## What runs

| Service | What it is | Address |
|---|---|---|
| `portal` | The procurement systems (simulated) and the demo pages | http://localhost:8090 |
| `integration` | `tender_to_contract`: the tender workflow, the two agents and the HTTP service | http://localhost:9090 |
| `thunder` | Thunder, the identity provider: sign-in for the tender board and ICP | https://localhost:8095 |
| `icp` | Integration Control Plane 2.1.0: runs, traces and approvals | https://localhost:9446 (Sign in with SSO, or admin / admin) |
| `temporal` | The durable workflow runtime | localhost:7233 |
| `mysql` | ICP and Temporal data | localhost:3306 |

Thunder and ICP use a TLS certificate the stack makes on first start: accept it in the browser on first visit to
https://localhost:8095 and https://localhost:9446.

## Configuration

1. Give the agents their model. In Choreo Integrator, configure the default model provider, then copy the
   `[ballerina.ai.wso2ProviderConfig]` section it writes into `docker-compose/config/ai-provider.toml` (see
   `docker-compose/config/ai-provider.example.toml`). The file is not in git. The access token expires; refresh it
   before a demo.
2. The bid window and the standstill are 14 days each in a real tender. Here they are 120 and 20 seconds; change them
   with the `BID_WINDOW_SECONDS` and `STANDSTILL_SECONDS` environment variables.
3. The integration's settings are in `docker-compose/config/integration.toml`: the portal address, the Temporal
   server, and the Workflow Management API, which validates the accounting officer's Thunder token and reads the roles
   from its `groups` claim.

## Usage Instructions

1. Start the stack:

   ```sh
   cd docker-compose
   docker compose up -d --build
   ```

   The first start takes a few minutes: ICP and Temporal create their databases.
2. Open the pages:

   | Page | Address | Who |
   |---|---|---|
   | Tender board | http://localhost:8090 | The agency publishes; the accounting officer signs in as `ruth@example.com` / `demo12345` and approves the award |
   | Suppliers | http://localhost:8090/suppliers | Three suppliers, each with its own bid assistant |
   | ICP | https://localhost:9446 | Every run, step and approval |

3. Run the demo:
   1. On the tender board, **Publish tender**. The tender workflow starts, and the bid window counts down.
   2. On the suppliers page, Lakeside Medical asks *Can we deliver in two lots?* Its assistant answers from the
      tender documents. Then *Submit our bid.*
   3. Unity Health Supplies asks to submit. Its assistant finds the tax compliance certificate missing and does not
      submit. Upload it, then submit again.
   4. Northstar Equipment submits. The board shows three sealed bids: who bid, but no prices.
   5. At the closing time the workflow opens the bids. The evaluation agent finds Northstar, the cheapest, on the
      debarment list, and recommends Lakeside Medical.
   6. Sign in as the accounting officer and approve the award. The standstill notices go to every bidder.
   7. When the standstill ends, the contract is signed. In ICP, see each run and who approved what, and when.

`docker-compose/scripts/reset.sh` clears the pages for a new tender. `docker-compose/scripts/restart.sh` restarts the
integration mid-tender: the bid window and the sealed bids carry on. `docker-compose/scripts/token.sh
ruth@example.com` prints the accounting officer's access token, for trying the Workflow Management API with curl.

To stop the stack, run `docker compose down` in `docker-compose/`. Add `-v` to delete its data too.

## Build it yourself

Create the project in Choreo Integrator and follow the files in `integration/`: the types, the `portalClient`
connection, the activities, the two durable agents with their tools and the approval on the award, the tender
workflow, and the HTTP service. Then enable ICP monitoring and the Workflow Management API on the integration's
overview. To run it from Choreo Integrator against this stack, start everything but the integration (`docker compose up
-d --scale integration=0`), point the portal at it (`INTEGRATION_URL=http://host.docker.internal:9090
MANAGEMENT_URL=http://host.docker.internal:8234 docker compose up -d portal`), and put the values of
`docker-compose/config/integration.toml` in `integration/Config.toml`, with `portalUrl = "http://localhost:8090"`,
`url = "localhost:7233"` and `jwksUrl = "http://localhost:8090/oidc/jwks"`.
