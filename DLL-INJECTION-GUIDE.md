# 🚀 Shaiya Episode 6 - DLL Injection Guide

## Opção 1: PowerShell Injector (Recomendado - Fácil)

### ✨ O que é?

Script PowerShell que injeta as 3 DLLs de patch nos processos de servidor **sem precisar de Cheat Engine**.

Usa **Win32 API nativo** para:
1. Abrir o processo alvo
2. Alocar memória no processo remoto
3. Escrever caminho da DLL
4. Executar `LoadLibraryA()` para carregar a DLL
5. DLL é inicializada automaticamente

### 🎯 Requisitos

- ✅ PowerShell (já vem com Windows)
- ✅ Privilégios de **Administrador**
- ✅ SQL Server rodando em Docker
- ✅ DLLs compiladas (verificadas automaticamente)

### 🚀 Como Usar

#### Passo 1: Abra PowerShell como Administrador

```powershell
# Windows 10/11:
# 1. Pressione Ctrl+X
# 2. Selecione "Windows PowerShell (Admin)"
# OU
# 1. Clique com botão direito em "Start"
# 2. Selecione "Windows PowerShell (Admin)"
```

#### Passo 2: Navegue até o diretório do projeto

```powershell
cd C:\Users\luiss\projects\shaiya-episode-6
```

#### Passo 3: Execute o injector

```powershell
powershell -ExecutionPolicy Bypass -File Inject-DLLs.ps1
```

#### Passo 4: Aguarde a conclusão

O script vai:
1. ✅ Verificar permissões admin
2. ✅ Carregar Win32 API
3. ✅ Iniciar ps_dbAgent.exe (se não estiver rodando)
4. ✅ Injetar sdev-db.dll
5. ✅ Iniciar ps_login.exe (se não estiver rodando)
6. ✅ Injetar sdev-login.dll
7. ✅ Iniciar ps_game.exe (se não estiver rodando)
8. ✅ Injetar sdev.dll
9. 📊 Exibir resumo de sucesso/falha

### ✅ Sucesso!

Se tudo correr bem:

```
[✓] SUCESSO: sdev-db.dll injetada em ps_dbAgent.exe
[✓] SUCESSO: sdev-login.dll injetada em ps_login.exe
[✓] SUCESSO: sdev.dll injetada em ps_game.exe

🎉 TODAS AS DLLs FORAM INJETADAS COM SUCESSO!
```

### 🔴 Erros Comuns

| Erro | Solução |
|------|---------|
| `"Este script requer privilégios de administrador"` | Execute PowerShell como Admin (Ctrl+X → Windows PowerShell Admin) |
| `"DLL não encontrada"` | Verifique se as DLLs foram compiladas em `sdev/bin/`, `sdev-db/bin/`, `sdev-login/bin/` |
| `"Processo não encontrado"` | SQL Server Docker não está rodando. Execute `docker compose up -d` em `/docker` |
| `"Access Denied"` | Feche qualquer instance anterior dos processos (`Get-Process ps_game \| Stop-Process`) |

---

## Opção 2: C++ Injector (Profissional - Mais Rápido)

### 📝 Código fonte

Se preferir compilar um injector em C++ para performance máxima:

```cpp
// injector.cpp - Minimal DLL Injector (200 linhas)
#include <windows.h>
#include <tlhelp32.h>
#include <iostream>
#include <string>

DWORD FindProcessByName(const char* processName) {
    HANDLE snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    PROCESSENTRY32 entry = {};
    entry.dwSize = sizeof(entry);

    while (Process32Next(snapshot, &entry)) {
        if (strcmp(entry.szExeFile, processName) == 0) {
            CloseHandle(snapshot);
            return entry.th32ProcessID;
        }
    }
    CloseHandle(snapshot);
    return 0;
}

bool InjectDLL(DWORD pid, const char* dllPath) {
    HANDLE hProcess = OpenProcess(PROCESS_ALL_ACCESS, FALSE, pid);
    if (!hProcess) {
        std::cerr << "Failed to open process" << std::endl;
        return false;
    }

    SIZE_T dllPathLen = strlen(dllPath) + 1;
    LPVOID pDLLPath = VirtualAllocEx(hProcess, NULL, dllPathLen, MEM_COMMIT, PAGE_READWRITE);
    
    if (!WriteProcessMemory(hProcess, pDLLPath, (LPVOID)dllPath, dllPathLen, NULL)) {
        std::cerr << "Failed to write process memory" << std::endl;
        return false;
    }

    LPVOID pLoadLibrary = GetProcAddress(GetModuleHandle("kernel32.dll"), "LoadLibraryA");
    HANDLE hThread = CreateRemoteThread(hProcess, NULL, 0, (LPTHREAD_START_ROUTINE)pLoadLibrary, pDLLPath, 0, NULL);
    
    WaitForSingleObject(hThread, INFINITE);
    VirtualFreeEx(hProcess, pDLLPath, 0, MEM_RELEASE);
    CloseHandle(hThread);
    CloseHandle(hProcess);
    
    return true;
}

int main(int argc, char* argv[]) {
    if (argc < 2) {
        std::cerr << "Usage: injector.exe <process_name> <dll_path>" << std::endl;
        return 1;
    }

    DWORD pid = FindProcessByName(argv[1]);
    if (!pid) {
        std::cerr << "Process not found: " << argv[1] << std::endl;
        return 1;
    }

    if (InjectDLL(pid, argv[2])) {
        std::cout << "DLL injected successfully!" << std::endl;
        return 0;
    } else {
        std::cerr << "Injection failed!" << std::endl;
        return 1;
    }
}
```

### Compilar

```batch
cl /O2 injector.cpp /link kernel32.lib
```

### Usar

```batch
injector.exe ps_dbAgent.exe C:\path\to\sdev-db.dll
injector.exe ps_login.exe C:\path\to\sdev-login.dll
injector.exe ps_game.exe C:\path\to\sdev.dll
```

---

## Opção 3: AppInit_DLLs Registry (Automático)

### Como funciona

Windows carrega a DLL automaticamente quando o processo inicia.

### Setup

```powershell
# Executar como ADMIN

# Definir AppInit_DLLs (coloca TODAS as DLLs aqui separadas por espaço)
$regPath = "HKLM:\Software\Microsoft\Windows NT\CurrentVersion\Windows"
$dllPaths = "C:\Users\luiss\projects\shaiya-episode-6\sdev-db\bin\sdev-db.dll C:\Users\luiss\projects\shaiya-episode-6\sdev-login\bin\sdev-login.dll C:\Users\luiss\projects\shaiya-episode-6\sdev\bin\sdev.dll"

Set-ItemProperty -Path $regPath -Name "AppInit_DLLs" -Value $dllPaths

# Habilitar loading (importante!)
Set-ItemProperty -Path $regPath -Name "LoadAppInit_DLLs" -Value 1
```

### Resultado

- ✅ DLLs injetadas automaticamente ao iniciar processos
- ❌ Mas afeta TODOS os processos (potencialmente problemático)

### Reverter

```powershell
# ADMIN
$regPath = "HKLM:\Software\Microsoft\Windows NT\CurrentVersion\Windows"
Set-ItemProperty -Path $regPath -Name "AppInit_DLLs" -Value ""
Set-ItemProperty -Path $regPath -Name "LoadAppInit_DLLs" -Value 0
```

---

## Após a Injeção

### ✅ Verificar Sucesso

```powershell
# Verificar se os 3 processos estão rodando
Get-Process ps_game, ps_dbAgent, ps_login

# Esperado:
# NPM(K)    PM(M)      WS(M)     CPU(s)      Id  SI ProcessName
# ------    -----      -----     ------      --  -- -----------
#      15     5.2       12.5       0.15    1234   0 ps_dbAgent
#      20     6.8       18.3       0.22    5678   0 ps_login
#      45    15.3       45.2       0.50    9999   0 ps_game
```

### 🎮 Testar com Cliente

```
1. Conecte com: game-pt-ps0182.exe
2. Login: luissimon / 12345678
3. Verificar:
   ✓ Personagem carrega
   ✓ Movimento funciona
   ✓ Sem crashes
   ✓ SQL Server conectado
```

### 📊 Monitorar Processo

```powershell
# Ver detalhes do processo injetado
Get-Process ps_game | Format-Table ProcessName, Id, WorkingSet, Threads

# Ver módulos carregados (incluindo DLLs injetadas)
Get-Process ps_game | Get-Module
```

---

## Comparação de Métodos

| Aspecto | PowerShell | C++ | AppInit_DLLs |
|---------|-----------|-----|--------------|
| **Facilidade** | ⭐⭐⭐ | ⭐⭐ | ⭐⭐⭐⭐ |
| **Velocidade** | ⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐⭐⭐⭐ |
| **Compilação** | ❌ Não | ✅ Uma vez | ❌ Não |
| **Automatização** | ✅ Script | ✅ EXE | ✅ Sempre |
| **Controle** | ✅ Manual | ✅ Manual | ❌ Automático |
| **Segurança** | ✅ Seguro | ✅ Seguro | ⚠️ Global |

---

## Troubleshooting

### DLL Injection falha imediatamente

**Possíveis causas:**
1. DLL tem erro de inicialização
2. Falta de dependências (imports)
3. Incompatibilidade de arquitetura (32/64 bit)

**Solução:**
```powershell
# Verificar dependências da DLL
dumpbin /imports C:\path\to\sdev.dll

# Verificar arquitetura
file C:\path\to\sdev.dll  # PowerShell 7+
# ou
(Get-Item C:\path\to\sdev.dll).VersionInfo
```

### Processo sai imediatamente após injeção

**Solução:**
1. Verificar logs da DLL (se houver)
2. Debugar com debugger (x64dbg)
3. Verificar se SQL Server está conectado

### "Access Denied"

**Solução:**
```powershell
# Fechar processos existentes
Get-Process ps_game, ps_login, ps_dbAgent | Stop-Process -Force

# Aguardar limpeza
Start-Sleep -Seconds 2

# Tentar injetar novamente
powershell -ExecutionPolicy Bypass -File Inject-DLLs.ps1
```

---

## Script de Automação Completo

Se quiser automatizar TUDO (Docker + Servers + Injection):

```powershell
# auto-setup.ps1

# 1. Iniciar Docker
Write-Host "Iniciando Docker SQL Server..."
cd docker
docker compose up -d
cd ..

# 2. Aguardar SQL pronto
Start-Sleep -Seconds 30

# 3. Injetar DLLs
Write-Host "Injetando DLLs..."
powershell -ExecutionPolicy Bypass -File Inject-DLLs.ps1

# 4. Verificar
Write-Host "Verificando status..."
Get-Process ps_game, ps_dbAgent, ps_login | Format-Table
```

---

## Perguntas Frequentes

**P: Preciso de Cheat Engine agora?**  
R: Não! Este injector substitui Cheat Engine completamente.

**P: As DLLs precisam estar em um local específico?**  
R: Sim. O script presume que estão em `sdev/bin/`, `sdev-db/bin/`, `sdev-login/bin/`

**P: Posso injetar em containers?**  
R: Não. Win32 e Cheat Engine são Windows-only.

**P: O injector funciona com Windows 11?**  
R: Sim! Funciona com Windows 10, 11, Server 2019+.

---

## Próximas Etapas

1. ✅ Executar `Inject-DLLs.ps1` com admin
2. ✅ Verificar que todos os 3 processos estão rodando
3. ✅ Conectar com game client
4. ✅ Testar login (luissimon/12345678)
5. ✅ Marcar task como completa no MCP Graph

---

**Sucesso! 🎉**
