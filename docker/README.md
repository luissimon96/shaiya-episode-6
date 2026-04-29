# 🐳 Shaiya Episode 6 - Docker & SQL Server Setup

Complete Docker containerization guide for Shaiya Episode 6 SQL Server database with automated initialization.

## 📋 Table of Contents

- [Quick Start](#quick-start)
- [Directory Structure](#directory-structure)
- [Database Schema](#database-schema)
- [Configuration](#configuration)
- [Troubleshooting](#troubleshooting)
- [Advanced Usage](#advanced-usage)
- [Extension Guide](#extension-guide)

---

## 🚀 Quick Start

### Prerequisites
- Docker Desktop installed and running
- 2GB+ RAM available for SQL Server container
- Port 1433 available (or configured differently)

### Start SQL Server

```bash
cd docker
docker compose up -d
```

Verify it's running:
```bash
docker ps | grep shaiya-sqlserver
```

Connect with SQL Server Management Studio or Azure Data Studio:
```
Server: localhost,1433
User: sa
Password: Shaiya@123456
```

### Stop SQL Server

```bash
docker compose down
```

### View Logs

```bash
docker logs shaiya-sqlserver -f
```

---

## 📁 Directory Structure

```
docker/
├── Dockerfile              # SQL Server 2019 image definition
├── docker-compose.yml      # Container orchestration
├── entrypoint.sh          # Container startup script (LF, no BOM)
├── init.sh                # Database initialization script (LF, no BOM)
├── .env.example           # Configuration template
├── .gitignore             # Prevents .env from being committed
├── README.md              # This file
├── QUICKSTART.md          # Quick reference
├── Makefile               # Convenience commands
└── sql/
    ├── 01_create_databases.sql           # Creates 3 databases
    ├── 02_PS_GameDefs_ExpDefs.sql        # EXP table (267 rows)
    ├── 03_PS_GameDefs_StatusDefs.sql     # Status table (480 rows)
    ├── 04_PS_GameDefs_schema.sql         # ProductList table
    ├── 05_PS_GameData_schema.sql         # Char/inventory tables
    ├── 06_PS_UserData_schema.sql         # User account tables
    ├── 07_PS_UserData_procedures.sql     # User point procedures
    └── 08_PS_GameData_procedures.sql     # Cash shop procedures
```

---

## 🗄️ Database Schema

### PS_GameDefs
Game-wide definitions and constants.

| Table | Rows | Purpose |
|-------|------|---------|
| `ExpDefs` | 267 | Level progression (EXP per level) |
| `StatusDefs` | 480 | Game status effects/buffs/debuffs |
| `ProductList` | 10 | Cash shop items |

### PS_GameData
Runtime game data (characters, items, inventory).

| Table | Purpose |
|-------|---------|
| `Chars` | Character information (level, location, stats) |
| `PointLog` | Cash point transaction log |
| `UserStoredPointItems` | Inventory of cash-shop purchased items |

**Procedures:**
- `usp_Check_Char_Name` - Validate character name availability
- `usp_Read_User_CashPoint_UsersMaster` - Cross-database user lookup
- `usp_Save_User_BuyPointItems2` - Save purchased items
- `usp_Save_User_GiftPointItems2` - Save gift items

### PS_UserData
User account management.

| Table | Purpose |
|-------|---------|
| `Users_Master` | User accounts (login, password, points) |

**Procedures:**
- `usp_Update_UserPoint` - Update user's cash points

---

## ⚙️ Configuration

### .env File

Copy `.env.example` to `.env` and customize:

```bash
cp .env.example .env
```

Available variables:
```bash
# SQL Server password (NEVER use default in production!)
MSSQL_SA_PASSWORD=Shaiya@123456

# TCP port (default 1433)
MSSQL_PORT=1433

# Optional resource limits
# MEMORY_LIMIT=2g
# CPUS_LIMIT=2
```

### Port Customization

To use a different port (e.g., 1434):

**In `.env`:**
```bash
MSSQL_PORT=1434
```

**Then connect with:**
```
Server: localhost,1434
```

### Password Management

**Development:** Default `Shaiya@123456` is fine.

**Production:** 
1. Set strong password in `.env`
2. Never commit `.env` to version control (`.gitignore` prevents this)
3. Update connection strings in game server config (`.ini` files)

---

## 🔧 Advanced Usage

### Rebuild Image

Force rebuild after changes to Dockerfile or SQL scripts:

```bash
docker compose down
docker compose up -d --build
```

### Reset All Data

⚠️ **WARNING: This deletes all databases!**

```bash
docker compose down -v
docker compose up -d
```

### Access Database Directly

```bash
# Interactive SQL shell
docker exec -it shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456

# Execute single query
docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456 \
  -Q "SELECT * FROM PS_UserData.dbo.Users_Master"
```

### View Container Stats

```bash
docker stats shaiya-sqlserver
```

### Custom SQL Scripts

Add new scripts to `sql/` directory with `NN_` prefix (e.g., `09_my_script.sql`). They auto-execute alphabetically on first boot.

**Important:** Make scripts idempotent with `DROP TABLE IF EXISTS`, `CREATE OR ALTER`, etc.

---

## 🐛 Troubleshooting

### Container Won't Start

**Check logs:**
```bash
docker logs shaiya-sqlserver
```

**Common issues:**
- Port 1433 already in use → Use different port in `.env`
- Insufficient disk space → Free up space or use external volume
- Memory issues → Increase Docker memory allocation

### Databases Not Created

**Verify initialization ran:**
```bash
docker exec shaiya-sqlserver ls -la /var/opt/mssql/sql/
docker exec shaiya-sqlserver cat /var/opt/mssql/.shaiya_initialized
```

**Manual re-init (deletes data):**
```bash
docker exec shaiya-sqlserver rm /var/opt/mssql/.shaiya_initialized
docker restart shaiya-sqlserver
```

### Connection Refused

1. Verify container is running: `docker ps`
2. Verify port is exposed: `docker port shaiya-sqlserver`
3. Test connectivity:
   ```bash
   docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
     -S localhost,1433 -U sa -P Shaiya@123456 -Q "SELECT 1"
   ```

### Procedures Not Available

**Verify PS_UserData procedures exist:**
```bash
docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456 \
  -Q "EXEC PS_UserData.INFORMATION_SCHEMA.ROUTINES"
```

---

## 📚 Extension Guide

### Adding New Database

1. Create `docker/sql/09_my_database.sql`:
```sql
USE master;
GO

IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'MyDatabase')
BEGIN
    CREATE DATABASE MyDatabase;
END
GO
```

2. Rebuild:
```bash
docker compose down -v
docker compose up -d --build
```

### Adding New Tables

1. Update `docker/sql/05_PS_GameData_schema.sql` or create `docker/sql/05a_my_tables.sql`
2. Use idempotent pattern:
```sql
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'MyTable')
BEGIN
    CREATE TABLE MyTable (
        ID INT PRIMARY KEY IDENTITY(1,1),
        Name NVARCHAR(256)
    );
END
GO
```

3. Rebuild:
```bash
docker compose down -v
docker compose up -d --build
```

### Backup Database

```bash
# Backup to host
docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456 \
  -Q "BACKUP DATABASE PS_GameDefs TO DISK = '/var/opt/mssql/backup/PS_GameDefs.bak'"

# Copy from container
docker cp shaiya-sqlserver:/var/opt/mssql/backup/PS_GameDefs.bak ./backup/
```

### Restore Database

```bash
docker exec shaiya-sqlserver /opt/mssql-tools18/bin/sqlcmd \
  -S localhost,1433 -U sa -P Shaiya@123456 \
  -Q "RESTORE DATABASE PS_GameDefs FROM DISK = '/var/opt/mssql/backup/PS_GameDefs.bak'"
```

---

## 📖 Related Documentation

- `QUICKSTART.md` - Quick reference for common commands
- `Makefile` - Convenience shortcuts
- `.github/instructions/docker-sql-setup.instructions.md` - Maintainer guide
- `STARTUP_GUIDE.md` - Complete server startup workflow

---

## 🔑 Key Technical Details

- **SQL Server Version:** 2019 (Express edition in container)
- **Init Pattern:** Idempotent scripts with `IF NOT EXISTS` checks
- **Script Order:** NN_ prefix controls execution order
- **Cross-DB Dependency:** Script 07 must run before 08 (PS_GameData procedures call PS_UserData.usp_Update_UserPoint)
- **Shell Encoding:** LF line endings, no UTF-8 BOM (enforced in Dockerfile)
- **Persistence:** Docker named volume `shaiya_sqldata` preserves data across restarts

---

**Version:** 1.0  
**Last Updated:** 2026-04-29  
**Status:** Production Ready
