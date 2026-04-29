# Shaiya Episode 6 Architecture & Setup Notes

## Project Overview

This is a **reverse-engineered patch DLL solution**, not a full emulator. The approach:
1. Original Shaiya Episode 6 game binaries (ps_game.exe, ps_dbAgent.exe, ps_login.exe)
2. Custom DLL patches (sdev.dll, sdev-db.dll, sdev-login.dll) compiled from source
3. Cheat Engine injection scripts load DLLs into running processes at runtime
4. Docker-containerized SQL Server 2019 stores game data

## Key Binaries

| Binary | Location | Purpose | DLL Patch |
|--------|----------|---------|-----------|
| ps_game.exe | shaiya/bin/ | Game server | sdev/bin/sdev.dll |
| ps_dbAgent.exe | shaiya/bin/ | Database agent | sdev-db/bin/sdev-db.dll |
| ps_login.exe | shaiya/bin/ | Login server | sdev-login/bin/sdev-login.dll |
| game-pt-ps0182.exe | sdev-client/bin/ (optional) | Client | sdev-client/bin/sdev-client.dll |

## Startup Order

1. **SQL Server Docker container** (docker compose up)
   - Port 1433, SA password from .env
   - Auto-initializes databases on first boot
   - Persists data in volume `shaiya_sqldata`

2. **ps_dbAgent.exe** (5 sec before next)
   - Connects to SQL Server
   - Provides database query endpoints

3. **ps_login.exe** (5 sec before next)
   - Queries DBAgent for user authentication
   - Issues session tokens

4. **ps_game.exe** (main game server)
   - Uses both DBAgent and Login servers
   - Handles character loading, movement, combat

5. **Cheat Engine DLL Injection** (final step)
   - Load sdev-db.dll into ps_dbAgent.exe via shaiya/bin/ps_dbAgent.CT
   - Load sdev-login.dll into ps_login.exe via shaiya/bin/ps_login.CT
   - Load sdev.dll into ps_game.exe via shaiya/bin/ps_game.CT

## Database Schema

**Three databases created on container startup:**

- **PS_GameDefs** — Static game configuration
  - ExpDefs (267 experience table rows)
  - StatusDefs (480 status effect definitions)
  - MonsterKillReward, ItemDropRate, etc. (custom tables added per feature)

- **PS_GameData** — Runtime game state
  - Chars (character data)
  - PointLog (cash/item logs)
  - UserStoredPointItems (inventory)

- **PS_UserData** — User accounts
  - Users_Master (login credentials, grade, points)
  - Procedures: usp_Update_UserPoint, usp_Check_Char_Name

## GM Account

Created automatically on first SQL Server startup:
- **UserID:** luissimon
- **Password:** 12345678 (MD5 hashed in database)
- **Grade:** 2 (Grade 3 = Super GM)
- **Status:** 2 (Active)

## Build Pipeline

1. **Visual Studio 2022** (v145 toolset)
   - Compile sdev.vcxproj → Release/sdev.dll
   - Compile sdev-db.vcxproj → Release/sdev-db.dll
   - Compile sdev-login.vcxproj → Release/sdev-login.dll
   - Copy to respective bin/ directories

2. **Docker Build**
   - msbuild sdev.sln /p:PlatformToolset=v145
   - docker compose build
   - docker compose up -d

## Important Files

### Instructions (.github/instructions/)
- **binary-hooking.instructions.md** — Detour patterns, x86 assembly, register safety
- **packed-structs.instructions.md** — Reverse-engineered layouts, size assertions, PAD macro
- **build-and-solution.instructions.md** — VS2022 setup, toolset fixes, build order
- **protocol-sync.instructions.md** — Cross-module packet/database coordination

### Scripts (project root)
- **start-servers.ps1** — Start all 3 servers in order
- **stop-servers.ps1** — Graceful shutdown
- **start-servers.bat / stop-servers.bat** — Batch wrappers

### Docker (docker/)
- **Dockerfile** — SQL Server 2019 image with init scripts
- **docker-compose.yml** — Container orchestration
- **entrypoint.sh** — First-boot flag logic (LF, no BOM)
- **init.sh** — Polls SQL Server, runs 8 SQL scripts (LF, no BOM)
- **sql/01-08_*.sql** — Database initialization (UTF-8, no BOM)

## Known Constraints

1. **x86 only** — All binaries are Win32/x86, no x64 support
2. **Patch DLL injection** — Features are added via hooking, not core changes
3. **Size assertions critical** — `static_assert(sizeof(...))` catches packing bugs
4. **SQL encoding** — All SQL scripts must be UTF-8 (no BOM), shell scripts LF (no CRLF)
5. **MSSQL 2019** — Version-specific SQL syntax used (can't downgrade to Express easily)
6. **Toolset mismatch** — Project targets v142 but user may have v145; pass `/p:PlatformToolset=v145` to msbuild

## Data Persistence

- **SQL data**: Docker volume `shaiya_sqldata` persists across container restarts
- **DLL state**: Ephemeral (lost when process restarts)
- **Config**: .ini files in sdev/bin/data/ and sdev-db/bin/data/

## Testing Workflow

1. Start Docker: `docker compose up -d`
2. Start servers: `./start-servers.ps1` (or batch wrapper)
3. Inject DLLs: Load .CT scripts in Cheat Engine (one per process)
4. Connect client: Run game client, login as luissimon/12345678
5. Verify: Check character loads, can move, database queries work

## Future Work

- [ ] Inject DLLs and test end-to-end
- [ ] Populate full game database (item defs, maps, spawns) from community dump
- [ ] Implement missing features (quests, trading, guilds, etc.)
- [ ] Test multi-player character interactions
- [ ] Performance optimization for online players
