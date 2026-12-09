# Email Spoofing Detection Agent

## Description

An AI agent that watches a Gmail inbox for spoofed and phishing emails. Gmail notifies the integration through Google Cloud Pub/Sub as soon as a new email arrives. Code then reads the email's headers and collects the facts:

- the SPF, DKIM and DMARC results;
- the IP address the email was sent from;
- where that IP address is located and who owns it;
- the IP address's spam history and reputation.

The agent then judges those facts. It gives each email a spoofing risk of `LOW`, `MEDIUM` or `HIGH`, lists the evidence behind it, and logs the verdict. You can also ask for an analysis on demand over HTTP.

## Prerequisites

- WSO2 Agent Builder, signed in, so that the default WSO2 model provider is configured.
- A Google Cloud project with the **Gmail API** and the **Cloud Pub/Sub API** enabled. The Google account of the mailbox to monitor needs the Owner or Pub/Sub Admin role on the project, because the integration creates a Pub/Sub topic and subscription in it at startup.
- An OAuth client in that project, and a refresh token for the mailbox to monitor with both of these scopes:
  - `https://www.googleapis.com/auth/gmail.readonly`
  - `https://www.googleapis.com/auth/pubsub`

  If the app's OAuth consent screen is in testing mode, add the mailbox's address as a test user. You can get the refresh token with the [OAuth 2.0 Playground](https://developers.google.com/oauthplayground). For details, see the [Gmail push notifications guide](https://developers.google.com/gmail/api/guides/push).
- A public HTTPS URL that forwards to port `8090` on the machine that runs the integration. Pub/Sub pushes the Gmail notifications to it. For a quick local test, a tunnel such as `cloudflared tunnel --url http://localhost:8090` works, but its URL changes on every restart and it can drop when the machine sleeps. For anything longer, use a tunnel with a fixed URL, such as an ngrok reserved domain or a named Cloudflare tunnel.
- An API key from [IPQualityScore](https://www.ipqualityscore.com/). The free plan has a monthly credit limit. When it runs out, the IP reputation shows as `Unknown`, and the rest of the analysis still works.

## Configuration

Provide the configuration through a `Config.toml` file in the project root:

```toml
gmailClientId = "<GMAIL_CLIENT_ID>"
gmailClientSecret = "<GMAIL_CLIENT_SECRET>"
gmailRefreshToken = "<GMAIL_REFRESH_TOKEN>"
ipQualityScoreApiKey = "<IPQUALITYSCORE_API_KEY>"

# Google Cloud project where the Gmail trigger creates its Pub/Sub topic and subscription.
gcpProject = "<GCP_PROJECT_ID>"
# Public HTTPS URL that forwards to port 8090. Pub/Sub pushes Gmail notifications to it.
gmailCallbackUrl = "<PUBLIC_HTTPS_URL>"

# Added when you run the integration while signed in to WSO2 Agent Builder.
[ballerina.ai.wso2ProviderConfig]
serviceUrl = "<SERVICE_URL>"
accessToken = "<ACCESS_TOKEN>"
```

## Usage Instructions

1. Start the tunnel or other forwarding for `gmailCallbackUrl`, then run the integration using the **Run** button. At startup, the Gmail trigger creates a Pub/Sub topic and a push subscription to `gmailCallbackUrl`, and asks Gmail to send inbox changes to the topic. The log shows lines like these:

   ```
   message="projects/<GCP_PROJECT_ID>/topics/topic-<ID> is created"
   message="projects/<GCP_PROJECT_ID>/subscriptions/subscription-<ID> is created"
   message="New History ID : <HISTORY_ID>"
   ```

   Emails that are already in the inbox when the integration starts are not analyzed. Each start creates a new topic and subscription, so if `gmailCallbackUrl` changes, update `Config.toml` and run the integration again. You can delete topics and subscriptions from earlier runs in the Google Cloud console.

   > **Note:** The access token of the default WSO2 model provider expires one hour after it is issued. The **Run** button gets a new token each time it starts the integration.
   >
   > After an hour, model calls fail with `401 Invalid Credentials`. The Gmail trigger logs `Agent run failed` for each new email, and the HTTP service returns `500 Internal Server Error`.
   >
   > To continue, stop the integration and click **Run** again. The **Restart** button on the debug toolbar keeps the expired token. To watch the inbox for longer, configure the agent to use a model provider with its own API key, such as OpenAI.

2. Send an email to the monitored mailbox. Within about 30 seconds, the integration logs a verdict for it. A `LOW` risk is logged at the `INFO` level, and a `MEDIUM` or `HIGH` risk at the `WARN` level, with the full analysis:

   ```
   level=WARN message="HIGH spoofing risk: \"Verify your account\" from Example Bank <security@examp1e-bank.com>" analysis={...}
   ```

   The trigger only reacts to emails that arrive in the inbox. Emails that Gmail files as spam are not analyzed when they arrive, and moving one to the inbox later does not count as a new email. To check them, use the HTTP service with a query such as `in:spam newer_than:1d`.

3. To analyze emails on demand, send a Gmail search query to the HTTP service:

   ```bash
   curl -X POST http://localhost:9090/email-header-analyzer/analyze \
     -H "Content-Type: application/json" \
     -d '{"query": "in:inbox newer_than:1d"}'
   ```

   The agent analyzes up to 10 matching emails. Each takes a few seconds, so keep the query narrow. The response has one entry per email:

   ```json
   {
     "emails": [
       {
         "messageId": "<MESSAGE_ID>",
         "subject": "Your order has shipped",
         "sender": "Example Store <orders@example.com>",
         "spf": "pass",
         "dkim": "pass",
         "dmarc": "pass",
         "initialIP": "<IP_ADDRESS>",
         "organization": "Example Email Service, Inc.",
         "country": "United States",
         "city": "San Francisco",
         "recentSpamActivity": "Not associated with recent spam",
         "ipSenderReputation": "Good",
         "spoofingRisk": "LOW",
         "reasons": ["SPF, DKIM, and DMARC all pass.", "The sending IP belongs to an email service provider and has no recent spam activity."]
       }
     ]
   }
   ```

4. To analyze specific emails, send their Gmail message IDs instead:

   ```bash
   curl -X POST http://localhost:9090/email-header-analyzer/analyze \
     -H "Content-Type: application/json" \
     -d '{"messageIds": ["<MESSAGE_ID>"]}'
   ```

## How It Works

- The integration has two triggers that call the same agent:
  - **Gmail trigger** (`mail:GmailService`, from `ballerinax/trigger.google.mail`): Receives a Pub/Sub push from Gmail when an email arrives in the inbox. Its `onNewEmail` handler starts the agent in the background, so the push is acknowledged at once, and logs the verdict when the agent finishes. Only the email's message ID goes into the prompt. The email's own content is untrusted, so it never reaches the prompt, and the agent reads only the headers through its tool. The service type requires all seven Gmail handlers, so the other six, such as `onNewThread` and `onEmailStarred`, are present but empty.
  - **HTTP service** (`POST /email-header-analyzer/analyze`): Analyzes the emails that the request selects, and returns the report. A request has either `messageIds` or a Gmail search `query`, and any other field is rejected. Only these validated values reach the agent, so a request can't add its own instructions to the prompt.
- The agent uses the default WSO2 model provider. It has these tools:
  - **listRecentEmails**: Finds the message IDs of up to 10 emails that match a Gmail search query.
  - **analyzeEmailHeadersTool**: Reads an email's headers through the Gmail API and returns the facts as fixed values. It wraps the `analyzeEmailHeaders` function in `functions.bal`, and works as follows:
    - It reads the SPF, DKIM, and DMARC results from the `Authentication-Results` header. If that header is missing, it falls back to the `Received-SPF`, `DKIM-Signature`, and DMARC headers.
    - It takes the originating IP address from the oldest `Received` header, ignoring loopback, private, and link-local addresses. If that header records only a hop inside the sender's own network, it moves up to the next `Received` header.
    - It looks up the IP address's owner and location with [ipwho.is](https://ipwho.is/), over HTTPS, and its fraud score with IPQualityScore. It maps the fraud score to a reputation: `Good` below 11, `OK` from 11, `Suspicious` from 50, `Poor` from 75, and `Bad` from 85.
- Code produces the facts, so the agent cannot invent them. The agent copies them into its answer unchanged and only decides `spoofingRisk` and `reasons`. It looks for these warning signs:
  - failing authentication;
  - a `Reply-To` or `Return-Path` domain that differs from the sender's;
  - a display name that claims a brand the address does not belong to;
  - a lookalike domain;
  - a poor IP reputation;
  - an IP owner that does not fit the sender.
- The agent keeps no memory between runs (`memory = ()`), so each email is analyzed on its own and a long-running integration does not build up chat history.
- The Gmail connector keeps only one value for each header name, which loses all but one `Received` header. So the tool reads the headers with an HTTP client for the Gmail API (`gmailApiClient`) instead.
