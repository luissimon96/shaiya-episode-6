# Shaiya Episode 6 - Development Progress

## 📋 Overview

Este documento consolida todo o aprendizado e progresso realizado no projeto de um servidor privado local do Shaiya Episode 6 (Win32 patch DLL).

**Última atualização**: 29 de abril de 2026  
**Status**: Estrutura completa, bloqueador técnico identificado

---

## 🎯 Objetivo Principal

Configurar um servidor local do Shaiya Episode 6 que:
- Execute os binários de servidor (ps_dbAgent.exe, ps_login.exe, ps_game.exe)
- Injete as DLLs patch (sdev-db.dll, sdev-login.dll, sdev.dll) automaticamente
- Permita testes locais com um cliente de jogo
- Mantenha dados em SQL Server (Docker)

---

## ✅ O Que Foi Feito

### 1. **Análise de Containerização**
- **Objetivo**: Entender se Win32 DLL injection é viável em Docker
- **Descoberta**: 
  - Docker Linux não pode executar binários Win32 (requer WINE/WSL2 - não viável)
  - Cheat Engine não funciona em containers
  - DLL injection via P/Invoke precisa de ambiente Win32 nativo
- **Decisão**: Arquitetura **Híbrida**
  - SQL Server em Docker (portabilidade + durabilidade)
  - Servidores Win32 rodam localmente com DLL injection via PowerShell

### 2. **Pesquisa de Métodos de Injeção de DLL**

Avaliados 4 métodos principais:

| Método | Viabilidade | Vantagens | Desvantagens |
|--------|-----------|-----------|-------------|
| **Cheat Engine** | ❌ Não (requer GUI) | Visual, fácil | Não automatizável |
| **PowerShell P/Invoke** | ✅ Sim | Automatizável, nativo, full control | Requer admin |
| **C++ Injector** | ✅ Sim | Eficiente, rápido | Requer compilação |
| **AppInit_DLLs (Registry)** | ✅ Sim | Automático, sem script | Requer reboot, global |

### 3. **Implementação: PowerShell DLL Injector**

#### Arquivos Criados:
- **`Inject-DLLs.ps1`** (14.3 KB)
  - Implementa injeção via Win32 API P/Invoke
  - APIs utilizadas: OpenProcess, CreateRemoteThread, LoadLibraryA
  - Injeta em sequência: ps_dbAgent.exe → ps_login.exe → ps_game.exe
  - Requer privilégios admin

- **`Inject-DLLs-NoRequires.ps1`** (14.3 KB)
  - Versão sem `#Requires -RunAsAdministrator`
  - Usa `Start-Process -Verb RunAs` para elevação
  - Permite execução em contextos não-admin com elevação posterior

#### Implementação Técnica:

```powershell
# Principais componentes:

1. P/Invoke Definitions (Win32 APIs)
   - OpenProcess: Abre handle para processo alvo
   - CreateRemoteThread: Cria thread no processo remoto
   - WriteProcessMemory: Escreve string DLL no espaço remoto
   - VirtualAllocEx: Aloca memória remota
   - LoadLibraryA: Carrega DLL (executado no contexto remoto)

2. Injection Logic
   - Detecta processo pelo nome (ex: ps_dbAgent.exe)
   - Calcula caminho da DLL
   - Aloca espaço e escreve string no processo remoto
   - Cria thread que executa LoadLibraryA
   - Aguarda conclusão

3. Error Handling
   - Valida existência de arquivo DLL
   - Valida acesso ao processo
   - Registra status de cada injeção
```

### 4. **Arquitetura e Documentação**

#### Documentação Criada:

- **`DLL-INJECTION-GUIDE.md`** (9.5 KB)
  - Explicação de 3 métodos de injeção
  - Código C++ de referência (~200 linhas)
  - Setup AppInit_DLLs (Registry)
  - Troubleshooting e FAQ

- **`SHAIYA-ARCHITECTURE.md`**
  - Visão geral da estrutura do projeto
  - Descrição de cada módulo (sdev, sdev-db, sdev-client, sdev-login)
  - Fluxo de arquitetura: Cliente → Login → DB Agent → Game Server
  - Componentes de rede e packets

- **`docker/README.md` + `docker/QUICKSTART.md`**
  - Setup completo do SQL Server em Docker
  - Comandos Docker para iniciar/parar containers
  - Procedimentos de criação de usuários (GM luissimon / 12345678)

- **`STATUS-TRACKING-RESTORED.md`**
  - Rastreamento do status do projeto
  - Tarefas completadas vs. pendentes
  - Dependências e bloqueadores

- **`workflow-graph/memories/`**
  - Arquivos de memória do projeto (mcp-graph)
  - Stack de tecnologia
  - Decisões arquiteturais

### 5. **Infrastructure**

#### Docker SQL Server
- ✅ Container rodando em `localhost:1433`
- ✅ Database: `Shaiya`
- ✅ User: `sa` / `YourStrongPassword123!`
- ✅ Usuário GM criado: `luissimon` / `12345678`

#### Binários Compilados
- ✅ `Release/sdev.dll` (488.5 KB) - Game Server patch
- ✅ `Release/sdev-db.dll` (109.5 KB) - DB Agent patch
- ✅ `Release/sdev-login.dll` (108.5 KB) - Login Server patch

#### Binários Alvo
- ✅ `sdev/bin/ps_game.exe` (1.51 MB)
- ✅ `sdev-db/bin/ps_dbAgent.exe` (0.56 MB)
- ✅ `sdev-login/bin/ps_login.exe` (0.30 MB)

---

## ❌ Bloqueador Atual

### Problema Identificado

**Os binários `ps_*.exe` encerram imediatamente após iniciar**, antes da injeção poder ser confirmada.

```
Timeline:
1. Start-Process ps_dbAgent.exe
2. Processo inicia
3. Processo encerra (< 1 segundo)
4. Injetor tenta acessar processo (PID já inválido)
```

### Causas Possíveis

1. **Faltam arquivos de configuração** (`.ini`, `.conf`)
2. **Faltam diretórios de dados** (imagens, som, etc)
3. **Erro ao conectar no SQL Server** (credenciais, rede)
4. **Dependências de DLL faltando** (runtime, DirectX, etc)
5. **Argumentos de linha de comando obrigatórios**

### Diagnóstico Pendente

Para resolver:
```powershell
# 1. Capturar stderr/stdout dos binários
$out = & ".\sdev-db\bin\ps_dbAgent.exe" 2>&1
Write-Host $out

# 2. Verificar se existem .ini ou config files esperados
Get-ChildItem -Recurse -Filter "*.ini"

# 3. Rodar com diferentes argumentos
& ".\sdev-db\bin\ps_dbAgent.exe" --help
& ".\sdev-db\bin\ps_dbAgent.exe" -c config.ini

# 4. Verificar dependências de DLL
& "C:\Windows\System32\dumpbin.exe" /dependents ".\sdev-db\bin\ps_dbAgent.exe"
```

---

## 📁 Estrutura de Arquivos Criados

```
shaiya-episode-6/
├── Inject-DLLs.ps1                    ✅ PowerShell injector (com #Requires)
├── Inject-DLLs-NoRequires.ps1         ✅ PowerShell injector (sem #Requires)
├── DLL-INJECTION-GUIDE.md             ✅ Guia completo de injeção
├── SHAIYA-ARCHITECTURE.md             ✅ Visão da arquitetura
├── STATUS-TRACKING-RESTORED.md        ✅ Rastreamento de status
├── DEVELOPMENT-PROGRESS.md            ✅ Este arquivo
├── docker/
│   ├── README.md                      ✅ Guia Docker
│   ├── QUICKSTART.md                  ✅ Início rápido
│   └── docker-compose.yml             ✅ Compose file
├── workflow-graph/
│   └── memories/
│       ├── shaiya-technology-stack.md ✅ Stack de tecnologia
│       └── shaiya-ep6-architecture.md ✅ Decisões arquiteturais
└── .github/
    └── instructions/
        ├── protocol-sync.instructions.md
        ├── packed-structs.instructions.md
        ├── docker-sql-setup.instructions.md
        ├── build-and-solution.instructions.md
        └── binary-hooking.instructions.md
```

---

## 🔧 Como Usar

### 1. **Iniciar SQL Server (Docker)**
```bash
docker run -e "ACCEPT_EULA=Y" -e "SA_PASSWORD=YourStrongPassword123!" \
  -p 1433:1433 -d mcr.microsoft.com/mssql/server:2019-latest
```

### 2. **Compilar DLLs**
```bash
# Visual Studio 2019
# Abrir: sdev.sln
# Build → Release | Win32
# DLLs em: Release/
```

### 3. **Rodar PowerShell Injector**
```powershell
# Com admin
.\Inject-DLLs.ps1

# Ou sem, com elevação
.\Inject-DLLs-NoRequires.ps1
```

### 4. **Diagnosticar Problema**
- Verificar logs da SQL Server
- Capturar stdout/stderr dos binários
- Verificar se .ini ou dados faltam
- Testar conectividade SQL manualmente

---

## 📚 Aprendizados Principais

### Win32 e Binary Patching
- Binários Win32 x86 precisam rodar em máquina Win32 nativa (não Docker Linux)
- DLL injection via P/Invoke requer privilégios admin
- Processos podem exitir por múltiplas razões (não só por erro óbvio)

### PowerShell + Win32 API
- C# P/Invoke em PowerShell é viável e poderoso
- `Add-Type -MemberDefinition` permite definir structs e APIs C#
- `[System.Runtime.InteropServices.Marshal]` oferece controle de memória
- Elevação de privilégios requer `Start-Process -Verb RunAs`

### Docker + Win32
- Docker Desktop (Windows) pode rodar containers Linux
- Binários Win32 **não** podem rodar em containers Linux
- Solução: SQL em Docker, servers locais com injeção nativa

### Arquitetura de Projeto
- Reverse-engineered binaries têm layout rigoroso
- Packed structs, offsets, e tamanhos são críticos
- Cross-module sync necessária para packets e configs
- Documentação de decisions (ADR) é essencial

---

## 🚀 Próximos Passos

### Imediato (Bloqueador)
1. [ ] Diagnosticar por que binários `ps_*.exe` encerram
   - Capturar stderr/stdout
   - Verificar args/config esperados
   - Testar conectividade SQL
2. [ ] Resolver problema raiz (config, deps, etc)

### Curto Prazo (Após resolver bloqueador)
3. [ ] Confirmar que DLL injection funciona
4. [ ] Testar client connection ao servidor local
5. [ ] Criar usuário de teste e fazer login

### Médio Prazo
6. [ ] Documentar procedimento de setup completo
7. [ ] Criar scripts de automação para devs
8. [ ] Possível: AppInit_DLLs registry method como fallback

### Longo Prazo
9. [ ] Integração CI/CD para compilação automática
10. [ ] Testes automatizados de injeção
11. [ ] Documentação de troubleshooting

---

## 📊 Checklist de Completude

### Documentação
- ✅ Análise de containerização
- ✅ Guia de injeção de DLL (3 métodos)
- ✅ Arquitetura do projeto
- ✅ Docker setup
- ✅ Stack de tecnologia
- ✅ Decisões arquiteturais

### Implementação
- ✅ PowerShell injector (2 versões)
- ✅ Docker SQL setup
- ✅ Binários compilados
- ✅ DLLs compiladas
- ✅ Usuário GM criado

### Bloqueador
- ❌ Binários rodando sem encerrar (PENDENTE)
- ❌ Confirmação de injeção (PENDENTE)
- ❌ Teste de client connection (PENDENTE)

---

## 📝 Notas Técnicas

### Win32 P/Invoke Constants
```csharp
// Flags para OpenProcess
const uint PROCESS_ALL_ACCESS = 0x1F0FFF;
const uint PROCESS_CREATE_THREAD = 0x0002;
const uint PROCESS_QUERY_INFORMATION = 0x0400;
const uint PROCESS_VM_OPERATION = 0x0008;
const uint PROCESS_VM_WRITE = 0x0020;
const uint PROCESS_VM_READ = 0x0010;
```

### Estrutura de Injeção
```
OpenProcess (get handle)
  ↓
VirtualAllocEx (allocate remote memory)
  ↓
WriteProcessMemory (write DLL path string)
  ↓
CreateRemoteThread (execute LoadLibraryA)
  ↓
WaitForSingleObject (wait for completion)
  ↓
CloseHandle (cleanup)
```

---

## 🎓 Referências

- [Win32 P/Invoke Documentation](https://learn.microsoft.com/en-us/dotnet/fundamentals/runtime-libraries/system-runtime-interopservices-marshal)
- [Docker MSSQL Image](https://hub.docker.com/_/microsoft-mssql-server)
- [PowerShell Add-Type](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/add-type)
- `DLL-INJECTION-GUIDE.md` (local) - Guia completo com code samples

---

**Próxima ação**: Diagnosticar por que binários encerram e corrigir bloqueador técnico.
