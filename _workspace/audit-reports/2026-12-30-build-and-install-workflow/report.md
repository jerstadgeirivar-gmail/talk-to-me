# Frictionless First-Class Audit Report

## 1. Verdict

**Needs improvement before merge**

The local build, package, install, and post-install verification workflow has five Critical/Major friction and evidence gaps that caused a routine "build and install new version" task (session `13cd5329-c674-4cc7-b125-134d2cde035d`, Turns 3–4) to consume 53 tool calls across two turns.

---

## 2. Scope Audited

**Reviewed:**
- Chat transcript `13cd5329-c674-4cc7-b125-134d2cde035d` ("Lydformat for tjenesten", Turns 3–4: build and install)
- `.github/skills/install-talk-to-me/SKILL.md`
- `.github/skills/install-talk-to-me/scripts/install-local.ps1`
- `.github/skills/install-talk-to-me/references/principles.md`
- `.github/skills/install-talk-to-me/references/checklist.md`
- `packaging/TalkToMe.iss`
- `.github/workflows/windows-installer.yml`
- `.github/skills/windows-uia/scripts/invoke-talk-to-me.ps1`
- `src/TalkToMe.App/App.xaml.cs` and `src/TalkToMe.App/SingleInstanceCoordinator.cs`

**Not reviewed (out of scope or missing evidence):**
- Low-bandwidth audio encoder implementation (`LowBandwidthAudioEncoder.cs`, `AudioSegmentTranscriber.cs`) — explicitly excluded per user instruction to focus friction audit on build & install
- GitHub release upload / automatic self-update restart flow

---

## 3. Executive Summary

Running "build and install new version" required 53 tool calls because the repository has an installer wrapper (`install-local.ps1`) but no unified build/version/package/scan/checksum/install orchestrator, forcing every agent run to rediscover versions, `ISCC.exe`, publish flags, `--scan-package`, and SHA-256 generation manually. Furthermore, an undocumented behavior in `App.xaml.cs` sets `ApplicationVersionText` to `"Portable build"` whenever `--diagnostic-data-directory` is passed, causing post-install UIA assertions to fail and triggering an expensive retry turn. Finally, `install-local.ps1` lacks exact version boundary matching, SHA-256 verification, single-instance mutex verification (`Local\TalkToMe.Application.Mutex`), and post-install log warning scans, and `principles.md` has documentation drift regarding `TalkToMe.iss`'s `[Run]` condition.

All five Critical/Major findings (F-001 through F-005) have high recurrence risk on every future local release and can be eliminated cleanly with composable PowerShell scripts and synchronized skill documentation.

---

## 4. Findings

### F-001: Missing single-command build, package, scan, checksum, and local install orchestrator

Severity:           Critical
Confidence:         Confirmed
Sub-agent(s):       #1 Architecture Reviewer, #5 Testing Reviewer
Evidence:           Session `13cd5329-c674-4cc7-b125-134d2cde035d` Turns 3–4 (53 tool calls); `.github/skills/install-talk-to-me/scripts/install-local.ps1` only installs a pre-built installer; `.github/workflows/windows-installer.yml` duplicates ISCC discovery, publish, and SHA-256 steps not exposed as a local script.
Why this creates friction:
  Every local build-and-install requires ~15–25 manual discovery and command calls (version lookup across installed binary/tags/artifacts, `ISCC.exe` lookup, cleaning `artifacts/publish/win-x64`, `dotnet build`, `dotnet publish`, `UiDriver --scan-package`, `ISCC.exe`, SHA-256 generation, and `install-local.ps1`) plus reading >20KB build logs.
Why this is not first-class:
  Core release packaging orchestration lives only in prose (`SKILL.md` / `principles.md`) and CI YAML instead of a single, repeatable, quiet local entrypoint.
Target state:
  One script (`.github/skills/install-talk-to-me/scripts/build-and-install.ps1`) that auto-resolves the next version (or accepts `-Version`), finds `ISCC.exe`, builds, publishes, scans for secrets, compiles Inno Setup, writes `.sha256`, calls `install-local.ps1` with hash verification, and emits a compact JSON summary.
Suggested improvement:
  Create `.github/skills/install-talk-to-me/scripts/build-and-install.ps1` with `-Version`, `-BuildOnly`, `-SkipBuild`, and `-VerifyNormalLaunch` switches and quiet build output (printing full output only on failure).
Verification:
  Run `build-and-install.ps1 -BuildOnly` or full local install and verify structured JSON output, installer SHA-256 match, and installed binary version in a single command.
Backlog required:   no (implemented immediately as above-threshold fix)

---

### F-002: Undocumented `--diagnostic-data-directory` version-label trap (`"Portable build"`)

Severity:           Critical
Confidence:         Confirmed
Sub-agent(s):       #3 Evidence Reviewer
Evidence:           `src/TalkToMe.App/App.xaml.cs` lines 125–133 (`viewModel.ConfigureUpdates("Portable build", null)` whenever `DiagnosticDataDirectory` or `DiagnosticAudioPath` is non-null); `docs/development.md` line 132; Turn 3 failure in session `13cd5329-c674-4cc7-b125-134d2cde035d`.
Why this creates friction:
  Agents assert `ApplicationVersionText` contains the installed version (e.g. `"1.0.22"`) during isolated `--diagnostic-data-directory` UIA journeys, hit a false failure (`"Portable build"`), and burn 20+ tool calls diagnosing and re-running.
Why this is not first-class:
  A deliberate runtime invariant affecting post-install validation is absent from the install skill and checklist.
Target state:
  `SKILL.md`, `references/principles.md`, and `references/checklist.md` explicitly distinguish file `ProductVersion` (checked by `install-local.ps1`), diagnostic-mode UI label (`"Portable build"`), and normal-launch UI label (`"Version <x.y.z>"`).
Suggested improvement:
  Document the diagnostic-mode version label rule prominently in `SKILL.md`, `principles.md`, and `checklist.md`, and enforce visible UI version checks only in normal-launch verification.
Verification:
  Inspect updated `SKILL.md`, `principles.md`, and `checklist.md`; confirm `verify-installed-launch.ps1` checks `ApplicationVersionText` only on normal launch without diagnostic flags.
Backlog required:   no (implemented immediately as above-threshold fix)

---

### F-003: Missing reusable normal-launch post-install verification script

Severity:           Critical
Confidence:         Confirmed
Sub-agent(s):       #5 Testing Reviewer, #3 Evidence Reviewer
Evidence:           `.github/skills/install-talk-to-me/SKILL.md` step 8; `references/checklist.md` item 15; Turn 4 of session `13cd5329-c674-4cc7-b125-134d2cde035d` hand-authored `normal-launch-check.json` and inline PowerShell to launch `%LOCALAPPDATA%\Programs\TalkToMe\TalkToMe.App.exe --show-window` and capture evidence.
Why this creates friction:
  Every install forces the agent to write bespoke PowerShell and temporary JSON scenarios to verify normal launch outside the driver, capture a screenshot, check `ApplicationVersionText`, and leave the app running.
Why this is not first-class:
  A mandatory completion gate in `SKILL.md` has no reusable script backing it.
Target state:
  A reusable `.github/skills/install-talk-to-me/scripts/verify-installed-launch.ps1` script that launches the installed executable with `--show-window` (no diagnostic flags), confirms the process stays alive and `Responding`, runs read-only PID-scoped UIA verification via `.github/skills/windows-uia/scripts/invoke-uia.ps1` for `ApplicationVersionText` containing `<ExpectedVersion>` and a screenshot, and outputs JSON with PID and evidence paths.
Suggested improvement:
  Create `.github/skills/install-talk-to-me/scripts/verify-installed-launch.ps1` and wire `-VerifyNormalLaunch` into `build-and-install.ps1`.
Verification:
  Run `verify-installed-launch.ps1 -ExpectedVersion <installed-version>` against the live installed app and inspect the captured screenshot and JSON result.
Backlog required:   no (implemented immediately as above-threshold fix)

---

### F-004: Verification and safety gaps in `install-local.ps1`

Severity:           Major
Confidence:         Confirmed
Sub-agent(s):       #1 Architecture Reviewer, #3 Evidence Reviewer, #5 Testing Reviewer
Evidence:           `.github/skills/install-talk-to-me/scripts/install-local.ps1` lines 25–62: uses `$actualVersion.StartsWith($ExpectedVersion)` (allows `1.0.2` to match `1.0.22`), has no `-Sha256Path` verification, does not check `Local\TalkToMe.Application.Mutex` (defined in `src/TalkToMe.App/SingleInstanceCoordinator.cs:9`), and does not scan the Inno Setup log for warnings/errors on exit 0.
Why this creates friction:
  Silent version-prefix collisions, unverified installer hashes, stale mutex locks, or silent Inno Setup log errors are not caught automatically.
Why this is not first-class:
  The core install gate relies on string prefix matching and exit-code-only checks instead of deterministic post-conditions.
Target state:
  `install-local.ps1` verifies optional `-Sha256Path` before running Setup, checks `Local\TalkToMe.Application.Mutex` is free after stopping processes, matches version with a strict boundary regex `^<ExpectedVersion>(\.|\+|$)`, scans the Inno Setup log for warning/error patterns, and reports all checks in its returned object.
Suggested improvement:
  Update `.github/skills/install-talk-to-me/scripts/install-local.ps1` with these backward-compatible checks and optional `-Sha256Path` parameter.
Verification:
  Test `install-local.ps1` syntax and helper logic against valid/invalid version strings, valid/invalid SHA-256, and live mutex probe.
Backlog required:   no (implemented immediately as above-threshold fix)

---

### F-005: Documentation drift in `install-talk-to-me` skill and `principles.md`

Severity:           Major
Confidence:         Confirmed
Sub-agent(s):       #1 Architecture Reviewer, #3 Evidence Reviewer
Evidence:           `.github/skills/install-talk-to-me/references/principles.md` line 32 claims `The [Run] entry uses skipifsilent`, whereas `packaging/TalkToMe.iss` line 38 uses `Check: ShouldStartApplication` (supporting `/TALKTOMERESTART`). `SKILL.md` also forces agents to read 5+ separate files before knowing the exact build/package/install commands.
Why this creates friction:
  Agents waste tokens reading multiple reference files and encounter inaccurate claims about installer behavior.
Why this is not first-class:
  Operational documentation has drifted from the actual `.iss` script and lacks a concise primary command path.
Target state:
  `SKILL.md` leads directly with `build-and-install.ps1` and `verify-installed-launch.ps1`, and `principles.md` accurately documents `Check: ShouldStartApplication` and `/TALKTOMERESTART`.
Suggested improvement:
  Update `SKILL.md`, `references/principles.md`, and `references/checklist.md` to match the real scripts and `packaging/TalkToMe.iss`.
Verification:
  Cross-check every script path, parameter name, and `TalkToMe.iss` reference in `SKILL.md` and `principles.md`.
Backlog required:   no (implemented immediately as above-threshold fix)

---

### F-006: Relative publish path in `packaging/TalkToMe.iss`

Severity:           Minor
Confidence:         Confirmed
Sub-agent(s):       #1 Architecture Reviewer
Evidence:           `packaging/TalkToMe.iss` line 28 hardcodes `Source: "..\artifacts\publish\win-x64\*"`.
Why this creates friction:
  Invoking `ISCC.exe` with an alternate publish directory requires editing the `.iss` file.
Why this is not first-class:
  Inno Setup supports `#ifndef PublishDirectory` preprocessor overrides cleanly.
Target state:
  `TalkToMe.iss` supports optional `/DPublishDirectory=...` while preserving the default relative path.
Suggested improvement:
  Add `#ifndef PublishDirectory` fallback in `packaging/TalkToMe.iss`.
Verification:
  Compile `TalkToMe.iss` with and without `/DPublishDirectory`.
Backlog required:   yes

---

### F-007: `--scan-package` checks secrets only, not publish completeness

Severity:           Minor
Confidence:         Confirmed
Sub-agent(s):       #5 Testing Reviewer
Evidence:           `tools/TalkToMe.UiDriver/Program.cs` `ScanPackageAsync` scans only for secret strings from DPAPI storage.
Why this creates friction:
  A publish missing a required runtime file would pass `--scan-package`.
Why this is not first-class:
  Package hygiene only checks negative security conditions, not positive structural completeness.
Target state:
  `--scan-package` (or a companion check) also asserts `TalkToMe.App.exe`, `TalkToMe.Core.dll`, `TalkToMe.Infrastructure.dll`, and expected native assets exist.
Suggested improvement:
  Extend package validation in `TalkToMe.UiDriver` or `build-and-install.ps1` with required-file assertions.
Verification:
  Confirm missing core assembly fails the package gate.
Backlog required:   yes

---

## 6. Backlog Candidates

### BI-001: Parameterize `PublishDirectory` in `packaging/TalkToMe.iss`

Source finding:       F-006
Problem:
  `packaging/TalkToMe.iss` hardcodes `..\artifacts\publish\win-x64\*`, coupling Inno Setup compilation to a single relative directory.
Evidence:
  `packaging/TalkToMe.iss:28`
Impact:
  Low — breaks only if packaging from a non-default publish folder.
Desired first-class outcome:
  `TalkToMe.iss` accepts optional `/DPublishDirectory=<path>` with the current relative path as default.
Suggested implementation approach:
  Add `#ifndef PublishDirectory` / `#define PublishDirectory "..\artifacts\publish\win-x64"` in `packaging/TalkToMe.iss` and use `{#PublishDirectory}\*`.
Verification:
  Compile installer with `ISCC.exe /DMyAppVersion=1.0.99 packaging\TalkToMe.iss` both with and without `/DPublishDirectory`.
Acceptance criteria:
  - Default compilation behavior unchanged.
  - Custom `/DPublishDirectory` succeeds when passed.
Dependencies:
  None
Risk level:       Low

### BI-002: Add required-file completeness assertions to `--scan-package`

Source finding:       F-007
Problem:
  `TalkToMe.UiDriver --scan-package` checks only for leaked secrets and does not verify required application assemblies are present.
Evidence:
  `tools/TalkToMe.UiDriver/Program.cs` (`ScanPackageAsync`)
Impact:
  Low — a broken publish could reach Inno Setup before being caught during post-install launch.
Desired first-class outcome:
  Package scan asserts presence of `TalkToMe.App.exe`, `TalkToMe.Core.dll`, `TalkToMe.Infrastructure.dll`, and zero secrets.
Suggested implementation approach:
  Add required-file existence checks in `ScanPackageAsync` in `tools/TalkToMe.UiDriver/Program.cs`.
Verification:
  Run `--scan-package` against `artifacts/publish/win-x64` (pass) and against a temp copy missing `TalkToMe.Core.dll` (fail).
Acceptance criteria:
  - Valid publish passes.
  - Missing core binary returns non-zero exit code with clear message.
Dependencies:
  None
Risk level:       Low

---

## 7. Tests and Verification Gaps

- **Manual check required:** Post-install normal launch + visible version check (`SKILL.md` step 8) — automated by new `verify-installed-launch.ps1`.
- **Manual check required:** Build + publish + secret scan + ISCC + SHA-256 pipeline — automated by new `build-and-install.ps1`.
- **Weak assertion:** `install-local.ps1` `StartsWith()` version check — tightened to exact version boundary regex.
- **Missing integration check:** Single-instance mutex free check (`Local\TalkToMe.Application.Mutex`) — added to `install-local.ps1`.

---

## 8. Observability Gaps

- **Missing structured failure summary:** Raw `dotnet build` / `dotnet publish` output exceeded 20KB, forcing extra file reads — `build-and-install.ps1` captures output and prints only on failure, emitting compact JSON on success.
- **Missing log scan:** `install-local.ps1` did not scan Inno Setup's log for warning/error lines when exit code was 0 — added automatic log warning scan.

---

## 9. Traceability Gaps

- **Documentation drift:** `.github/skills/install-talk-to-me/references/principles.md` stated `[Run]` uses `skipifsilent` instead of `Check: ShouldStartApplication`.
- **Documentation gap:** `--diagnostic-data-directory` setting `ApplicationVersionText` to `"Portable build"` was undocumented in `install-talk-to-me`.

---

## 10. Documentation and Skill Updates Needed

- **Skill update:** `.github/skills/install-talk-to-me/SKILL.md` — lead with `build-and-install.ps1` and `verify-installed-launch.ps1`, document the `--diagnostic-data-directory` `"Portable build"` behavior.
- **Runbook update:** `.github/skills/install-talk-to-me/references/principles.md` — fix `skipifsilent` -> `Check: ShouldStartApplication`, document `build-and-install.ps1` and version verification modes.
- **Checklist update:** `.github/skills/install-talk-to-me/references/checklist.md` — clarify normal-launch vs diagnostic-mode version verification and SHA-256 verification gate.

---

## 11. Recommended Next Iteration

1. **Immediate (above threshold — Critical & Major, implemented now):** F-001, F-002, F-003, F-004, F-005
2. **Next sprint:** None remaining at Major+
3. **Backlog (Minor):** F-006 (`BI-001`), F-007 (`BI-002`)
4. **Investigation needed:** Live end-to-end validation of `build-and-install.ps1` + `verify-installed-launch.ps1` on next version bump.

---

## 12. Fiction-Free Notes

- **Not verified:** GitHub Actions CI workflow (`windows-installer.yml`) execution on `windows-latest` runner.
- **Assumed:** Local developer machines have Inno Setup 6 installed in one of the three standard paths (`%LOCALAPPDATA%\Programs\Inno Setup 6`, `Program Files (x86)`, `Program Files`).
- **Out of scope:** Audio compression/segmentation code and multi-hour endurance tests (explicitly deferred per user request).
