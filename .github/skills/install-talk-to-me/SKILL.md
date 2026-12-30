---
name: install-talk-to-me
description: "Install, reinstall, upgrade, or locally deploy the TalkToMe Windows application. Use for: build installer, install locally, reinstall TalkToMe, upgrade installed app, deploy and install, silent installer. WHEN: install it, install locally, deploy locally, run setup, update installed TalkToMe. Always kills and verifies all TalkToMe.App processes before starting the installer, then verifies the installed executable and live application."
argument-hint: "Build and install the current branch locally, then verify the installed app"
---

# Install TalkToMe

Use this workflow for every local installation. The process-stop precondition is mandatory and must not be delegated to the user.

## Fast Path (Preferred Single-Command Orchestrator)

Run [build-and-install.ps1](./scripts/build-and-install.ps1) from the repository root after Debug journeys pass:

```powershell
.\.github\skills\install-talk-to-me\scripts\build-and-install.ps1
```

It automatically resolves the next three-part version (or accepts `-Version <x.y.z>`), finds `ISCC.exe`, builds Release, publishes self-contained `win-x64`, runs `TalkToMe.UiDriver --scan-package`, compiles `packaging/TalkToMe.iss`, writes the `.sha256` checksum, verifies the hash, stops every `TalkToMe.App` process, verifies `Local\TalkToMe.Application.Mutex` is free, runs the silent installer, checks the installed `ProductVersion` and install log, and emits compact JSON.

For normal-launch verification outside the test driver (Step 8), run [verify-installed-launch.ps1](./scripts/verify-installed-launch.ps1) (or pass `-VerifyNormalLaunch` to `build-and-install.ps1` if no additional diagnostic journeys remain):

```powershell
.\.github\skills\install-talk-to-me\scripts\verify-installed-launch.ps1 -ExpectedVersion <x.y.z>
```

## Critical Version-Label Rule

- **File `ProductVersion`** (`(Get-Item $exe).VersionInfo.ProductVersion`): always reflects the installed package version (`1.0.22+...`); verified automatically by `install-local.ps1`.
- **Diagnostic UIA journeys (`--diagnostic-data-directory` / `--diagnostic-audio`):** `src/TalkToMe.App/App.xaml.cs` intentionally sets `ApplicationVersionText` to `"Portable build"`. **Never** assert a semantic version string in `ApplicationVersionText` during diagnostic-mode journeys.
- **Normal launch (no diagnostic flags):** `ApplicationVersionText` displays `"Version <x.y.z>"`; verified by `verify-installed-launch.ps1`.

## Procedure

1. Read [installation principles](./references/principles.md) if changing packaging or install behavior.
2. Ensure requested source changes are complete and the working tree state is understood.
3. Build the solution and run the relevant normal and failure/recovery UI journeys against the real Debug app before packaging. Use real integration/end-to-end checks only; do not run unit tests or substitute mocks, stubs, or simulated executables.
4. Run [build-and-install.ps1](./scripts/build-and-install.ps1) (optionally with `-Version <x.y.z>` or `-BuildOnly`). It delegates installation to [install-local.ps1](./scripts/install-local.ps1).
5. Run the affected journeys against the exact installed binary (`%LOCALAPPDATA%\Programs\TalkToMe\TalkToMe.App.exe`). Every install must attempt real-audio transcription through a real provider and verify a nonempty transcript; recording or opening a picker alone is insufficient. Inspect UI status and generated evidence rather than inferring success from exit codes.
6. Run [verify-installed-launch.ps1](./scripts/verify-installed-launch.ps1) (`-ExpectedVersion <x.y.z>`) to launch the installed app normally outside the test driver, verify visible `ApplicationVersionText`, responsive window/process, and captured screenshot, and leave the app running. Record reusable commands, results, blocked journeys, and evidence locations in tracked repository documentation.
7. Complete every item in [the checklist](./references/checklist.md).

## Completion gate

Do not report installation as successful unless the old process was confirmed stopped, the installer exited successfully, the installed binary exists with the expected version, and the installed application completed a live validation journey. Do not report the work as fully validated if a required journey failed, stalled, or was blocked; distinguish installation success from incomplete transcription or update validation.