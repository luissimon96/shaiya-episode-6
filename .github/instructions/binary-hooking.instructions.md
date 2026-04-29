# Binary Hooking & Detour Patching

Guidance for implementing x86 Win32 detours, byte patches, naked hooks, and binary-safe modifications in the Shaiya patch DLLs.

## Core Principles

1. **Preserve x86 ABI:** All hooks must maintain calling conventions (\_\_cdecl, \_\_stdcall, \_\_thiscall)
2. **Register safety:** Don't clobber registers; preserve state across detours
3. **Naked functions:** Use only for thin wrappers around __asm blocks; minimal logic
4. **Trampoline size:** Minimum 5 bytes for relative CALL; account for address width
5. **Atomic patches:** Patch inline bytes only when sure of instruction boundaries
6. **No floating point across detours:** Avoid FPU state loss (use integer math when possible)

## Detour Patterns

### Pattern 1: Thin Wrapper (Most Common)

```cpp
// Original address: 0x401000
void* original_0x401000 = (void*)0x401000;

// Detour function (thiscall preserves ecx)
void __fastcall detour_0x401000(void* ecx, int param1) {
    // Your custom logic
    if (/* condition */) {
        return;  // Skip original
    }
    
    // Call original via trampoline
    typedef void(__thiscall* LPFN)(void*, int);
    ((LPFN)original_0x401000)(ecx, param1);
}

// Hook registration in DllMain or feature function
void hook_feature() {
    util::detours::attach(
        (void**)&original_0x401000,
        detour_0x401000
    );
}
```

### Pattern 2: Naked Hook (Inline Assembly)

Use for microscopically tight code or register manipulation:

```cpp
__declspec(naked) void naked_0x401000() {
    __asm {
        // Preserve registers
        push ebp
        mov ebp, esp
        
        // Your patch
        mov eax, dword ptr [esi + 4]  // Read from offset
        test eax, eax
        jz skip_patch
        
        // Original code (copied)
        mov edx, [edi]
        call dword ptr [edx + 8]
        
    skip_patch:
        pop ebp
        retn
    }
}
```

### Pattern 3: Inline Byte Patch

For small modifications (e.g., NOPs, opcode swaps):

```cpp
// Original: FF 15 XX XX XX XX (call [indirect])
// Patch to: 90 90 90 90 90 90 (6x NOP)
void patch_feature() {
    const uint8_t patch[] = { 0x90, 0x90, 0x90, 0x90, 0x90, 0x90 };
    util::memory::write(
        (void*)0x401000,
        patch,
        sizeof(patch)
    );
}
```

## Reverse-Engineered Class Offsets

**Always preserve exact offsets and size assertions:**

```cpp
struct CUser : CObjectConnection, UserInfo {
    // 0x000 - 0x0CF inherited from CObjectConnection
    // 0x0D0 - 0x1FF user-specific data
    int UserID;                    // 0x0D0
    char UserName[256];            // 0x0D4
    int Level;                     // 0x1D4
    int64_t Experience;            // 0x1D8
    // ...more fields...
};

static_assert(sizeof(CUser) == 0x500);  // CRITICAL: size must match binary
```

**Never reorder fields or add padding unless:**
- You have tested the binary change with injection
- You've updated ALL offsets in patch code
- You've verified no other code assumes the old layout

## Cross-Module Packet Contracts

When modifying packets (in `shaiya/include/network/**`):

1. **Update version:** Change opcode or add version field
2. **Maintain packing:** Keep `#pragma pack(push, 1)` for exact byte boundaries
3. **Sync all producers:**
   - `sdev/src/` (game server sends)
   - `sdev-client/src/` (client sends)
   - `sdev-db/src/` (dbAgent sends)
   - `sdev-login/src/` (login sends)
4. **Validate size:** Static assert on struct size to catch packing issues

Example:
```cpp
#pragma pack(push, 1)
struct GameItemDropOutgoing {
    uint16_t opcode;     // 0x00
    uint32_t itemID;     // 0x02
    uint8_t dropCount;   // 0x06
    float x, y, z;       // 0x07 - 0x12
};
#pragma pack(pop)

static_assert(sizeof(GameItemDropOutgoing) == 0x13);  // Exact 19 bytes
```

## Inline Assembly Safety

### Stack Alignment

```cpp
// Maintain 16-byte stack alignment before calls on x64 (less strict on x86, still good practice)
__asm {
    mov eax, esp
    and eax, 0xF        // Check if aligned
    // ...adjust if needed
}
```

### Calling Convention Preservation

```cpp
// __thiscall (ecx = this)
__asm {
    mov ecx, [esp + 4]  // Load this from stack
    // ...use ecx...
}

// __stdcall (caller cleans stack)
__asm {
    mov eax, [esp + 4]  // First parameter
    // ...use eax...
    retn 4              // Caller expects us NOT to clean stack
}

// __cdecl (caller cleans stack)
__asm {
    mov eax, [esp + 4]  // First parameter
    // ...use eax...
    retn                // Don't clean - caller will
}
```

## Testing & Validation

1. **Compile without errors:** `msbuild /p:PlatformToolset=v145`
2. **Size assertions pass:** Check all `static_assert(sizeof(...) == 0x...)`
3. **Inject into binary:** Load DLL via Cheat Engine `.CT` script
4. **Verify behavior:** Log output or breakpoint hits
5. **No crashes:** Run full game session if applicable

## Anti-Patterns to Avoid

❌ **Don't:** Assume x64 behavior (this is x86/Win32 only)  
❌ **Don't:** Modify class layouts without updating all references  
❌ **Don't:** Inline assembly without preserving registers (eax, edx, ecx typically scratch)  
❌ **Don't:** Hard-code addresses without verifying version match  
❌ **Don't:** Forget `#pragma pack(push, 1)` on network packets  
❌ **Don't:** Leave `TODO` or `HACK` comments without issues tracking them  

✅ **Do:** Use existing helpers from `util/` (detours, memory)  
✅ **Do:** Document offset assumptions with reverse-engineering notes  
✅ **Do:** Test on clean binary + original game binaries  
✅ **Do:** Keep size assertions up-to-date  
✅ **Do:** Comment every __asm block with what it does  

---

**Version:** 1.0  
**Applies to:** sdev/, sdev-db/, sdev-client/, sdev-login/  
**Last Updated:** 2026-04-29
