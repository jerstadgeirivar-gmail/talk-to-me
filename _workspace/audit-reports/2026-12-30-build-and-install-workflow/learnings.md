# Audit Learnings: build-and-install-workflow
Date: 2026-12-30
Mode: medium
Verdict: Needs improvement before merge

## Recurring Patterns
- Prose-only multi-step skill procedures (version discovery, ISCC lookup, dotnet publish, secret scan, checksum, install, normal-launch check) cause 50+ tool calls and repeated context bloat; always consolidate into composable scripts emitting compact JSON.
- `--diagnostic-data-directory` sets `ApplicationVersionText` to `"Portable build"` in `src/TalkToMe.App/App.xaml.cs:133`; never assert a semantic version string in the UI while diagnostic flags are active.

## Codebase-Specific Insights
- Single-instance mutex is `Local\TalkToMe.Application.Mutex` (scoped by diagnostic directory SHA-256 prefix when `--diagnostic-data-directory` is passed).
- `packaging/TalkToMe.iss` uses `Check: ShouldStartApplication` (not `skipifsilent`), allowing `/TALKTOMERESTART` during self-update while suppressing auto-launch during silent local installs.
- `windows-uia/scripts/invoke-uia.ps1` supports read-only PID-scoped UIA verification and screenshot capture, which can be reused directly for post-install normal-launch verification.

## Open Questions
- Whether CI (`.github/workflows/windows-installer.yml`) should later invoke a shared packaging script to eliminate remaining CI/local duplication.

## For Future Agents
- Always run `.github/skills/install-talk-to-me/scripts/build-and-install.ps1` instead of manually chaining `dotnet build`, `dotnet publish`, `--scan-package`, `ISCC.exe`, SHA-256, and `install-local.ps1`.
- Use `.github/skills/install-talk-to-me/scripts/verify-installed-launch.ps1` for Step 8 normal-launch verification outside the test driver.
