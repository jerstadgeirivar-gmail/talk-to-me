# TalkToMe Build, Run, Validation & Release Workflows

## 1. Environment Preflight

Run the companion status script before building, debugging, or launching:

```powershell
& .\.github\skills\talk-to-me\scripts\dev-status.ps1
```

Use `-Json` for machine-readable output.

## 2. Build & Launch (Debug)

```powershell
dotnet restore TalkToMe.sln
dotnet build TalkToMe.sln --configuration Debug
```

Launch the Debug build normally (shows main window):

```powershell
src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe --show-window
```

Launch an **isolated** Debug instance without interfering with a running installed app:

```powershell
src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe --show-window --diagnostic-data-directory artifacts\validation\debug-run-01\data
```

## 3. UI Automation & Live GUI Journeys (Delegate to `windows-uia`)

Do not write ad-hoc inline UIA scripts. Use `.github/skills/windows-uia/SKILL.md`:

```powershell
# Inspect a running window by PID (with optional PrintWindow screenshots)
& .\.github\skills\windows-uia\scripts\invoke-uia.ps1 -Action Inspect -ProcessId <pid> -WindowAutomationId MainWindow -EvidenceDirectory artifacts\validation\uia-inspect -Screenshots

# Run a declarative JSON UI journey
& .\.github\skills\windows-uia\scripts\invoke-uia.ps1 -Action Run -ProcessId <pid> -ScenarioPath .\.github\skills\windows-uia\assets\talk-to-me-settings.json -EvidenceDirectory artifacts\validation\uia-settings

# Run a TalkToMe domain journey via the adapter
& .\.github\skills\windows-uia\scripts\invoke-talk-to-me.ps1 -Scenario Provider -ApplicationPath src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe -EvidenceDirectory artifacts\validation\provider-check -TaskAllowsPaidRequests
```

## 4. Direct `TalkToMe.UiDriver` Scenarios

Use a fresh directory under `artifacts/validation/` for every run:

```powershell
# Record-only (file-backed diagnostic audio)
dotnet run --project tools\TalkToMe.UiDriver\TalkToMe.UiDriver.csproj --no-build -- src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe _init\norwegian-audio-speech-test.mp3 artifacts\validation\record-only

# External text insertion into isolated WPF target
dotnet run --project tools\TalkToMe.UiDriver\TalkToMe.UiDriver.csproj --no-build -- src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe _init\norwegian-audio-speech-test.mp3 artifacts\validation\insertion "Dette er en test av norsk diktering." tools\TalkToMe.TestTarget\bin\Debug\net10.0-windows\TalkToMe.TestTarget.exe

# Settings & DPAPI protected storage
dotnet run --project tools\TalkToMe.UiDriver\TalkToMe.UiDriver.csproj --no-build -- src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe --settings artifacts\validation\settings

# Vocabulary migration, failure/repair, and real transcription
dotnet run --project tools\TalkToMe.UiDriver\TalkToMe.UiDriver.csproj --no-build -- src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe _init\norwegian-audio-speech-test.mp3 artifacts\validation\vocabulary-debug --vocabulary

# Azure HTTP 404 error, Settings repair, and Retry
dotnet run --project tools\TalkToMe.UiDriver\TalkToMe.UiDriver.csproj --no-build -- src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe _init\norwegian-audio-speech-test.mp3 artifacts\validation\azure-repair --azure-error-retry

# Package secret scan (after Release publish)
dotnet run --project tools\TalkToMe.UiDriver\TalkToMe.UiDriver.csproj --no-build -- --scan-package artifacts\publish\win-x64

# Offline audio excerpt extraction (<= 7200s, zero cloud requests)
dotnet run --project tools\TalkToMe.UiDriver\TalkToMe.UiDriver.csproj --no-build -- --extract-audio <source-audio> <new-output.wav> 7200
```

## 5. Runtime Diagnostics Inspection

Inspect the latest JSONL log under `%LOCALAPPDATA%\TalkToMe\Diagnostics` (or `<diagnostic-data-directory>\Diagnostics`):

```powershell
Get-ChildItem "$env:LOCALAPPDATA\TalkToMe\Diagnostics\runtime-*.jsonl" | Sort-Object LastWriteTime -Descending | Select-Object -First 1 | Get-Content -Tail 40
```

Key events to check: `segmentation.started`, `segment.completed`, `segment.compressed`, `audio.encoder.completed`, `audio.upload.prepared`, `segment.reducing`, `segment.retry`, `segment.resumed`, `azure.request.started`.

## 6. Local Packaging, Install & Upgrade (Delegate to `install-talk-to-me`)

For every local install, reinstall, upgrade, or deployment to `%LOCALAPPDATA%\Programs\TalkToMe`:

1. Load and follow `.github/skills/install-talk-to-me/SKILL.md`.
2. Ensure all Debug journeys pass before packaging.
3. Choose a three-part version greater than the currently installed or latest released version.
4. Publish self-contained `win-x64` Release, run `--scan-package`, compile `packaging/TalkToMe.iss` with Inno Setup 6.
5. Run `.github/skills/install-talk-to-me/scripts/install-local.ps1` (stops all `TalkToMe.App` instances, verifies termination, installs silently, verifies installed executable).
6. Run the affected live journeys against `%LOCALAPPDATA%\Programs\TalkToMe\TalkToMe.App.exe` and leave the app launched normally and responsive.

## 7. GitHub Release Pipeline

Official releases are produced by the manual **Build Windows installer** GitHub Actions workflow (**Actions → Run workflow**, optional 3- or 4-part version). It publishes `TalkToMe-Setup-<version>.exe` and its `.sha256` checksum as the latest GitHub Release. Installed Release builds check for updates automatically via `gh.exe` (Debug builds never auto-update).
