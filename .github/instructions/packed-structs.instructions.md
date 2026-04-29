# Packed Structs & Reverse-Engineered Layouts

Preserve binary layouts, packed structs, offsets, and size assertions across shared and module-local types.

## Core Rules

1. **Never reorder fields** in any struct without coordinated updates across ALL consumers
2. **Always use `#pragma pack(push, 1)` / `#pragma pack(pop)`** for exact byte alignment
3. **Always include `static_assert(sizeof(...) == 0x...)`** to catch packing mismatches
4. **Document reverse-engineered offsets** with source binary address
5. **Use `PAD(bytes)`** for unknown/reserved fields to preserve layout
6. **Update ALL consumers** when changing a shared type (packets, shared structs)

## Shared Types (shaiya/include/)

These are used across multiple patch DLLs and MUST maintain exact binary layout.

### Network Packets

Located in `shaiya/include/network/**/*.h`

**Example: GameItemDropOutgoing**
```cpp
#pragma pack(push, 1)
struct GameItemDropOutgoing {
    uint16_t opcode;     // 0x00 (0xA101 or similar)
    uint32_t itemID;     // 0x02 (unique item ID)
    uint8_t dropCount;   // 0x06 (stack count)
    float x, y, z;       // 0x07, 0x0B, 0x0F (world coordinates)
};
#pragma pack(pop)

static_assert(sizeof(GameItemDropOutgoing) == 0x13);  // 19 bytes exactly
```

**When modifying packets:**
1. Measure exact byte size in original binary (hexdump or debugger)
2. Update struct definition
3. Update opcode if changing packet format
4. Update `static_assert`
5. Update ALL senders:
   - `sdev/src/packet_*.cpp` (game sends)
   - `sdev-client/src/` (client sends if applicable)
   - `sdev-db/src/` (dbAgent sends)
   - `sdev-login/src/` (login sends if applicable)

### Enum Types

Used for game constants (opcodes, item types, etc.)

```cpp
enum GameOpcode : uint16_t {
    OP_ITEM_DROP = 0xA101,
    OP_ITEM_PICKUP = 0xA102,
    OP_CHAR_MOVE = 0xA201,
    // ...keep in sync with binary expectations
};

static_assert(sizeof(GameOpcode) == 2);
```

## Module-Local Types

Defined in individual patch DLLs but derived from reverse-engineered binary layouts.

### Example: CUser in sdev/

Located in `sdev/include/shaiya/CUser.h`

```cpp
struct CUser : CObjectConnection, UserInfo {
    // Base class offsets: CObjectConnection = 0x000-0x0CF
    
    // User-specific fields start at 0x0D0
    int UserID;                    // 0x0D0 (verified in ps_game.exe 0x10A5000)
    char UserName[256];            // 0x0D4
    int Level;                     // 0x1D4
    int64_t Experience;            // 0x1D8
    int Gold;                      // 0x1E0
    int Health;                    // 0x1E4
    int Mana;                      // 0x1E8
    PAD(4);                        // 0x1EC - unknown/reserved
    int Stamina;                   // 0x1F0
    // ...more fields...
};

static_assert(sizeof(CUser) == 0x500);  // Verify exact size matches binary
```

**When modifying CUser:**
1. Verify new field offset in binary (breakpoint or disassembler)
2. Insert at correct offset (use PAD for gaps)
3. Update ALL code that references offsets:
   - `sdev/src/character.cpp` (character operations)
   - `sdev/src/packet_*.cpp` (packet handlers)
   - `sdev/include/shaiya/CUser.h` (definition)
4. Rebuild and test injection
5. Update size assert if structure grows

## PAD Macro

Use for unknown/reserved bytes to preserve layout without assuming field names:

```cpp
// Option 1: Named PAD
#define PAD(x) uint8_t __pad_##__LINE__[x]

// Option 2: Anonymous (less ideal, harder to debug)
struct MyStruct {
    int field1;    // 0x00
    PAD(4);        // 0x04 - unknown/reserved
    int field2;    // 0x08
};

static_assert(sizeof(MyStruct) == 0x0C);
```

## Size Assertion Strategy

**Never skip `static_assert(sizeof(...) == 0x...)`**

This catches:
- Packing pragma loss (forgot `#pragma pack`)
- Field reordering bugs
- Padding mismatches
- 32-bit vs 64-bit assumptions

Example workflow:
```cpp
// 1. Measure in binary
// ps_game.exe: CUser is 0x500 bytes (0x109CED0 + 0x500 = end of structure)

// 2. Define with assertion
struct CUser {
    // ... fields ...
};
static_assert(sizeof(CUser) == 0x500);

// 3. Build fails if packing is wrong
// error: static assertion failed: ...

// 4. Debug: check pragma, field order, padding
// Fix and rebuild until assert passes
```

## Cross-Boundary Updates

When a struct is used across modules:

**Shared packet (sdev/ sends, sdev-client/ receives):**

1. Update `shaiya/include/network/game_packet.h`
   ```cpp
   struct GameXyzPacket {
       uint16_t opcode;
       // ... new fields ...
   };
   static_assert(sizeof(GameXyzPacket) == 0x??);
   ```

2. Update senders: `sdev/src/packet_xyz.cpp`
3. Update receivers: `sdev-client/src/packet_handler.cpp`
4. Rebuild all: `msbuild /p:PlatformToolset=v145`
5. Test injection of both sdev.dll and sdev-client.dll

**Reverse-engineered class in one DLL:**

1. Modify `sdev/include/shaiya/CUser.h`
2. Update all `sdev/src/**/*.cpp` that read/write the new field
3. Rebuild: `msbuild sdev/sdev.vcxproj /p:PlatformToolset=v145`
4. Test injection of sdev.dll only

## Validation Checklist

Before committing struct changes:

- [ ] `#pragma pack(push, 1)` / `#pragma pack(pop)` present
- [ ] `static_assert(sizeof(...) == 0x...)`  matches measured binary
- [ ] All fields documented with offset comment (`// 0x00`)
- [ ] `PAD(...)` used for unknown bytes (not skipped)
- [ ] ALL consumers (sdev, sdev-db, sdev-client, sdev-login) updated
- [ ] Compiled without warnings: `msbuild /p:PlatformToolset=v145`
- [ ] Injected and tested: loads without crashes
- [ ] Size assertions pass (build would fail otherwise)

## Common Pitfalls

❌ **Don't:** Forget `#pragma pack(push, 1)` → compiler adds padding, struct bloats  
❌ **Don't:** Reorder fields → all offset-based code breaks  
❌ **Don't:** Skip `static_assert` → packing bugs silently creep in  
❌ **Don't:** Add fields without checking binary offset → memory corruption  
❌ **Don't:** Assume same layout across game versions → verify per-binary  
❌ **Don't:** Forget to update one consumer → packet/structure mismatch  

✅ **Do:** Measure offsets in disassembler (IDA, x64dbg, Ghidra)  
✅ **Do:** Comment every offset with source (e.g., `// IDA: ps_game.exe 0x10A5000`)  
✅ **Do:** Keep `PAD` regions documented (e.g., `// 0x04-0x07: unknown, possibly padding`)  
✅ **Do:** Use `sizeof()` in assertions, not hard-coded numbers  
✅ **Do:** Test with original game binaries after changes  

---

**Version:** 1.0  
**Applies to:** All struct definitions in shaiya/include/ and module include/ dirs  
**Last Updated:** 2026-04-29
