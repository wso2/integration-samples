# Employee Onboarding Automation

## Description

An AI-driven employee onboarding assistant that runs end to end from your HR inbox, powered by two Ballerina AI agents. When HR sends a candidate intake email, the **Offer Letter Agent** extracts the candidate's details, records them in Google Sheets, generates a PDF offer letter, and emails it to the candidate. When the candidate replies accepting the offer, the **Acceptance & Provisioning Agent** confirms the acceptance, creates a workspace account in WSO2 Identity Server (Asgardeo) via SCIM 2.0, emails the new credentials, and marks the candidate as provisioned. 

## How It Works

```mermaid
%%{init: {'flowchart': {'curve': 'basis'}}}%%
flowchart LR
    HR(["👤 HR / Candidate"])

    subgraph Mail["Gmail + Pub/Sub"]
        Gmail["📧 Gmail Inbox"]
        Ngrok["🌐 ngrok tunnel"]
    end

    subgraph Ballerina["Agent Builder"]
        Trigger["⚡ Gmail Trigger\nonNewEmail :8090"]
        Offer["🤖 Offer Letter Agent"]
        Accept["🤖 Acceptance &\nProvisioning Agent"]
    end

    subgraph Services["External Services"]
        Sheets["📊 Google Sheets\nCandidate store"]
        PDF["📄 PDF API Hub\ngenerate offer letter"]
        WSO2["🔐 WSO2 IS / Asgardeo\nSCIM 2.0 accounts"]
    end

    %% Trigger flow
    HR -- "intake / reply email" --> Gmail
    Gmail -- "Pub/Sub push" --> Ngrok
    Ngrok -- "forward" --> Trigger

    %% Routing
    Trigger -- "subject ~ 'New Candidate'" --> Offer
    Trigger -- "other email" --> Accept

    %% Phase 1 tools - call (solid); dotted return only where the agent uses the result
    Offer -- "saveCandidateToSheets" --> Sheets
    Offer -- "generateOfferLetterPDF" --> PDF
    PDF -. "PDF file path" .-> Offer
    Offer -- "sendOfferLetterEmail" --> Gmail

    %% Phase 2 tools - call (solid); dotted return only where the agent uses the result
    Accept -- "fetchUnreadEmails" --> Gmail
    Gmail -. "unread replies" .-> Accept
    Accept -- "lookupCandidateByEmail" --> Sheets
    Sheets -. "rowNumber｜name" .-> Accept
    Accept -- "createWorkspaceAccount" --> WSO2
    WSO2 -. "workEmail｜password" .-> Accept
    Accept -- "sendCredentialsEmail" --> Gmail
    Accept -- "markCandidateProvisioned" --> Sheets

    %% Node styling
    classDef userNode fill:#D6EAF8,stroke:#2AABEE,stroke-width:3px,color:#1A5276
    classDef mailNode fill:#D6EAF8,stroke:#2AABEE,stroke-width:2px,color:#1A5276
    classDef agentNode fill:#EDE7F6,stroke:#7E57C2,stroke-width:2px,color:#4A235A
    classDef svcNode fill:#FFF8E1,stroke:#FFB300,stroke-width:2px,color:#7D5A00

    class HR userNode
    class Gmail,Ngrok mailNode
    class Trigger,Offer,Accept agentNode
    class Sheets,PDF,WSO2 svcNode

    %% Subgraph styling
    style Mail fill:#EBF5FB,stroke:#2AABEE,stroke-width:2px,color:#1A5276
    style Ballerina fill:#F4ECF7,stroke:#7E57C2,stroke-width:2px,color:#4A235A
    style Services fill:#FFFDE7,stroke:#FFB300,stroke-width:2px,color:#7D5A00
```

## Prerequisites

- ngrok ([download for your OS](https://ngrok.com/download) or `brew install ngrok` on Mac) to expose the local webhook over HTTPS for Pub/Sub push
- A Google Cloud project with the **Gmail API** and **Google Sheets API** enabled, OAuth 2.0 credentials (client ID / secret / refresh token), and a **Pub/Sub topic** for Gmail push notifications
- A **Google Sheet** with a tab (default `Candidates`) to hold candidate rows
- A **PDF API Hub** account and API key from [pdfapihub.com](https://pdfapihub.com)
- A **WSO2 Identity Server / Asgardeo** organization with an application that has the SCIM user-management scope (`internal_user_mgt_create`)
- WSO2 Integrator, with the default WSO2 model provider configured. In WSO2 Integrator, run the **Configure default WSO2 model provider** command. It adds the provider's settings to `Config.toml`.

### Getting OAuth2 tokens for Google APIs

1. Create a project in [Google Cloud Console](https://console.cloud.google.com)
2. Enable the **Gmail API** and **Google Sheets API**
3. Create OAuth 2.0 credentials (Desktop app type)
4. Use the OAuth Playground and include these scopes when authorizing:
   - `https://www.googleapis.com/auth/gmail.modify`
   - `https://www.googleapis.com/auth/spreadsheets`
5. Exchange for a single refresh token. The same client ID, client secret, and refresh token are shared by the Gmail client, the Gmail trigger, and the Sheets client, so the token must be authorized with **both** scopes above.

### Setting up the Gmail Pub/Sub trigger

1. In your Google Cloud project, create a **Pub/Sub topic** and grant `gmail-api-push@system.gserviceaccount.com` the **Pub/Sub Publisher** role on it
2. Note the **project ID** that owns the topic (this is `gmailProject`)
3. The trigger pushes events to `gmailCallbackUrl`, which must be a public HTTPS URL forwarding to `gmailListenPort` (use the ngrok URL from the next section)

### Setting up WSO2 Identity Server / Asgardeo

1. Create an organization in [Asgardeo](https://console.asgardeo.io) (or use your WSO2 IS org name); this is `asgardeoOrg`
2. Register an **M2M application** and note its client ID and secret
3. Authorize the application for the SCIM user-creation scope `internal_user_mgt_create`
4. Set `workspaceDomain` to the email domain used for provisioned work accounts (e.g. `abc.com`)

## Configuration

Provide the configuration through a `Config.toml` file in the sample root:

```toml
# Added by the "Configure default WSO2 model provider" command.
[ballerina.ai.wso2ProviderConfig]
serviceUrl  = "<SERVICE_URL>"
accessToken = "<ACCESS_TOKEN>"

[wso2org.employeeOnboarding]
# Google OAuth2 (shared by the Gmail client, the Gmail trigger, and the Sheets client)
googleClientId     = "<Google client ID>"
googleClientSecret = "<Google client secret>"
googleRefreshToken = "<Google OAuth2 refresh token with gmail.modify + spreadsheets scopes>"

# Google Sheets
sheetsSpreadsheetId = "<candidate spreadsheet ID>"
sheetsTabName       = "Candidates"

# PDF generation
pdfApiHubKey = "<your PDF API Hub key>"

# WSO2 Identity Server / Asgardeo (SCIM 2.0)
asgardeoOrg          = "<your Asgardeo org>"
asgardeoClientId     = "<Asgardeo M2M client ID>"
asgardeoClientSecret = "<Asgardeo M2M client secret>"
workspaceDomain      = "<work email domain, e.g. abc.com>"

# Email identity
senderEmail = "<from-address for outgoing email>"

# Gmail trigger (Google Cloud Pub/Sub push)
gmailProject    = "<GCP project ID that owns the Pub/Sub topic>"
gmailCallbackUrl = "https://<your-ngrok-subdomain>.ngrok-free.app"
gmailListenPort = 8090
intakeSubject   = "New Candidate"
```

## Usage Instructions

1. Start ngrok in a separate terminal:

   ```bash
   ngrok http 8090
   ```

2. Copy the `https://xxxx.ngrok-free.app` URL shown by ngrok. Open `Config.toml` in the sample root and update:

   ```toml
   gmailCallbackUrl = "https://xxxx.ngrok-free.app"
   ```

3. Start the agent in a second terminal:

   ```bash
   cd <sample-root>
   bal run
   ```

   The listener starts on `gmailListenPort` (default `8090`) and waits for Gmail push events. In VS Code you can also press **F5** to launch with the debugger.

---

### Trying it out

Once the agent is running, drive the two phases from your inbox:

1. **Trigger Phase 1: send an intake email.**

   Send an email to the watched inbox with a subject containing `New Candidate` and a body with the candidate's details:

   ```
   Subject: New Candidate

   Name: Jane Doe
   Email: jane.doe@example.com
   Address: 12 Main St, Colombo
   Job Title: Software Engineer
   Department: Engineering
   Salary: 120000
   Banking Info: Bank XYZ, Acc 1234567890
   ```

   The Offer Letter Agent records Jane in Google Sheets, generates a PDF offer letter, and emails it to her. This is where the candidate row is **created**, with the status set to `no`:

   | Field | Notes |
   |-------|-------|
   | name | |
   | email | Candidate's personal email (used for lookup) |
   | address | |
   | jobTitle | |
   | department | |
   | salary | |
   | bankingInfo | |
   | status | `no` when the row is created in Phase 1 |

2. **Trigger Phase 2: accept the offer.**

   Reply to the offer letter (subject `Re: Your Offer Letter`) with an acceptance message:

   ```
   I accept the offer. Looking forward to joining!
   ```

   The Acceptance & Provisioning Agent confirms the acceptance, creates a workspace account in WSO2 Identity Server, emails the new credentials, and **updates** the existing row: the status flips from `no` to `yes`. Re-sending the same reply is safe, as already-provisioned candidates are skipped.
