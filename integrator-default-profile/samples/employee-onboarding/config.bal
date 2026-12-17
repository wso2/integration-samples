// Shared Google OAuth2 credentials, used by the Gmail client, the Gmail trigger, and the
// Sheets client. The refresh token must be issued with both the gmail.modify and the
// spreadsheets scopes.
configurable string googleClientId = ?;
configurable string googleClientSecret = ?;
configurable string googleRefreshToken = ?;

configurable string sheetsSpreadsheetId = ?;
configurable string sheetsTabName = "Candidates";

configurable string pdfApiHubKey = ?;

configurable string asgardeoOrg = ?;
configurable string asgardeoClientId = ?;
configurable string asgardeoClientSecret = ?;
configurable string workspaceDomain = ?;

configurable string senderEmail = ?;

// Gmail trigger (Google Cloud Pub/Sub push). Reuses the shared Google OAuth credentials above.
configurable string gmailProject = ?;                 // GCP project ID that owns the Pub/Sub topic
configurable string gmailCallbackUrl = ?;             // public HTTPS URL Gmail/Pub/Sub pushes events to
configurable int gmailListenPort = 8090;              // local port the webhook listens on
configurable string intakeSubject = "New Candidate";  // subject marker that flags a Phase 1 intake email
