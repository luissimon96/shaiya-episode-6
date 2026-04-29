-- Shaiya Episode 6 - Create Databases
-- Creates the three main databases for Shaiya server operation

USE master;
GO

-- Create PS_GameDefs database
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'PS_GameDefs')
BEGIN
    CREATE DATABASE PS_GameDefs;
    PRINT 'Created database: PS_GameDefs';
END
ELSE
    PRINT 'Database PS_GameDefs already exists';

-- Create PS_GameData database
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'PS_GameData')
BEGIN
    CREATE DATABASE PS_GameData;
    PRINT 'Created database: PS_GameData';
END
ELSE
    PRINT 'Database PS_GameData already exists';

-- Create PS_UserData database
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'PS_UserData')
BEGIN
    CREATE DATABASE PS_UserData;
    PRINT 'Created database: PS_UserData';
END
ELSE
    PRINT 'Database PS_UserData already exists';

GO
