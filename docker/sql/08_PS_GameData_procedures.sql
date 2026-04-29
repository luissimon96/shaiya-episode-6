-- Shaiya Episode 6 - Game Data Procedures
-- Creates cash shop and character management procedures

USE PS_GameData;
GO

-- Check if character name is available
IF OBJECT_ID('usp_Check_Char_Name', 'P') IS NOT NULL
    DROP PROCEDURE usp_Check_Char_Name;
GO

CREATE PROCEDURE usp_Check_Char_Name
    @CharName NVARCHAR(256)
AS
BEGIN
    SET NOCOUNT ON;
    
    SELECT COUNT(*) AS NameExists
    FROM Chars
    WHERE CharName = @CharName AND Deleted = 0;
END;
GO

PRINT 'Created procedure: usp_Check_Char_Name';
GO

-- Read user cash points from PS_UserData
IF OBJECT_ID('usp_Read_User_CashPoint_UsersMaster', 'P') IS NOT NULL
    DROP PROCEDURE usp_Read_User_CashPoint_UsersMaster;
GO

CREATE PROCEDURE usp_Read_User_CashPoint_UsersMaster
    @UserUID INT
AS
BEGIN
    SET NOCOUNT ON;
    
    SELECT UserUID, UserID, Point
    FROM PS_UserData.dbo.Users_Master
    WHERE UserUID = @UserUID;
END;
GO

PRINT 'Created procedure: usp_Read_User_CashPoint_UsersMaster';
GO

-- Save purchased items
IF OBJECT_ID('usp_Save_User_BuyPointItems2', 'P') IS NOT NULL
    DROP PROCEDURE usp_Save_User_BuyPointItems2;
GO

CREATE PROCEDURE usp_Save_User_BuyPointItems2
    @UserUID INT,
    @ItemCode INT,
    @ItemCount INT = 1,
    @ExpiryDays INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        INSERT INTO UserStoredPointItems (UserUID, ItemCode, ItemCount, ExpiryDate)
        VALUES (
            @UserUID,
            @ItemCode,
            @ItemCount,
            CASE WHEN @ExpiryDays IS NOT NULL THEN DATEADD(DAY, @ExpiryDays, GETDATE()) ELSE NULL END
        );
        
        RETURN 0;
    END TRY
    BEGIN CATCH
        RETURN -1;
    END CATCH
END;
GO

PRINT 'Created procedure: usp_Save_User_BuyPointItems2';
GO

-- Save gift items
IF OBJECT_ID('usp_Save_User_GiftPointItems2', 'P') IS NOT NULL
    DROP PROCEDURE usp_Save_User_GiftPointItems2;
GO

CREATE PROCEDURE usp_Save_User_GiftPointItems2
    @UserUID INT,
    @ItemCode INT,
    @ItemCount INT = 1,
    @ExpiryDays INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        INSERT INTO UserStoredPointItems (UserUID, ItemCode, ItemCount, ExpiryDate)
        VALUES (
            @UserUID,
            @ItemCode,
            @ItemCount,
            CASE WHEN @ExpiryDays IS NOT NULL THEN DATEADD(DAY, @ExpiryDays, GETDATE()) ELSE NULL END
        );
        
        RETURN 0;
    END TRY
    BEGIN CATCH
        RETURN -1;
    END CATCH
END;
GO

PRINT 'Created procedure: usp_Save_User_GiftPointItems2';
GO
