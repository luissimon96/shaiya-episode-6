-- Shaiya Episode 6 - Game Data Schema
-- Creates character, inventory, and logging tables

USE PS_GameData;
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Chars')
BEGIN
    CREATE TABLE Chars (
        CharID INT PRIMARY KEY IDENTITY(1,1),
        CharName NVARCHAR(256) UNIQUE NOT NULL,
        UserUID INT NOT NULL,
        Level INT DEFAULT 1,
        Experience BIGINT DEFAULT 0,
        Gold BIGINT DEFAULT 0,
        Map INT DEFAULT -1,
        X FLOAT DEFAULT 1.0,
        Y FLOAT DEFAULT 1.0,
        Z FLOAT DEFAULT 1.0,
        Class INT DEFAULT 0,
        Gender INT DEFAULT 0,
        CreatedDate DATETIME DEFAULT GETDATE(),
        LastLogin DATETIME DEFAULT GETDATE(),
        Deleted BIT DEFAULT 0
    );
    PRINT 'Created table: Chars';
END
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'PointLog')
BEGIN
    CREATE TABLE PointLog (
        LogID INT PRIMARY KEY IDENTITY(1,1),
        CharID INT NOT NULL,
        PointChange INT NOT NULL,
        Reason NVARCHAR(256),
        LogDate DATETIME DEFAULT GETDATE()
    );
    PRINT 'Created table: PointLog';
END
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'UserStoredPointItems')
BEGIN
    CREATE TABLE UserStoredPointItems (
        ItemID INT PRIMARY KEY IDENTITY(1,1),
        UserUID INT NOT NULL,
        ItemCode INT NOT NULL,
        ItemCount INT DEFAULT 1,
        StoreDate DATETIME DEFAULT GETDATE(),
        ExpiryDate DATETIME NULL
    );
    PRINT 'Created table: UserStoredPointItems';
END
GO
