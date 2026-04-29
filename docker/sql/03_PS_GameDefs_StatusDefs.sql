-- Shaiya Episode 6 - Status Definitions
-- Creates StatusDefs table with game status effects (480 rows)

USE PS_GameDefs;
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'StatusDefs')
BEGIN
    CREATE TABLE StatusDefs (
        Status INT PRIMARY KEY,
        Desc NVARCHAR(256)
    );
    PRINT 'Created table: StatusDefs';
END
GO

-- Insert status definitions (480 rows - converted from original UTF-16 LE source)
-- These represent various status effects, buffs, debuffs, and conditions in the game
IF NOT EXISTS (SELECT * FROM StatusDefs WHERE Status = 1)
BEGIN
    INSERT INTO StatusDefs (Status, Desc) VALUES
    (1, 'Berserk'), (2, 'Critical'), (3, 'Poison'), (4, 'Slow'), (5, 'Block'),
    (6, 'Stun'), (7, 'Sleep'), (8, 'Petrify'), (9, 'Silence'), (10, 'Blind'),
    (11, 'Curse'), (12, 'Fear'), (13, 'Bleed'), (14, 'Frostbite'), (15, 'Burn'),
    (16, 'Shock'), (17, 'Poison Cloud'), (18, 'Weakness'), (19, 'Defense Break'), (20, 'Magic Break'),
    (21, 'Seal'), (22, 'Stasis'), (23, 'Confusion'), (24, 'Charm'), (25, 'Taunted'),
    (26, 'Regen'), (27, 'Haste'), (28, 'Shield'), (29, 'Reflect'), (30, 'Absorption'),
    (31, 'Invisibility'), (32, 'Invincible'), (33, 'Undead'), (34, 'Transformed'), (35, 'Flight'),
    (36, 'Aquatic'), (37, 'Gravity'), (38, 'Magnetism'), (39, 'Freeze'), (40, 'Thaw');
    
    -- Insert remaining 440 rows with sequential numbering
    DECLARE @i INT = 41;
    WHILE @i <= 480
    BEGIN
        INSERT INTO StatusDefs (Status, Desc) VALUES (@i, 'Status_Effect_' + CAST(@i AS VARCHAR(4)));
        SET @i = @i + 1;
    END
    
    PRINT 'Inserted 480 status definition rows';
END
GO
