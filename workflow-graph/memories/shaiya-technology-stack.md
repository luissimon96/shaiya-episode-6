# Shaiya Episode 6 - Technology Stack & Dependencies

## Programming Languages & Frameworks

**C++ Version:** C++20 Standard  
**Compiler:** Visual Studio 2019 (v142) or VS2022 (v145)  
**Platform:** Windows x86 (32-bit only)  
**Framework:** Windows SDK, DirectX (legacy)

## Core Technologies

| Component | Purpose | Library/SDK |
|-----------|---------|-------------|
| Game Server | Main game logic | windows.h, custom hooks |
| Database | Persistence layer | MSSQL 2019, sql.h/sqlext.h |
| Cryptography | Secure auth | mini-gmp (RSA), AES, MD5 |
| Networking | Packet protocol | Winsock (implied), custom protocol |
| Memory Patching | Detour hooks | util.h (custom 5-byte JMP) |
| Containers | Data structures | Custom SSyncMap, SSyncList, SSyncQueue |

## Key Files & Technologies

### C++ Projects (7 total)
1. **sdev.vcxproj** (21 .cpp) — Game server, 18 feature hooks
2. **sdev-db.vcxproj** (5 .cpp) — Database agent, 3 DB hooks
3. **sdev-login.vcxproj** (2 .cpp) — Login server, 2 auth hooks
4. **sdev-client.vcxproj** (5 .cpp) — Client patches, 4 feature hooks
5. **shaiya.vcxproj** — Packet definitions (86 types)
6. **util.vcxproj** — Memory detour utilities
7. **extensions.vcxproj** — Misc helpers

### Third-Party Libraries
- **mini-gmp** — GNU Multiple Precision (RSA, cryptography)
- **Windows SDK** — Native Win32 API
- **MSSQL 2019** — Game data persistence

## Reverse-Engineering Metrics

- **Naked Functions:** 79 (`__declspec(naked)`)
- **Detour Hooks:** 80+ targeting original binary offsets
- **ASM Blocks:** 169 inline `__asm` statements
- **Hard-Coded Offsets:** 80+ (e.g., 0x406A8C, 0x40AA20)
- **Struct Size Assertions:** 20+ (static_assert for layout validation)
- **Packet Definitions:** 86 binary protocol messages

## Architecture Highlights

1. **Multi-Process Patch System:**
   - Game Server (ps_game.exe + sdev.dll)
   - Login Server (ps_login.exe + sdev-login.dll)
   - Database Agent (ps_dbAgent.exe + sdev-db.dll)
   - Game Client (game-pt-ps0182.exe + sdev-client.dll)

2. **Thread-Safe Operations:**
   - CRITICAL_SECTION for synchronization
   - Lock-free containers (SSyncMap, SSyncList)
   - Packet queuing system (SSyncQueue)

3. **Binary Protocol:**
   - 86 packet types (opcodes 0x0100-0xF900)
   - Strict `#pragma pack(1)` for byte alignment
   - Size assertions validate memory layout

4. **Database Integration:**
   - 3 SQL databases (GameDefs, GameData, UserData)
   - 8 SQL setup scripts (idempotent)
   - Stored procedures (usp_*)

## Key Constraints

1. **x86 Only** — No x64 support, 32-bit addresses hardcoded
2. **Offset-Based Hooking** — Memory addresses must match target binary version
3. **Packing Critical** — `#pragma pack(1)` enforced on all network structs
4. **No CRT Boundaries** — Careful DLL-to-binary data passing
5. **Version Lock** — Patches only work on specific game binary versions

## Build & Deployment

**Compilation:**
```bash
msbuild sdev.sln /p:PlatformToolset=v145 /p:Configuration=Release /p:Platform=Win32
```

**Output:** Release/ directory with 4 DLL files

**Deployment:** 
1. Docker SQL Server (docker compose up)
2. Start 3 servers (start-servers.ps1)
3. Inject DLLs via Cheat Engine .CT scripts
4. Connect game client for testing

## Class Hierarchy

**Game Objects:**
- CUser (0x62F0 bytes) — Player character
- CWorld — World management
- CMap — Map data
- CZone — Area/zone
- CMob — Monster
- CNpc — NPC
- CSkill — Skill system
- CItem — Inventory item
- CParty — Party system
- CGuild — Guild system

**Network:**
- SConnection — Network socket
- SPacketBufferSend — Outgoing queue
- SSyncQueueBuffer — Thread-safe packet queue

**Database:**
- SDatabase — Query interface
- SDatabasePool — Connection pooling
- SDBDispatchClient — DB request router
