# TalkToMe Engineering Principles & Invariants

Non-negotiable rules that govern every change in the TalkToMe repository.

## Product & Provider Invariants

- **Local Whisper is the default:** Fresh installations select `local-whisper`. Legacy installations with complete Azure configuration and a protected Azure key migrate once to `azure-openai`.
- **No silent fallback between providers:** If the selected provider is misconfigured, missing a model, or fails, surface the exact error and recovery path. Never silently route audio to another provider.
- **Honest capability reporting:** LM Studio and Ollama profiles must never transmit audio to text-only endpoints; they report their current speech-to-text limitation explicitly.
- **Endpoint security:** Remote endpoints must use HTTPS. Plain HTTP is allowed only for loopback hosts (`localhost`, `127.0.0.1`, `::1`).
- **Settings apply cleanly:** Provider settings live in `ApplicationSettings` (`settings.json` via atomic write-and-replace). Saving settings takes effect on the next transcription job without interrupting an active job.

## Privacy, Secrets & Audio Durability

- **DPAPI-only credentials:** API keys and tokens are stored solely in the current-user namespaced DPAPI store (`%LOCALAPPDATA%\TalkToMe\Secrets`). Never store plaintext secrets in `settings.json`, logs, screenshots, git, or published packages.
- **Strict log redaction:** Runtime diagnostics (`runtime-<UTC date>-<PID>.jsonl`) may log lifecycle, provider ID, audio sizes/durations, bitrates, HTTP status/error codes, request IDs, and timings, but must NEVER log audio bytes, transcripts, prompts, vocabulary contents, API keys, or raw provider response bodies.
- **Canonical local recording:** Microphone audio is recorded durably as 16 kHz, 16-bit, mono PCM `.wav` under `%LOCALAPPDATA%\TalkToMe\Pending` with crash recovery on startup.
- **Audio cleanup:** Completed recordings are deleted after transcription. Failed recordings are deleted by default unless `Keep audio after failed transcription` is enabled. Externally imported audio files are NEVER modified or deleted.
- **Clipboard stewardship:** Automatic insertion temporarily uses the clipboard and restores prior contents on success, activation failure, paste failure, or cancellation while TalkToMe still owns the staged text.

## Process Isolation & Safety

- **Single-instance isolation:** Production runs share a per-user mutex. Diagnostic runs using `--diagnostic-data-directory` scope their mutex, activation event, and fallback `Pending` directory to a hash of that directory, allowing safe Debug UIA runs alongside a running installed app.
- **Never disturb the user's running app unnecessarily:** Do not kill the user's production `TalkToMe.App` process during ordinary Debug testing unless required (e.g., before local installation via `install-talk-to-me`).
- **Never run an installer with `TalkToMe.App` alive:** Always delegate local installs to `install-talk-to-me`, which stops all instances and verifies zero remain before launching setup.
- **Per-user Inno Setup identity:** Do not run the installer into an `artifacts/` folder under the current Windows user; the stable `AppId` rewrites that user's production uninstall and startup registration.

## Testing & Validation Policy

- **Real integration & E2E only:** Never create, recommend, run, or rely on unit tests, mocks, stubs, fakes, spies, or simulated executables.
- **Real dependencies:** Test against the real built `TalkToMe.App.exe`, real WPF controls, real files, and real transcription providers. If an external dependency is unavailable, report the journey as blocked instead of faking it.
- **Cost guard for paid cloud tests:** Long paid transcription validation is capped at 2 hours per input. Paid cloud modes require explicit task authorization.
- **Evidence over exit codes:** Exit code `0` is not proof of success. Inspect UI state, transcripts, logs, and screenshots before claiming a pass.
