# Local installation checklist

- [ ] Source changes and repository status reviewed
- [ ] Solution build succeeds
- [ ] Real Debug application normal and relevant failure/recovery journeys pass, with no competing app instance
- [ ] Self-contained Release publish succeeds and passes `--scan-package`
- [ ] Inno Setup compilation succeeds
- [ ] Installer SHA-256 generated and verified by `install-local.ps1 -Sha256Path`
- [ ] Every `TalkToMe.App` process terminated before installer launch
- [ ] A second process query and `Local\TalkToMe.Application.Mutex` check confirm no instance remains
- [ ] Silent installer exits with code 0 and log scan reports no errors
- [ ] Install log retained under `artifacts/validation`
- [ ] Installed executable exists in `%LOCALAPPDATA%\Programs\TalkToMe`
- [ ] Installed executable `ProductVersion` matches expected version at version boundary
- [ ] Installed application normal and relevant failure/recovery journeys pass against the exact installed executable (note: diagnostic mode displays `Portable build` in `ApplicationVersionText`)
- [ ] Every install attempts real-audio transcription through the installed real provider; a nonempty transcript is required to mark it passed (record-only and picker-open checks do not count)
- [ ] Normal launch verified via `verify-installed-launch.ps1` (no diagnostic flags, visible `Version <x.y.z>`, responsive window and live process)
- [ ] Screenshots, UIA trees, result files, and failure evidence inspected and locations reported
- [ ] Failed, stalled, untested, or blocked journeys explicitly reported as not fully validated