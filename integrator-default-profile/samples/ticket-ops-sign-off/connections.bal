import ballerinax/postgresql;
import ballerinax/postgresql.driver as _;
import ballerinax/telegram;

final postgresql:Client db = check new (dbHost, dbUser, dbPassword, dbName, dbPort);

final telegram:Client telegramClient = check new ({accessToken: telegramBotToken});
