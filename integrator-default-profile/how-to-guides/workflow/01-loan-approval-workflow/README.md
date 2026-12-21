# Loan approval: a long-running workflow

A loan application is checked in seconds, but the money can move days later, when the treasury releases the funds.
This sample runs the whole application as one durable workflow, built in Choreo Integrator:

1. `validate` checks the application.
2. `checkCredit` reads the credit score. Below 650, the workflow ends with `DECLINED`.
3. The workflow waits for the treasury's funds release (`fundsRelease`), for minutes or for days. While it waits, it
   uses no thread, and a restart loses nothing.
4. `transfer` pays the loan out, retried up to three times if the bank system fails.
5. `notify` tells the applicant, and the workflow ends with `PAID`.

An HTTP service starts the workflow (`POST /loans`) and delivers the funds release to it
(`POST /loans/{id}/funds`). The Integration Control Plane (ICP) shows every run and its steps.

Illustrative scenario. All names and data are synthetic.


## Prerequisites

- Docker with Compose 2.17 or later.
- To build or change the integration: Choreo Integrator.

## Layout

| Folder | What it holds |
|---|---|
| `integration/` | The integration project, `loan_approval`, as Choreo Integrator writes it |
| `docker-compose/` | The stack: `docker-compose.yml`, the integration's settings, and the ICP and database settings |

## What runs

| Service | What it is | Address |
|---|---|---|
| `integration` | `loan_approval`: the HTTP service and the workflow | http://localhost:9090 |
| `icp` | Integration Control Plane 2.1.0: runs and their steps | https://localhost:9446 (admin / admin) |
| `temporal` | The durable workflow runtime | localhost:7233 |
| `mysql` | ICP and Temporal data | localhost:3306 |

## Configuration

The integration's settings are in `docker-compose/config/integration.toml`: the Temporal server the workflow runs on,
and the Workflow Management API, which ICP uses to show the runs. The compose stack registers the integration with
ICP on its own. Nothing else needs to be set.

## Usage Instructions

1. Start the stack:

   ```sh
   cd docker-compose
   docker compose up -d --build
   ```

   The first start takes a few minutes: ICP and Temporal create their databases.
2. Submit an application. The response is the workflow ID:

   ```sh
   curl -X POST http://localhost:9090/loans \
     -H "Content-Type: application/json" \
     -d '{"applicationId": "LN-2026-0001", "applicantName": "Ann", "nic": "900000001V", "amount": 25000, "termMonths": 24, "accountNo": "ACC-0001"}'
   ```

3. Open ICP at https://localhost:9446 (accept the certificate, sign in as `admin` / `admin`), open the `loans`
   project and the `loan_approval` integration, and view its workflows. The run is waiting for the funds.
4. Release the funds, with the workflow ID from step 2:

   ```sh
   curl -X POST http://localhost:9090/loans/<workflow-id>/funds \
     -H "Content-Type: application/json" \
     -d '{"batchNo": "B-0001", "valueDate": "2026-12-18"}'
   ```

5. Refresh the run in ICP. It ran `transfer` and `notify` and completed with `{"status": "PAID"}`.

To see that the wait survives a restart, run `docker compose restart integration` between steps 2 and 4.

To stop the stack, run `docker compose down` in `docker-compose/`. Add `-v` to delete its data too.

## Run it from Choreo Integrator

Open `integration/` in Choreo Integrator. By default the workflow connects to a Temporal server on `localhost:7233`, so
start only Temporal from this stack (`docker compose up -d temporal`). Turn on ICP monitoring on the overview, start
the Integrator's local ICP server, run the integration, and use the same curl commands. To try it with no server
at all, create `integration/Config.toml` with the in-memory engine (runs last only while the integration runs):

```toml
[ballerina.workflow]
mode = "IN_MEMORY"
```
