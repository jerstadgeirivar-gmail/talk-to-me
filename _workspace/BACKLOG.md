# Backlog

<!-- audit: 2026-12-30-build-and-install-workflow -->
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

<!-- audit: 2026-12-30-build-and-install-workflow -->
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
