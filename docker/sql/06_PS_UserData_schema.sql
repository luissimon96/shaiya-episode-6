-- Shaiya Episode 6 - User Data Schema
-- Creates user account management tables

USE PS_UserData;
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Users_Master')
BEGIN
    CREATE TABLE Users_Master (
        UserUID INT PRIMARY KEY IDENTITY(1,1),
        UserID VARCHAR(256) UNIQUE NOT NULL,
        Password VARCHAR(256) NOT NULL,
        Point INT DEFAULT 0,
        RecordDate DATETIME DEFAULT GETDATE(),
        LastLogin DATETIME DEFAULT GETDATE(),
        Status TINYINT DEFAULT 0
    );
    PRINT 'Created table: Users_Master';
END
GO

-- Create index for faster login lookups
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Users_Master_UserID')
BEGIN
    CREATE INDEX IX_Users_Master_UserID ON Users_Master(UserID);
    PRINT 'Created index: IX_Users_Master_UserID';
END
GO
