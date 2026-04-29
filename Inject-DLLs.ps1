#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Shaiya Episode 6 - DLL Injector
    Injects patch DLLs into game server binaries without Cheat Engine
    
.DESCRIPTION
    Automatiza a injeção de DLLs nos 3 processos:
    - sdev-db.dll em ps_dbAgent.exe
    - sdev-login.dll em ps_login.exe
    - sdev.dll em ps_game.exe

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File Inject-DLLs.ps1

.NOTES
    Requer permissões de administrador
    Usa Win32 API via P/Invoke
#>

param(
    [switch]$Verbose = $false
)

# ════════════════════════════════════════════════════════════════════════════
# WIN32 API DEFINITIONS
# ════════════════════════════════════════════════════════════════════════════

$PInvokeCode = @"
using System;
using System.Runtime.InteropServices;
using System.Diagnostics;

public class ProcessInjector
{
    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr OpenProcess(
        uint processAccess,
        bool bInheritHandle,
        uint processId);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Auto)]
    public static extern IntPtr GetModuleHandle(string lpModuleName);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Ansi)]
    public static extern IntPtr GetProcAddress(IntPtr hModule, string procName);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern IntPtr CreateRemoteThread(
        IntPtr hProcess,
        IntPtr lpThreadAttributes,
        uint dwStackSize,
        IntPtr lpStartAddress,
        IntPtr lpParameter,
        uint dwCreationFlags,
        out IntPtr lpThreadId);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern uint WaitForSingleObject(IntPtr hHandle, uint dwMilliseconds);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool CloseHandle(IntPtr hObject);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Auto)]
    public static extern IntPtr VirtualAllocEx(
        IntPtr hProcess,
        IntPtr lpAddress,
        uint dwSize,
        uint flAllocationType,
        uint flProtect);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool WriteProcessMemory(
        IntPtr hProcess,
        IntPtr lpBaseAddress,
        byte[] lpBuffer,
        uint nSize,
        out UIntPtr lpNumberOfBytesWritten);

    [DllImport("kernel32.dll", SetLastError = true)]
    public static extern bool VirtualFreeEx(
        IntPtr hProcess,
        IntPtr lpAddress,
        uint dwSize,
        uint dwFreeType);

    // Constants
    public const uint PROCESS_ALL_ACCESS = 0x1F0FFF;
    public const uint MEM_COMMIT = 0x1000;
    public const uint MEM_RELEASE = 0x8000;
    public const uint PAGE_READWRITE = 0x04;
    public const uint INFINITE = 0xFFFFFFFF;

    public static bool InjectDLL(uint processId, string dllPath)
    {
        IntPtr hProcess = IntPtr.Zero;
        IntPtr hThread = IntPtr.Zero;
        IntPtr allocatedMemory = IntPtr.Zero;

        try
        {
            // Validar que a DLL existe
            if (!System.IO.File.Exists(dllPath))
            {
                Console.WriteLine($"[ERROR] DLL não encontrada: {dllPath}");
                return false;
            }

            // Abrir o processo
            hProcess = OpenProcess(PROCESS_ALL_ACCESS, false, processId);
            if (hProcess == IntPtr.Zero)
            {
                Console.WriteLine($"[ERROR] Não foi possível abrir processo {processId}. Erro: {Marshal.GetLastWin32Error()}");
                return false;
            }

            Console.WriteLine($"[OK] Processo aberto (PID: {processId})");

            // Obter endereço de LoadLibraryA
            IntPtr hKernel32 = GetModuleHandle("kernel32.dll");
            IntPtr pLoadLibrary = GetProcAddress(hKernel32, "LoadLibraryA");

            if (pLoadLibrary == IntPtr.Zero)
            {
                Console.WriteLine("[ERROR] Não foi possível obter LoadLibraryA");
                return false;
            }

            Console.WriteLine($"[OK] LoadLibraryA encontrado: 0x{pLoadLibrary:X}");

            // Alocar memória no processo remoto
            byte[] dllPathBytes = System.Text.Encoding.ASCII.GetBytes(dllPath);
            uint dllPathLength = (uint)(dllPathBytes.Length + 1);

            allocatedMemory = VirtualAllocEx(
                hProcess,
                IntPtr.Zero,
                dllPathLength,
                MEM_COMMIT,
                PAGE_READWRITE);

            if (allocatedMemory == IntPtr.Zero)
            {
                Console.WriteLine($"[ERROR] VirtualAllocEx falhou. Erro: {Marshal.GetLastWin32Error()}");
                return false;
            }

            Console.WriteLine($"[OK] Memória alocada: 0x{allocatedMemory:X} ({dllPathLength} bytes)");

            // Escrever caminho da DLL na memória remota
            UIntPtr bytesWritten;
            if (!WriteProcessMemory(hProcess, allocatedMemory, dllPathBytes, dllPathLength, out bytesWritten))
            {
                Console.WriteLine($"[ERROR] WriteProcessMemory falhou. Erro: {Marshal.GetLastWin32Error()}");
                return false;
            }

            Console.WriteLine($"[OK] Caminho da DLL escrito ({bytesWritten} bytes)");

            // Criar thread remota que chama LoadLibraryA
            IntPtr threadId;
            hThread = CreateRemoteThread(
                hProcess,
                IntPtr.Zero,
                0,
                pLoadLibrary,
                allocatedMemory,
                0,
                out threadId);

            if (hThread == IntPtr.Zero)
            {
                Console.WriteLine($"[ERROR] CreateRemoteThread falhou. Erro: {Marshal.GetLastWin32Error()}");
                return false;
            }

            Console.WriteLine($"[OK] Thread remota criada (TID: {threadId})");

            // Aguardar conclusão da thread
            Console.WriteLine("[*] Aguardando injeção de DLL...");
            uint waitResult = WaitForSingleObject(hThread, INFINITE);

            if (waitResult != 0)
            {
                Console.WriteLine($"[WARNING] WaitForSingleObject retornou: {waitResult}");
            }

            Console.WriteLine("[SUCCESS] DLL injetada com sucesso!");
            return true;
        }
        catch (Exception ex)
        {
            Console.WriteLine($"[ERROR] Exceção: {ex.Message}");
            return false;
        }
        finally
        {
            // Liberar recursos
            if (allocatedMemory != IntPtr.Zero)
            {
                VirtualFreeEx(hProcess, allocatedMemory, 0, MEM_RELEASE);
            }

            if (hThread != IntPtr.Zero)
            {
                CloseHandle(hThread);
            }

            if (hProcess != IntPtr.Zero)
            {
                CloseHandle(hProcess);
            }
        }
    }
}
"@

# ════════════════════════════════════════════════════════════════════════════
# MAIN INJECTION LOGIC
# ════════════════════════════════════════════════════════════════════════════

Write-Host @"
╔═══════════════════════════════════════════════════════════════════════════╗
║          🚀 Shaiya Episode 6 - DLL Injector (PowerShell)                 ║
║          Injetando DLLs sem Cheat Engine via Win32 API                   ║
╚═══════════════════════════════════════════════════════════════════════════╝
"@

# Verificar privilégios de administrador
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[ERROR] Este script requer privilégios de administrador!" -ForegroundColor Red
    Write-Host "Execute novamente com: Run as Administrator" -ForegroundColor Yellow
    exit 1
}

Write-Host "[OK] Privilégios de administrador confirmados`n" -ForegroundColor Green

# Carregar P/Invoke code
try {
    Add-Type -TypeDefinition $PInvokeCode -ErrorAction Stop
    Write-Host "[OK] Win32 API definitions carregadas`n" -ForegroundColor Green
} catch {
    Write-Host "[ERROR] Falha ao carregar P/Invoke code: $_" -ForegroundColor Red
    exit 1
}

# Definição dos servidores a injetar
$injectionTargets = @(
    @{
        Order = 1
        BinaryName = "ps_dbAgent.exe"
        BinaryPath = "C:\Users\luiss\projects\shaiya-episode-6\sdev-db\bin\ps_dbAgent.exe"
        DLLName = "sdev-db.dll"
        DLLPath = "C:\Users\luiss\projects\shaiya-episode-6\sdev-db\bin\sdev-db.dll"
        Description = "Database Agent"
    },
    @{
        Order = 2
        BinaryName = "ps_login.exe"
        BinaryPath = "C:\Users\luiss\projects\shaiya-episode-6\sdev-login\bin\ps_login.exe"
        DLLName = "sdev-login.dll"
        DLLPath = "C:\Users\luiss\projects\shaiya-episode-6\sdev-login\bin\sdev-login.dll"
        Description = "Login Server"
    },
    @{
        Order = 3
        BinaryName = "ps_game.exe"
        BinaryPath = "C:\Users\luiss\projects\shaiya-episode-6\sdev\bin\ps_game.exe"
        DLLName = "sdev.dll"
        DLLPath = "C:\Users\luiss\projects\shaiya-episode-6\sdev\bin\sdev.dll"
        Description = "Game Server"
    }
)

# Injetar em cada servidor
$successCount = 0
$failureCount = 0

foreach ($target in $injectionTargets) {
    Write-Host ("=" * 80)
    Write-Host "[STEP $($target.Order)/3] Injetando $($target.DLLName) em $($target.BinaryName)"
    Write-Host "Descrição: $($target.Description)" -ForegroundColor Cyan
    Write-Host ("=" * 80)
    Write-Host ""

    # Verificar se a DLL existe
    if (-not (Test-Path $target.DLLPath)) {
        Write-Host "[ERROR] DLL não encontrada: $($target.DLLPath)" -ForegroundColor Red
        $failureCount++
        Write-Host ""
        continue
    }

    Write-Host "[OK] DLL encontrada: $($target.DLLPath)" -ForegroundColor Green

    # Verificar se o binário existe
    if (-not (Test-Path $target.BinaryPath)) {
        Write-Host "[ERROR] Binário não encontrado: $($target.BinaryPath)" -ForegroundColor Red
        $failureCount++
        Write-Host ""
        continue
    }

    Write-Host "[OK] Binário encontrado: $($target.BinaryPath)" -ForegroundColor Green

    # Procurar pelo processo
    $process = Get-Process -Name $target.BinaryName.Replace(".exe", "") -ErrorAction SilentlyContinue

    if (-not $process) {
        Write-Host "[WARNING] Processo $($target.BinaryName) não está rodando" -ForegroundColor Yellow
        Write-Host "[*] Iniciando processo..."
        
        try {
            $process = Start-Process -FilePath $target.BinaryPath -PassThru -WindowStyle Minimized
            Write-Host "[OK] Processo iniciado (PID: $($process.Id))" -ForegroundColor Green
            Start-Sleep -Seconds 2  # Aguardar inicialização
        } catch {
            Write-Host "[ERROR] Falha ao iniciar processo: $_" -ForegroundColor Red
            $failureCount++
            Write-Host ""
            continue
        }
    } else {
        Write-Host "[OK] Processo já está rodando (PID: $($process.Id))" -ForegroundColor Green
    }

    # Injetar DLL
    Write-Host ""
    Write-Host "[*] Injetando DLL no processo..."
    $injectionSuccess = [ProcessInjector]::InjectDLL($process.Id, $target.DLLPath)

    if ($injectionSuccess) {
        Write-Host "[✓] SUCESSO: $($target.DLLName) injetada em $($target.BinaryName)" -ForegroundColor Green
        $successCount++
    } else {
        Write-Host "[✗] FALHA: Não foi possível injetar $($target.DLLName)" -ForegroundColor Red
        $failureCount++
    }

    Write-Host ""
}

# ════════════════════════════════════════════════════════════════════════════
# RESUMO FINAL
# ════════════════════════════════════════════════════════════════════════════

Write-Host ("=" * 80)
Write-Host "📊 RESUMO DA INJEÇÃO" -ForegroundColor Cyan
Write-Host ("=" * 80)
Write-Host ""

Write-Host "✅ Sucessos: $successCount/3" -ForegroundColor Green
Write-Host "❌ Falhas: $failureCount/3" -ForegroundColor Red
Write-Host ""

if ($successCount -eq 3) {
    Write-Host "🎉 TODAS AS DLLs FORAM INJETADAS COM SUCESSO!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Próximos passos:" -ForegroundColor Cyan
    Write-Host "1. Verifique se todos os processos continuam rodando:"
    Write-Host "   Get-Process ps_dbAgent, ps_login, ps_game"
    Write-Host ""
    Write-Host "2. Conecte com o client game para testar:"
    Write-Host "   Login: luissimon / 12345678"
    Write-Host ""
    Write-Host "3. Se tudo funcionar, marque a task como completa!"
    Write-Host ""
    exit 0
} elseif ($successCount -gt 0) {
    Write-Host "⚠️  INJEÇÃO PARCIAL: $successCount/3 DLLs injetadas" -ForegroundColor Yellow
    Write-Host "Verifique os erros acima e tente novamente" -ForegroundColor Yellow
    exit 1
} else {
    Write-Host "❌ TODAS AS INJEÇÕES FALHARAM" -ForegroundColor Red
    Write-Host "Verifique os erros acima" -ForegroundColor Red
    exit 1
}
