# TalkToMe Definition of Done & Quality Checklist

Verify every applicable item before reporting work as complete.

## Code & Architecture
- [ ] Changes respect project boundaries (`Core` platform-independent, `Infrastructure` adapters/IO, `App` WPF composition).
- [ ] Provider settings stay in `ApplicationSettings`; secrets stay exclusively in DPAPI (`%LOCALAPPDATA%\TalkToMe\Secrets`).
- [ ] No silent fallback between transcription providers; remote endpoints enforce HTTPS.
- [ ] Runtime diagnostics contain no audio, transcripts, prompts, vocabulary text, API keys, or raw provider bodies.
- [ ] `dotnet build TalkToMe.sln --configuration Debug` succeeds cleanly without regressions.

## Live Application Validation (Mandatory for Runtime/UI/Settings/Packaging Changes)
- [ ] Executed against the real built `TalkToMe.App.exe` (no unit tests, mocks, stubs, or fake executables).
- [ ] Exercised both the normal path and relevant failure/recovery paths.
- [ ] Used `--diagnostic-data-directory` for isolated Debug runs so any running production instance remained undisturbed.
- [ ] Inspected observable results (UI status, transcripts, JSONL logs, and PrintWindow screenshots) rather than relying on exit code `0`.
- [ ] Evidence stored under a fresh `artifacts/validation/<name>/` directory (git-ignored).
- [ ] Explicitly disclosed any scenarios or environments that were not tested.

## Local Installation (When Deploying Changes Locally)
- [ ] Delegated to `.github/skills/install-talk-to-me/SKILL.md`.
- [ ] All `TalkToMe.App` processes terminated and verified gone before running the installer.
- [ ] Installed binary verified at `%LOCALAPPDATA%\Programs\TalkToMe\TalkToMe.App.exe` with expected version and live validation pass.

## Documentation & Repository Hygiene
- [ ] Enduring user/architecture/config/troubleshooting docs updated in `docs/` (and `README.md` if user-facing).
- [ ] Working plans, ledgers, reviews, and tracking notes kept in `.dev/`, not `docs/`.
- [ ] Markdown links verified after any file moves or renames.
- [ ] No commits or pushes made unless explicitly requested by the user.
