## What it does

- Query Jira issues using a JQL query.
- Fetches issue details and builds a short HTML summary (shows up to `maxIssuesToDisplay` issues).
- Sends the summary email via Mailchimp Transactional (Mandrill).

<details>

<summary>Jira Setup Guide</summary>

1. A Jira Cloud account with API access
2. Basic Auth credentials:
    - Domain (only the site name, not the full URL: if your Jira URL is `https://your-domain.atlassian.net`, enter `your-domain`)
    - Email (your Jira account email)
    - API Token (generated from your Jira account)
3. A JQL query that selects the issues to summarize (e.g., `project = PROJ AND statusCategory != Done`)

This integration uses basic authentication with email and API token. [Learn how to create a Jira API token](https://support.atlassian.com/atlassian-account/docs/manage-api-tokens-for-your-atlassian-account/).

To check the JQL query before you deploy, run it in Jira's advanced issue search. The project key it uses is usually shown in the URL when you open your project in Jira (e.g., in `https://your-domain.atlassian.net/jira/software/projects/<project_key>/boards/1`, the project key is `<project_key>`). You can also find it on the project sidebar or in the project settings.

</details>

<details>

<summary>Mailchimp Transactional Setup Guide</summary>

1. A Mailchimp Transactional account
2. API Key from Mailchimp Transactional
    - Log in to Mailchimp Transactional
    - Navigate to **Settings** > **API Keys**
    - Click **Create New Key** and give it a description
    - Copy the generated API key
3. A verified sending domain
    - Add a domain you own under **Settings** > **Domains** > **Sending Domains**, verify it, and add its DKIM and SPF records
    - The sender email must be an address on that domain. Mail from unverified or free domains such as gmail.com is rejected as `unsigned`

[Learn how to get Mailchimp Transactional API Keys](https://mailchimp.com/developer/transactional/guides/quick-start/#generate-your-api-key).

</details>
