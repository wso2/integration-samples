# One AI agent handles the outage, and every customer gets their own

A storm brings down a power line on Feeder 12. The smart street lights on the feeder notice first and report it over
MQTT. One breakdown agent, built in Choreo Integrator, takes the grid side: it locates the fault, plans the switching,
tells every customer on the feeder, dispatches a crew and waits for the crew's report, across a shift change and a
restart. Re-energising the line is the one step it cannot take alone: the control-room operator signs in with Thunder
and approves it.

Meanwhile customers write in. Each customer gets their own customer agent: it knows that one customer, reads the
feeder's status (the stage, the crew, its ETA) and reports an outage the grid has not seen yet. Many customers, one
breakdown agent, and no agent sees another customer's data. A lamp that fails on its own is not an outage: it is
filtered out and starts nothing. The Integration Control Plane (ICP) shows every agent run and its trace.

Illustrative scenario. Synthetic data.


## Prerequisites

- Docker with Compose 2.17 or later.
- A model provider token for the agents: in Choreo Integrator, configure the default WSO2 model provider.
- To build or change the integration: Choreo Integrator.

## Layout

| Folder | What it holds |
|---|---|
| `integration/` | The integration project, `outage_restoration`, as Choreo Integrator writes it |
| `docker-compose/` | The stack: `docker-compose.yml`, the simulated grid systems and demo screens (`grid/`), ICP, Thunder, MQTT and database settings, and scripts |

## What runs

| Service | What it is | Address |
|---|---|---|
| `grid` | The utility's systems, simulated (outage management, switching, customer messages, crew dispatch), and the demo screens | http://localhost:8090 |
| `integration` | `outage_restoration`, built in Choreo Integrator: the breakdown and customer agents, the MQTT service and the HTTP services | http://localhost:9090 |
| `thunder` | Thunder, the identity provider: sign-in for the control room and ICP | https://localhost:8095 |
| `icp` | Integration Control Plane 2.1.0: runs and traces | https://localhost:9446 (Sign in with SSO, or admin / admin) |
| `mosquitto` | The MQTT broker the street lights publish to | localhost:1883 |
| `temporal` | The durable workflow runtime | localhost:7233 |
| `mysql` | ICP and Temporal data | localhost:3306 |

The screens:

- http://localhost:8090/customers: the customers' phones side by side, under the street lights of Mill Road. Elena
  (CUS-1042) and Raj (CUS-1077) are connected; connect another customer by number (CUS-1090 Maya on Feeder 12, or
  CUS-1408 Tom on Feeder 14, which has no smart lights). Each phone shows the utility's notices and the chat with that
  customer's agent.
- http://localhost:8090/crew: the field crew's tablet. See the job and send the crew report.
- http://localhost:8090/: the control room. The network, the street lights on Feeder 12 (with buttons that make them
  report), every step the breakdown agent took, the counters (reports, filtered, breakdown agents, customer agents)
  and the operator's approvals. Sign in as `sam@example.com` / `demo12345` (the Operator group in Thunder).

Thunder and ICP use a TLS certificate the stack makes on first start: accept it in the browser on first visit to
https://localhost:8095 and https://localhost:9446.

## How it fits together

- The phones call the integration's chat service (`/customers/{customerId}/chat`) and the crew tablet its
  `/breakdowns/{breakdownId}/crew-report`. The street lights publish to
  `streetlights/<lightId>/fault` on the MQTT broker; the integration's MQTT service subscribes.
- The control room signs the operator in with Thunder (OIDC, PKCE) and calls the Workflow Management API with the
  access token: `GET review-activities?status=PENDING` lists the approvals the user may decide, and `POST
  review-activities/{taskId}/proceed` or `/reject` records the decision. `grid` passes the token on in
  `X-JWT-Assertion`; the API validates it against Thunder's keys and reads the roles from the `groups` claim, so
  Thunder's `Operator` group is the role `restoreLine` asks for (`docker-compose/config/integration.toml`).
- ICP signs people in with Thunder (`docker-compose/icp/deployment.toml`); Thunder's `Operator` group maps to ICP's
  `Operator` role (`docker-compose/db/06-icp-sso.sql`).
- `docker-compose/scripts/token.sh sam@example.com` prints the operator's access token, for trying the API with curl.

## The agents

`integration/` holds the integration as Choreo Integrator writes it.

**Breakdown agent** (`breakdownAgent`), one per breakdown: run ID `breakdown-feeder-<feeder>`.

- Input: `OutageSignal`, the breakdown ID, the feeder, how it was noticed (street lights or a customer), where. No
  customer data.
- Tools: `assessFault`, `planSwitching`, `notifyCustomers` (everyone on the feeder), `dispatchCrew` and `restoreLine`,
  which waits for a Human Approval from the `Operator` role. If `dispatchCrew` fails, its retry policy hands the call to
  the `Operator` role, who runs it again or lets it fail.
- Event: `crewReport`, the crew's report from the field.
- Result: `OutageResult`, `RESTORED` or `NOT_RESTORED`, and a reason.

**Customer agent** (`customerAgent`), one per customer: run ID `customer-<customerId>`.

- Input: `CustomerSession`, that customer's ID, name, address and feeder, read from CRM by the chat service. The agent
  has no tool that reads another customer.
- Tools: `outageStatus` (the feeder's public status) and `reportOutage` (starts the feeder's breakdown agent, or adds
  the report to the running one).
- Event: `chat`, the customer's messages; each answer goes back to the phone. The agent ends the conversation when the
  customer says goodbye, or after 12 hours.
- Result: `SessionResult`, `CLOSED` and a reason.

**Entry points**

- MQTT service (`streetlights.bal`): a light's `NO_SUPPLY` starts the feeder's breakdown agent, or uses the one
  already running (`ifRunning = USE_EXISTING`), so eight lights give one agent. Any other error code, such as
  `LAMP_FAULT`, is logged and starts nothing.
- `POST /customers/{customerId}/chat`: starts the customer's agent, or uses the running one, sends the message and
  returns the answer.
- `POST /breakdowns/{breakdownId}/crew-report`: the crew's report.

The activities call the simulated systems in `grid` (`gridUrl`). The broker is `mqttBrokerUrl`
(`tcp://mosquitto:1883`; `tcp://localhost:1883` when you run the integration from Choreo Integrator).

## Usage Instructions

1. Give the agent its model. In Choreo Integrator, configure the default model provider, then copy the
   `[ballerina.ai.wso2ProviderConfig]` section it writes into `docker-compose/config/ai-provider.toml` (see
   `docker-compose/config/ai-provider.example.toml`). The access token expires; refresh it before a demo.
2. Start the stack:

   ```sh
   cd docker-compose
   docker compose up -d --build
   ```

   The first start takes a few minutes: ICP and Temporal create their databases.
3. Open the screens and ICP. In ICP, the `Operator` role is also given to the Super Admins group (admin).

## The demo, step by step

1. A lamp fails: in the control room, press "Lamp fault on SL-1205". A `LAMP_FAULT` is not an outage: the
   integration logs it and starts nothing (1 filtered, 0 agents).
2. Feeder 12 loses supply: press "Feeder 12 loses supply". The eight lights go dark and each reports `NO_SUPPLY`: one
   breakdown agent starts (`breakdown-feeder-12`). It locates the fault, plans the switching, tells every customer on
   the feeder (Elena's and Raj's phones show the notice), dispatches Crew 7 and waits for the crew.
3. On the customers page, Elena asks "When will it be back?". Her customer agent starts, reads the feeder's status and
   answers with the crew and its ETA.
4. Connect CUS-1090 (Maya) and send "My power is out". She gets her own agent. Her report joins the breakdown agent
   that is already running (no second one), and her agent tells her what is happening. The control room shows 1
   breakdown agent, 2 customer agents.
5. Optional: restart the platform while it waits: `docker-compose/scripts/restart.sh`. Nothing is lost.
6. On the crew tablet, send "Line is clear".
7. In the control room, sign in as Sam. The approval for `restoreLine` shows the arguments the agent proposes:
   approve it. (ICP's Human Tasks shows the same approval.)
8. The feeder goes live, the lights come back on, every phone reads that power is back, and the breakdown agent
   completes with `RESTORED`. ICP shows it and each customer's agent, with its trace.

A customer can also be first: connect CUS-1408 (Tom, Feeder 14, no smart lights) and send "My power is out". His agent
reports it, and since the grid knew nothing, a breakdown agent starts for Feeder 14.

`docker-compose/scripts/reset.sh` clears the screens between runs. To stop the stack, run `docker compose down` in
`docker-compose/`. Add `-v` to delete its data too.

To show a failure, open the control room with `?systems` (for example `http://localhost:8090/?systems`) and take the
Workforce system down before the feeder loses supply. `dispatchCrew` fails, and a "Crew dispatch failed" review waits
in the control room with the error and the arguments. Bring the system back, then choose Retry: the agent runs the
call again and the crew is dispatched. Fail tells the agent the call failed instead.

## Build it yourself

Create the project in Choreo Integrator and follow the files in `integration/`: the types, the
`gridClient` connection, the five activities, the durable agent with its tools, data event and approval, and the HTTP
service. Then enable ICP monitoring and the Workflow Management API (both on the integration's overview; the second
adds the `ballerina/workflow.management.rest` import). To run it from the Integrator against this stack, start
everything but the integration (`docker compose up -d --scale integration=0`), point the screens at it
(`INTEGRATION_URL=http://host.docker.internal:9090 MANAGEMENT_URL=http://host.docker.internal:8234 docker compose up -d
grid`) and put `docker-compose/config/integration.toml`'s values in `integration/Config.toml`, with `gridUrl =
"http://localhost:8090"`, `url = "localhost:7233"` and `jwksUrl = "http://localhost:8090/oidc/jwks"`. To report to
the stack's ICP, add a `[wso2.icp.runtime.bridge]` section with `serverUrl = "https://localhost:9445"`, `project =
"outage"`, `integration = "outage_restoration"`, `environment = "dev"`, `runtimeHostUrl = "http://host.docker.internal"`
and `secret` set to the stack's integration secret (`docker run --rm --entrypoint cat -v outage-demo_icp-secrets:/s
outage-demo-icp-seed /s/outage.secret`). The Integrator's own ICP server stays off, so answer **Run Anyway** when Run
asks about it.

For a quick test with no stack at all but `grid`: run it from the Integrator in memory with the Integrator's own ICP,
then chat as a customer whose feeder has no known outage, which starts a breakdown agent: `curl -X POST
localhost:9090/customers/CUS-1408/chat -H 'Content-Type: application/json' -d '{"text": "My power is out"}'`. Send the
crew report with `curl -X POST localhost:9090/breakdowns/breakdown-feeder-14/crew-report -H 'Content-Type:
application/json' -d '{"crewId": "Crew 7", "lineClear": true, "notes": "Line is clear"}'`, and approve in that ICP's
Human Tasks (give the `Operator` role to Super Admins first).
