# Salesforce Performance Summary Email Automation

## Description

This automation extracts performance metrics from Salesforce Analytics reports and sends formatted email summaries to stakeholders via Mailchimp Transactional. Each execution compares current period performance against a previous period (Month-over-Month or Year-over-Year), providing insights into revenue, deals, pipeline value, and performance trends.

### What It Does

- Executes a specified Salesforce Analytics report using the Analytics REST API
- Calculates current and previous period date ranges based on configuration (monthly, quarterly, or yearly)
- Extracts pre-aggregated metrics from Salesforce report fact maps (Sum, Average, Count, etc.)
- Compares current period performance against previous period
- Calculates percentage changes and trends for all metrics
- Generates a professional HTML email with:
  - Dynamic metric cards with color-coded change indicators
  - Comparison charts
  - Optional sales rep performance breakdown
- Sends the formatted email to configured recipients via Mailchimp Transactional

## Prerequisites

Before running this automation, you need:

### Salesforce Setup

1. A Salesforce account with API access
2. An existing Salesforce Analytics Report ID (e.g., `00O5g000007QtXXEA0`). The report must:
   - Use the **Opportunities** report type in **Summary** format
   - Summarize **Amount** (Sum) and include a record count. Metrics are matched by their column labels (for example, "Amount", "Closed", "Won", "Pipeline"), so keep the default labels
   - Be grouped by **Opportunity Owner** if you enable `includePerRepBreakdown`
   - Be saved in a folder the integration user can access (for example, Public Reports). Otherwise the Analytics API returns `403 Forbidden`
3. OAuth2 credentials:
   - Client ID
   - Client Secret
   - Refresh Token
   - Refresh URL
   - Base URL (your Salesforce instance URL)

This automation uses refresh token flow for auth. [Learn how to set up Salesforce OAuth](https://help.salesforce.com/s/articleView?id=xcloud.create_a_local_external_client_app.htm&type=5).

### Mailchimp Transactional Setup

1. A Mailchimp Transactional (Mandrill) account
2. API Key from Mailchimp Transactional
3. A verified sending domain you own, with its DKIM and SPF records, added under **Settings → Domains → Sending Domains**. `fromEmail` must be an address on that domain. Mail from unverified or free domains such as gmail.com is rejected as `unsigned`.

[Learn how to get Mailchimp Transactional API Keys](https://mailchimp.com/developer/transactional/guides/quick-start/#generate-your-api-key).

## Configuration

The following configurations are required to connect to Salesforce and Mailchimp Transactional.

### Salesforce Configurations

- `refreshToken` - Your Salesforce OAuth2 refresh token
- `clientId` - Your Salesforce OAuth2 client ID
- `clientSecret` - Your Salesforce OAuth2 client secret
- `refreshUrl` - Salesforce OAuth2 token endpoint (e.g., `https://login.salesforce.com/services/oauth2/token`)
- `baseUrl` - Your Salesforce instance URL (e.g., `https://your-instance.salesforce.com`)
- `reportId` - Required: Salesforce Analytics Report ID

### Mailchimp Configurations

- `mandrillApiKey` - Your Mailchimp Transactional API key
- `fromEmail` - Sender email address on your verified sending domain
- `fromName` - Sender display name (default: "Salesforce Performance Report")
- `recipientEmails` - Array of email addresses to receive the report
- `subjectTemplate` - Email subject template (default: "Monthly Salesforce Performance Summary - {{month}} {{year}}")

### Report Configuration

- `timePeriod` - Report period: `monthly` (default), `quarterly`, or `yearly`
- `comparisonPeriod` - Comparison type: `MoM` (default) or `YoY`
- `includePerRepBreakdown` - Include per-rep performance breakdown (default: false)

These are top-level settings. In `Config.toml`, put them above the `[salesforceConfig]` and `[mailchimpConfig]` sections; otherwise they are read as part of that section and the defaults are used:

```toml
timePeriod = "quarterly"
comparisonPeriod = "YoY"
includePerRepBreakdown = true

[salesforceConfig]
...
```

The report runs with its saved filters, and `timePeriod` sets the period dates shown in the email. Set the report's date filter (for example, Close Date = Last Month) to match `timePeriod`.

## Deploying on **WSO2 Integration Platform**

1. Sign in to your WSO2 Integration Platform account.
2. Create a new Integration and follow instructions in the [Documentation](https://wso2.com/devant/docs/references/import-a-repository/) to import this repository.
3. Select the **Technology** as `WSO2 Integrator`.
4. Choose the **Integration** Type as `Automation` and click **Create**.
5. Once the build is successful, click **Configure to Continue** and set up all required configuration values, including Salesforce configurations, Mailchimp configurations, and the email sender/recipient settings.
6. Click **Schedule** to schedule the automation.
7. Choose a schedule cadence that matches `timePeriod`:
   - `monthly`: run once per month
   - `quarterly`: run once per quarter
   - `yearly`: run once per year
8. Set the desired execution time and click **Update**.
9. Once tested, you may promote the integration to production. Make sure to set the relevant environment variables in the production environment as well.
