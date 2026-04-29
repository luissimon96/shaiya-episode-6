# Build & Solution Structure

Visual Studio 2019+ solution layout, Win32 builds, and unusual source placement guidance.

## Repository Structure

```
sdev.sln                          # Main Visual Studio solution
├── sdev/                         # Game server patch DLL
│   ├── sdev.vcxproj
│   ├── bin/
│   │   ├── sdev.dll             # Output (injected into ps_game.exe)
│   │   ├── sdev.CT              # Cheat Engine injection script
│   │   └── data/*.ini           # Game server config (maps, items, etc.)
│   ├── include/shaiya/           # Shared types
│   └── src/
│       ├── packet_*.cpp         # Packet handlers
│       ├── character.cpp        # Character logic
│       ├── ...
│       └── dllmain.cpp
│
├── sdev-db/                      # DBAgent server patch DLL
│   ├── sdev-db.vcxproj
│   ├── bin/
│   │   ├── sdev-db.dll
│   │   └── sdev-db.CT
│   ├── include/shaiya/
│   └── src/
│
├── sdev-login/                   # Login server patch DLL
│   ├── sdev-login.vcxproj
│   ├── bin/
│   │   ├── sdev-login.dll
│   │   └── sdev-login.CT
│   └── src/
│
├── sdev-client/                  # Client patch DLL (optional)
│   ├── sdev-client.vcxproj
│   ├── bin/
│   │   ├── game-pt-ps0182.exe   # Client binary (if available)
│   │   └── game-es-ps0171.exe
│   └── src/
│
├── shaiya/
│   ├── bin/
│   │   ├── ps_game.exe          # Game server binary (MUST exist)
│   │   ├── ps_dbAgent.exe       # DBAgent binary (MUST exist)
│   │   ├── ps_login.exe         # Login binary (MUST exist)
│   │   ├── ps_game.CT           # Cheat Engine script (injects sdev.dll)
│   │   ├── ps_dbAgent.CT        # Cheat Engine script (injects sdev-db.dll)
│   │   └── ps_login.CT          # Cheat Engine script (injects sdev-login.dll)
│   └── include/
│       ├── network/
│       │   ├── game_*.h         # Game->Client packets
│       │   ├── client_*.h       # Client->Game packets
│       │   ├── db_*.h           # DBAgent packets
│       │   └── ...
│       ├── common.h             # Shared enums, types
│       └── ...
│
├── util/
│   ├── detours.h                # Detour/hook helpers
│   ├── memory.h                 # Memory patching (write, read, etc.)
│   └── ...
│
├── extensions/
│   ├── logging.h                # Local utility helpers
│   └── ...
│
└── .github/instructions/         # This directory
    ├── binary-hooking.instructions.md
    ├── packed-structs.instructions.md
    ├── build-and-solution.instructions.md
    └── protocol-sync.instructions.md
```

## Visual Studio Setup

### Prerequisites
- Visual Studio 2019 Community (or 2022)
- Windows 10 SDK (latest)
- C++ Desktop Development workload

### Toolset Mismatch Handling

Project targets **v142 (VS 2019)** but you have **v145 (VS 2022)**:

```bash
# Build with v145 toolset override
msbuild sdev.sln /p:PlatformToolset=v145 /p:Configuration=Release /p:Platform=Win32
```

Or in Visual Studio GUI:
1. File → Properties
2. Configuration Properties → VC++ Directories
3. Platform Toolset: v145 (LLVM clang-cl or Visual Studio 2022)

### Build Configurations

| Configuration | Platform | Output | Use Case |
|---------------|----------|--------|----------|
| Debug | Win32 | `Debug/*.dll` | Development + breakpoints |
| Release | Win32 | `Release/*.dll` | Injection (small, optimized) |
| Debug x64 | x64 | N/A | Not used (binary is x86) |

**Always build for Win32** — the game binaries are x86, not x64.

## Building Individual DLLs

### Build sdev.dll (Game Server)

```bash
# Option 1: Command line
msbuild sdev/sdev.vcxproj /p:PlatformToolset=v145 /p:Configuration=Release /p:Platform=Win32

# Option 2: Visual Studio
# Open sdev.sln → Right-click sdev project → Build
```

Output: `sdev/bin/sdev.dll` and `Release/sdev.dll`

### Build sdev-db.dll (DBAgent)

```bash
msbuild sdev-db/sdev-db.vcxproj /p:PlatformToolset=v145 /p:Configuration=Release /p:Platform=Win32
```

Output: `sdev-db/bin/sdev-db.dll` and `Release/sdev-db.dll`

### Build sdev-login.dll (Login Server)

```bash
msbuild sdev-login/sdev-login.vcxproj /p:PlatformToolset=v145 /p:Configuration=Release /p:Platform=Win32
```

Output: `sdev-login/bin/sdev-login.dll` and `Release/sdev-login.dll`

### Build All (Solution)

```bash
msbuild sdev.sln /p:PlatformToolset=v145 /p:Configuration=Release /p:Platform=Win32
```

Builds all `.vcxproj` files in order defined by `.sln`.

## Post-Build Steps

After successful build:

1. **DLLs are in `Release/`**
   ```
   Release/sdev.dll
   Release/sdev-db.dll
   Release/sdev-login.dll
   ```

2. **Copy to injection directories**
   ```powershell
   cp Release/sdev.dll sdev/bin/
   cp Release/sdev-db.dll sdev-db/bin/
   cp Release/sdev-login.dll sdev-login/bin/
   ```

3. **Verify checksums** (optional, for release builds)
   ```powershell
   Get-FileHash Release/sdev.dll
   ```

## Common Build Issues

### Error: "cannot find windows.h"

**Solution:** Install Windows 10 SDK
- Visual Studio Installer → Modify → Desktop Development with C++
- Check "Windows 10 SDK" checkbox

### Error: "d3dx9.h not found"

**Context:** This is expected for sdev-client.dll (requires legacy DirectX SDK June 2010).

**Solution:** Skip sdev-client.dll (not needed for server operation)
- Only build sdev.dll, sdev-db.dll, sdev-login.dll for local server testing

### Warning: "function 'X' already defined in Y.obj"

**Cause:** Header files with `.cpp` implementations included multiple times

**Solution:** This is intentional in this codebase (e.g., `SConnection.cpp` in `include/` dir)
- Don't move to `src/` unless ALL includes are updated
- Keep as-is to maintain linker compatibility

### Error: "LNK2019 unresolved external symbol"

**Cause:** Missing library or detour not properly resolved

**Solution:**
1. Check all dependencies in `.vcxproj` are listed
2. Verify `util/` and `shaiya/` are included in header paths
3. Rebuild clean:
   ```bash
   msbuild sdev.sln /p:PlatformToolset=v145 /t:Clean
   msbuild sdev.sln /p:PlatformToolset=v145 /p:Configuration=Release /p:Platform=Win32
   ```

## Source File Organization

### Why `.cpp` files are in `include/`

Some `.cpp` files live under `include/shaiya/` instead of `src/`:
- `SConnection.cpp`
- `Network.cpp`
- `RewardItem.cpp`
- etc.

**This is intentional:** These are template/inline implementations that must be visible at link time.

**Don't move these to `src/`** unless you:
1. Update ALL `#include` directives
2. Add explicit instantiations in `.cpp` files
3. Rebuild and test thoroughly

### Adding New Source Files

1. Create file in `src/` (or `include/` if it's a template)
2. Update `.vcxproj` filters:
   ```xml
   <ClCompile Include="src/my_file.cpp" />
   ```
3. Rebuild:
   ```bash
   msbuild sdev/sdev.vcxproj /p:PlatformToolset=v145
   ```

## Deployment Checklist

Before injecting DLLs:

- [ ] Compiled successfully with no errors
- [ ] Output DLLs are in `Release/` or `sdev*/bin/`
- [ ] File sizes are reasonable (not 0 bytes)
- [ ] DLLs copied to correct bin/ directories
- [ ] `.CT` scripts (Cheat Engine) are present in shaiya/bin/
- [ ] Target binaries (`ps_*.exe`) are present
- [ ] SQL Server is running (for sdev-db.dll)
- [ ] Port 1433 is open (for SQL connection)

---

**Version:** 1.0  
**Platform:** Win32 (x86) only  
**Last Updated:** 2026-04-29
