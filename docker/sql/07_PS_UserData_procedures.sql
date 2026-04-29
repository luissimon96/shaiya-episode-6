-- Shaiya Episode 6 - User Data Procedures
-- Creates stored procedures for user point management

USE PS_UserData;
GO

-- Procedure to update user points (called by PS_GameData procedures)
IF OBJECT_ID('usp_Update_UserPoint', 'P') IS NOT NULL
    DROP PROCEDURE usp_Update_UserPoint;
GO

CREATE PROCEDURE usp_Update_UserPoint
    @UserUID INT,
    @PointChange INT
AS
BEGIN
    SET NOCOUNT ON;
    
    BEGIN TRY
        UPDATE Users_Master
        SET Point = Point + @PointChange,
            LastLogin = GETDATE()
        WHERE UserUID = @UserUID;
        
        IF @@ROWCOUNT = 0
        BEGIN
            RAISERROR('User not found', 16, 1);
        END
        
        RETURN 0;
    END TRY
    BEGIN CATCH
        RETURN -1;
    END CATCH
END;
GO

PRINT 'Created procedure: usp_Update_UserPoint';
GO
