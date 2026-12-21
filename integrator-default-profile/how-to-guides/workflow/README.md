# Workflow how-to guides

Samples for durable workflows and durable AI agents built in Choreo Integrator. Each sample runs with one `docker
compose` command.

| Sample | What it shows |
|---|---|
| [01-loan-approval-workflow](01-loan-approval-workflow) | A long-running workflow: activities, a retry policy, and a wait for data that can last days |
| [02-loan-durable-agent](02-loan-durable-agent) | A durable agent whose tools are activities, with a human approval on the tool that moves money |
| [03-outage-multi-agent](03-outage-multi-agent) | One breakdown agent per feeder and one customer agent per customer, started from MQTT and HTTP, with an operator approval |
| [04-public-procurement](04-public-procurement) | A tender workflow with durable timers for weeks, a bid assistant per supplier, and an evaluation agent whose award needs an approval |
| [05-stock-replenishment](05-stock-replenishment) | A season workflow per store with weekly timers, a planning agent whose plan is checked by rules in code, an assistant per store manager, and approvals that escalate after a timeout |

## Layout of a sample

```
<sample>/
  README.md        what it does, how to configure and run it
  integration/     the integration project, as Choreo Integrator writes it; open it in the Integrator
  docker-compose/  the stack: docker-compose.yml, the supporting services and web pages, and their settings
```

Every stack runs the integration with Temporal (the durable workflow runtime), MySQL and the Integration Control Plane
(ICP), where you see each run and decide human tasks. The integration image is built from `integration/` when the
stack starts.

## Prerequisites

- Docker with Compose 2.17 or later.
- For the samples with agents (02, 03, 04 and 05): a model provider token. In Choreo Integrator, configure the default WSO2
  model provider, then copy the `[ballerina.ai.wso2ProviderConfig]` section it writes into the sample's
  `docker-compose/config/ai-provider.toml`.
- To build or change an integration: Choreo Integrator.

The stacks use the same ports (9090, 9446, 7233, 3306 and more), so run one sample at a time.

## Run a sample

```sh
cd 01-loan-approval-workflow/docker-compose
docker compose up -d --build
```

Then follow the sample's README. `docker compose down -v` stops the stack and deletes its data.
