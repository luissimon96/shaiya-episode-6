# MCP Graph Quick Reference

## 📊 Current State

**Epic Status:** Shaiya Episode 6 Local Server Setup
- **Progress:** 4/6 tasks done (67%)
- **Blocked:** None
- **Critical Path:** 2 tasks remaining (Inject DLLs → Test Client)

---

## ⚡ One-Liners

| Goal | Command |
|------|---------|
| See next task to work on | `mcp-graph-next` |
| Load task context + hints | `mcp-graph-start-task` |
| Mark task done | `mcp-graph-finish-task --nodeId <id>` |
| View progress | `mcp-graph-analyze --mode progress` |
| List all tasks | `mcp-graph-list` |
| Search for task | `mcp-graph-search "keyword"` |
| Read architecture notes | `mcp-graph-read-memory shaiya-ep6-architecture` |

---

## 🔗 Task Dependencies

```
1. Compile Patch DLLs ✅
   └─> 2. Set up Docker SQL Server ✅
       └─> 3. Create Server Startup Scripts ✅
           └─> 4. Inject Patch DLLs via Cheat Engine ⏳
               └─> 5. Test Local Server with Game Client ⏳
               
6. Document Setup Procedure ✅ (independent)
```

---

## 📁 Instruction Files

Located: `.github/instructions/`

1. **binary-hooking.instructions.md** — x86 detours & assembly
2. **packed-structs.instructions.md** — Reverse-engineered layouts
3. **build-and-solution.instructions.md** — VS2022 build setup
4. **protocol-sync.instructions.md** — Cross-module coordination
5. **docker-sql-setup.instructions.md** — SQL/Docker conventions

---

## 🗂️ Key Files

| File | Purpose |
|------|---------|
| `start-servers.ps1` | Start ps_dbAgent → ps_login → ps_game |
| `docker/docker-compose.yml` | SQL Server container |
| `shaiya/bin/ps_*.CT` | Cheat Engine injection scripts |
| `sdev/bin/sdev.dll` | Game server patch |
| `sdev-db/bin/sdev-db.dll` | DBAgent patch |
| `sdev-login/bin/sdev-login.dll` | Login server patch |

---

## 🚀 Quick Start (from stop)

```powershell
# 1. Start Docker SQL Server
docker compose up -d

# 2. Start game servers
./start-servers.ps1

# 3. Inject DLLs (open Cheat Engine, load .CT files from shaiya/bin/)
# - Load ps_dbAgent.CT into ps_dbAgent.exe
# - Load ps_login.CT into ps_login.exe
# - Load ps_game.CT into ps_game.exe

# 4. Test (connect with game client, login as luissimon/12345678)
```

---

## 💾 Database

| Database | Tables | Procedures |
|----------|--------|-----------|
| PS_GameDefs | ExpDefs, StatusDefs | — |
| PS_GameData | Chars, PointLog | — |
| PS_UserData | Users_Master | usp_Update_UserPoint |

**GM Account:** luissimon / 12345678

---

## ⚙️ Build

```powershell
# Build all DLLs
msbuild sdev.sln /p:PlatformToolset=v145 /p:Configuration=Release /p:Platform=Win32

# Copy to bin/
cp Release/sdev*.dll sdev*/bin/
```

---

## 🔍 Troubleshooting

| Issue | Check |
|-------|-------|
| DLL won't inject | Is server running? Check `ps_dbAgent.exe`, `ps_login.exe`, `ps_game.exe` |
| SQL not connecting | Is Docker container healthy? `docker compose ps` |
| Build error: toolset | Use: `/p:PlatformToolset=v145` |
| Shell script errors | Check LF line endings, no UTF-8 BOM in `docker/entrypoint.sh`, `docker/init.sh` |

---

## 📝 Task Node IDs

Salve para referência:
- Epic: `node_77ee0fb144ac`
- Compile DLLs: `node_24ec3e1064d8`
- Docker SQL: `node_6e414fc0233b`
- Startup Scripts: `node_4d038adbf870`
- Inject DLLs: `node_12945729a26b`
- Test Client: `node_07fe13b7e6f3`
- Documentation: `node_e6e7cf744623`

---

## 📞 Next Steps

**Next Task:** Inject Patch DLLs via Cheat Engine
- Status: BACKLOG (ready to start)
- Depends on: Startup Scripts (✅ done)
- Acceptance criteria:
  - All three .CT injection scripts execute without errors
  - DLLs load and initialize in correct order
  - No crashes on injection
  - Server logs show successful module loading

---

**Use `mcp-graph-next` to start!**
