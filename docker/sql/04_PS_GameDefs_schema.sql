-- Shaiya Episode 6 - Game Definitions Schema
-- Creates ProductList and related tables

USE PS_GameDefs;
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'ProductList')
BEGIN
    CREATE TABLE ProductList (
        ProductID INT PRIMARY KEY,
        ProductName NVARCHAR(256),
        Price INT,
        CashOnly BIT DEFAULT 0,
        CreatedDate DATETIME DEFAULT GETDATE()
    );
    PRINT 'Created table: ProductList';
END
GO

-- Insert sample product data for cash shop
IF NOT EXISTS (SELECT * FROM ProductList WHERE ProductID = 1)
BEGIN
    INSERT INTO ProductList (ProductID, ProductName, Price, CashOnly) VALUES
    (1, 'Premium Weapon Box', 1000, 1),
    (2, 'Premium Armor Box', 1000, 1),
    (3, 'Stat Reset Potion', 500, 1),
    (4, 'Teleport Scroll Pack', 300, 0),
    (5, 'Resurrection Stone', 200, 0),
    (6, 'Mana Potion x10', 100, 0),
    (7, 'Health Potion x10', 100, 0),
    (8, 'Stamina Potion x5', 150, 0),
    (9, 'Experience Booster +50%', 2000, 1),
    (10, 'Rare Pet Egg', 3000, 1);
    
    PRINT 'Inserted sample product rows';
END
GO
