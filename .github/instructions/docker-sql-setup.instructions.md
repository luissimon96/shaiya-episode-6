# SQL Server Setup & Maintenance Instructions

Comprehensive guide for maintaining and extending the Shaiya Episode 6 SQL Server Docker setup.

## Overview

The Docker setup uses **idempotent SQL scripts** that execute automatically on first boot. Scripts are numbered (`NN_*.sql`) to control execution order. The container persists data in a named volume and only runs initialization once (tracked by flag file).

## SQL Script Conventions

| Script | Purpose | Execution Order |
|--------|---------|-----------------|
| `01_create_databases.sql` | Create 3 databases | 1st |
| `02_PS_GameDefs_ExpDefs.sql` | EXP table (267 rows) | 2nd |
| `03_PS_GameDefs_StatusDefs.sql` | Status table (480 rows) | 3rd |
| `04_PS_GameDefs_schema.sql` | ProductList, misc tables | 4th |
| `05_PS_GameData_schema.sql` | Character/inventory tables | 5th |
| `06_PS_UserData_schema.sql` | User account tables | 6th |
| `07_PS_UserData_procedures.sql` | PS_UserData procedures | 7th |
| `08_PS_GameData_procedures.sql` | PS_GameData procedures | 8th |

### Critical Dependencies

- **Script 07 → Script 08:** PS_GameData procedures call `PS_UserData.dbo.usp_Update_UserPoint`. If 07 doesn't run before 08, procedure creation fails at runtime.
- Solution: Numeric prefix ensures alphabetical execution order.

## Adding New SQL Objects

### Step 1: Create Idempotent Script

All scripts must be safe to run multiple times:

```sql
-- ✅ GOOD: DROP IF EXISTS
DROP TABLE IF EXISTS MyTable;
CREATE TABLE MyTable (
    ID INT PRIMARY KEY,
    Name NVARCHAR(256)
);

-- ✅ GOOD: CREATE OR ALTER (stored procedures)
CREATE OR ALTER PROCEDURE usp_MyProcedure
    @Param INT
AS
BEGIN
    SELECT @Param;
END;

-- ✅ GOOD: IF NOT EXISTS check
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'MyTable')
BEGIN
    CREATE TABLE MyTable (...);
END;

-- ❌ BAD: Non-idempotent (fails on re-run)
CREATE TABLE MyTable (...);
CREATE PROCEDURE usp_MyProcedure ...;
```

### Step 2: Name Script with Correct Prefix

- New database → `01a_my_database.sql`
- New PS_GameDefs table → `04a_my_table.sql`
- New PS_GameData table → `05a_my_table.sql`
- New PS_UserData table → `06a_my_table.sql`
- New procedures (if cross-db) → `07a_` or `08a_` depending on database

### Step 3: Add to `docker/sql/` Directory

```bash
docker/sql/
├── 04_PS_GameDefs_schema.sql
├── 04a_my_new_defs.sql          # Your new script
└── 04b_another_schema.sql
```

### Step 4: Rebuild Container

```bash
docker compose down -v     # Remove old data
docker compose up -d --build
```

## Shell Script Requirements

### Encoding & Line Endings

- **MUST:** LF line endings (Unix-style), NOT CRLF (Windows)
- **MUST:** NO UTF-8 BOM (Byte Order Mark)
- **REASON:** `/bin/bash: bad interpreter` errors at runtime

Windows editors (Notepad, VS Code) default to CRLF. The Dockerfile includes safeguards:

```dockerfile
RUN dos2unix /var/opt/mssql/init.sh && \
    sed -i 's/\r$//' /var/opt/mssql/init.sh && \
    chmod +x /var/opt/mssql/init.sh
```

### Writing Shell Scripts Safely (PowerShell)

```powershell
# ✅ GOOD: Uses UTF8 without BOM
$content = @"
#!/bin/bash
set -e
echo "Hello"
"@
[System.IO.File]::WriteAllText("init.sh", $content, (New-Object System.Text.UTF8Encoding $false))

# ❌ BAD: Produces UTF-8 BOM
$content | Out-File -Encoding UTF8 -FilePath init.sh

# ❌ BAD: Produces CRLF
Set-Content -Path init.sh -Value $content
```

## Deployment Scenarios

### Scenario 1: Add New Table to PS_GameData

1. Create `docker/sql/05a_my_characters.sql`:
```sql
USE PS_GameData;
GO

IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'CharEquipment')
BEGIN
    CREATE TABLE CharEquipment (
        EquipID INT PRIMARY KEY IDENTITY(1,1),
        CharID INT NOT NULL,
        ItemCode INT NOT NULL,
        Slot INT,
        CreatedDate DATETIME DEFAULT GETDATE()
    );
END
GO
```

2. Rebuild:
```bash
docker compose down -v && docker compose up -d --build
```

### Scenario 2: Add Cross-Database Procedure

1. Create `docker/sql/08a_my_procedures.sql`:
```sql
USE PS_GameData;
GO

CREATE OR ALTER PROCEDURE usp_My_CrossDB_Query
    @UserUID INT
AS
BEGIN
    SELECT UserID, Point 
    FROM PS_UserData.dbo.Users_Master 
    WHERE UserUID = @UserUID;
END;
GO
```

2. **Ensure it runs AFTER 07** (procedure depends on PS_UserData.usp_Update_UserPoint)

3. Rebuild:
```bash
docker compose down -v && docker compose up -d --build
```

### Scenario 3: Restore from Backup

1. Place `.bak` file in container volume:
```bash
docker cp mybackup.bak shaiya-sqlserver:/var/opt/mssql/backup/
```

2. Restore:
```bash
docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456 \
  -Q "RESTORE DATABASE PS_GameDefs FROM DISK = '/var/opt/mssql/backup/mybackup.bak'"
```

## Validation Checklist

When modifying Docker setup:

- [ ] All SQL scripts use `DROP TABLE IF EXISTS` or `IF NOT EXISTS`
- [ ] Procedures use `CREATE OR ALTER`
- [ ] Shell scripts have LF line endings, no UTF-8 BOM
- [ ] Script names follow `NN_` prefix convention
- [ ] Cross-database dependencies are ordered correctly (07 before 08)
- [ ] Dockerfile runs `dos2unix` and `sed` on shell scripts
- [ ] Container builds without errors: `docker compose build`
- [ ] First boot initializes all databases: `docker compose up -d`
- [ ] Data persists across restarts: `docker compose restart`
- [ ] Scripts are re-idempotent: `docker compose down -v && docker compose up -d`

## Troubleshooting Maintenance Issues

### Container exits immediately

```bash
docker logs shaiya-sqlserver
```

Common causes:
- Shell script encoding error (CRLF or UTF-8 BOM)
- SQL syntax error
- Permission denied on shell scripts

### Procedures not found

Verify execution order and cross-database dependencies:

```bash
docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456 \
  -Q "SELECT OBJECT_ID('PS_UserData.dbo.usp_Update_UserPoint')"
```

If NULL, script 07 didn't run.

### Data not persisting

Verify volume is intact:

```bash
docker volume inspect shaiya_sqldata
# Check "Mountpoint" is still valid

docker exec shaiya-sqlserver ls -la /var/opt/mssql/
```

## Performance Tuning

### Increase Memory Limit

Edit `.env`:
```bash
MEMORY_LIMIT=4g
```

Rebuild:
```bash
docker compose down && docker compose up -d --build
```

### Add Indexes

Extend relevant script (e.g., `docker/sql/05a_indexes.sql`):

```sql
USE PS_GameData;
GO

IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Chars_Level')
BEGIN
    CREATE INDEX IX_Chars_Level ON Chars(Level);
END
GO
```

---

**Version:** 1.0  
**Last Updated:** 2026-04-29  
**Target Audience:** Maintainers and operators
