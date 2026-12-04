## What It Does

- Validates and executes a Salesforce Analytics report using the report ID
- Calculates current and previous period date ranges (monthly, quarterly, or yearly)
- Extracts and parses pre-aggregated metrics from Salesforce report fact maps
- Compares current period performance against previous period with percentage changes
- Sends a formatted HTML email with performance metrics via Mailchimp Transactional
- Fails gracefully if the report is inaccessible or contains no metrics

<details>

<summary>Salesforce Setup Guide</summary>

1. A Salesforce account with API access
2. An existing Salesforce Analytics Report ID (e.g., `00O5g000007QtXXEA0`)
    - Find this by navigating to Reports in Salesforce and viewing the report URL
    - The report ID is the alphanumeric string after `/lightning/r/Report/`
    - The report must use the **Opportunities** report type in **Summary** format, summarize **Amount** (Sum) and include a record count. Metrics are matched by their column labels (for example, "Amount", "Closed", "Won", "Pipeline"), so keep the default labels
    - Group it by **Opportunity Owner** if you enable `includePerRepBreakdown`
    - Save it in a folder the integration user can access (for example, Public Reports). Otherwise the Analytics API returns `403 Forbidden`
3. OAuth2 credentials:
    - Client ID
    - Client Secret
    - Refresh Token
    - Refresh URL
    - Base URL (your Salesforce instance URL)

This automation uses refresh token flow for auth. [Learn how to set up Salesforce OAuth](https://help.salesforce.com/s/articleView?id=xcloud.create_a_local_external_client_app.htm&type=5).

</details>

<details>

<summary>Mailchimp Transactional Setup Guide</summary>

1. A Mailchimp Transactional account
2. API Key from Mailchimp Transactional
    - Log in to Mailchimp Transactional
    - Navigate to **Settings > API Keys**
    - Click **Create New Key** and give it a description
    - Copy the generated API key
3. A verified sending domain
    - Add a domain you own under **Settings** > **Domains** > **Sending Domains**, verify it, and add its DKIM and SPF records
    - The sender email must be an address on that domain. Mail from unverified or free domains such as gmail.com is rejected as `unsigned`

[Learn how to get Mailchimp Transactional API Keys](https://mailchimp.com/developer/transactional/guides/quick-start/#generate-your-api-key).

</details>

<details>

<summary>Additional Configurations</summary>

1. `timePeriod`
   - Time period for performance analysis. Possible values:
     - `monthly` (default)
     - `quarterly`
     - `yearly`

2. `comparisonPeriod`
   - Type of comparison to perform. Possible values:
     - `MoM` - Month-over-Month (default)
     - `YoY` - Year-over-Year

`timePeriod` and `comparisonPeriod` are top-level settings: in `Config.toml`, put them above the `[salesforceConfig]` and `[mailchimpConfig]` sections, or they are read as part of that section and the defaults are used. The report runs with its saved filters, and `timePeriod` sets the period dates shown in the email, so set the report's date filter (for example, Close Date = Last Month) to match.

3. `mailchimpConfig.subjectTemplate`
   - Email subject line template
   - Supports placeholders: `{{month}}` and `{{year}}`
   - Default: `"Monthly Salesforce Performance Summary - {{month}} {{year}}"`

4. `mailchimpConfig.fromName`
   - Email sender display name
   - Default: `"Salesforce Performance Report"`

5. `includePerRepBreakdown`
   - Include individual sales rep performance breakdown in the email
   - Default: `false`

</details>

<details>

<summary>Error Handling</summary>

The automation will fail and exit gracefully in the following cases:

1. **Invalid or Inaccessible Report ID**
   - If the report ID doesn't exist or you don't have permission to access it
   - Error message will indicate the report cannot be accessed

2. **No Metrics Found**
   - If the report executes successfully but contains no aggregated metrics
   - Prevents sending blank emails to recipients

3. **Authentication Failures**
   - If Salesforce or Mailchimp credentials are invalid
   - Check your configuration and ensure tokens haven't expired

</details>
