// HMAC key used to sign the Approve/Reject button payloads (at least 32 characters).
configurable string secretKey = ?;

// How long the manager has to decide, in seconds.
configurable int approvalTtlSeconds = 86400;

// Telegram trigger: bot token (from @BotFather), the port the webhook listens on, and the
// public HTTPS URL that forwards to that port. The listener registers it as the bot's webhook.
configurable string telegramBotToken = ?;
configurable int port = 8090;
configurable string webhookUrl = ?;

// Telegram user ID of the manager who approves requests (also the chat that receives them).
configurable int managerChatId = ?;

// Postgres connection.
configurable string dbHost = "localhost";
configurable int dbPort = 5432;
configurable string dbUser = "postgres";
configurable string dbPassword = ?;
configurable string dbName = "approvals";
