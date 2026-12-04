import ballerinax/ibm.db2;

final db2:Client db2Client = check new (db2Host, db2User, db2Password, db2Database, db2Port);
