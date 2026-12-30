# TalkToMe Architecture & Layout Reference

## Solution Projects (`TalkToMe.sln`)

| Project | Path | Responsibility |
|---|---|---|
| `TalkToMe.Core` | `src/TalkToMe.Core` | Platform-independent contracts, state machine (`ApplicationStateController`), recording/transcription/insertion models, and `ApplicationSettings`. |
| `TalkToMe.Infrastructure` | `src/TalkToMe.Infrastructure` | NAudio sources & WAV writer, Windows Media Foundation `LowBandwidthAudioEncoder`, PCM segmentation & encrypted checkpoints, provider registry & `TranscriptionProviderCoordinator`, Local Whisper / Azure OpenAI / LM Studio / Ollama adapters, Win32 hotkey/clipboard/window adapters, DPAPI secret store, JSON persistence, and JSONL diagnostics. |
| `TalkToMe.App` | `src/TalkToMe.App` | .NET 10 WPF composition root, windows (`MainWindow`, `SettingsWindow`), view models, hotkey message routing, `SingleInstanceCoordinator`, system tray integration, and GitHub CLI self-updater. |
| `TalkToMe.UiDriver` | `tools/TalkToMe.UiDriver` | FlaUI UIA3 functional driver, domain validation scenarios, package secret scanner (`--scan-package`), and offline audio extractor (`--extract-audio`). |
| `TalkToMe.TestTarget` | `tools/TalkToMe.TestTarget` | Isolated standard WPF Edit window used as a safe external text-insertion target during unattended validation. |
| `packaging` | `packaging/TalkToMe.iss` | Inno Setup 6 per-user installer script (`win-x64` self-contained, model excluded). |

## Runtime Pipeline

1. **Trigger:** Global hotkey (`Win+<` default), local voice keyword (`computer`, opt-in), tray menu, or main window button.
2. **Target capture:** Records original foreground `HWND` and `PID` before recording begins.
3. **Audio capture:** `IAudioSource` emits 16 kHz, 16-bit, mono PCM frames (WASAPI microphone in production; file-backed diagnostic source in unattended tests) into the incremental WAV writer under `Pending`.
4. **Upload / segment preparation:**
   - Local Whisper uses the local PCM WAV directly with the verified `small-q5_1` model.
   - Cloud endpoints use `TranscriptionProviderCoordinator` with configured PCM segmentation (token/duration/byte limits, silence-boundary search, 1s overlap, optional DPAPI-encrypted restart checkpoints).
   - `LowBandwidthAudioUpload` defaults to `true`: cloud uploads encode to 16 kHz mono 24 kbit/s AAC (`.m4a`, `audio/mp4`) via Windows Media Foundation (~90% smaller), falling back to MP3 if AAC transforms are unavailable; unchecking it in Settings reverts to uncompressed PCM WAV.
5. **Transcription:** Selected provider executes with language mode (`auto`, `norwegian`, `norwegian-english`) and personal vocabulary (`vocabulary.txt`). No automatic provider fallback.
6. **Insertion:** `ITextInsertionService` validates the original target `HWND`/`PID`, reactivates it, pastes via temporary clipboard staging, and restores the prior clipboard contents.

## Local Runtime Paths (Per-User)

| Artifact | Path |
|---|---|
| Installed executable | `%LOCALAPPDATA%\Programs\TalkToMe\TalkToMe.App.exe` |
| Settings JSON | `%LOCALAPPDATA%\TalkToMe\settings.json` |
| Personal vocabulary | `%LOCALAPPDATA%\TalkToMe\vocabulary.txt` |
| DPAPI secrets | `%LOCALAPPDATA%\TalkToMe\Secrets\` |
| Local Whisper model | `%LOCALAPPDATA%\TalkToMe\Models\ggml-small-q5_1.bin` |
| Pending / interrupted audio | `%LOCALAPPDATA%\TalkToMe\Pending\` |
| Runtime JSONL diagnostics | `%LOCALAPPDATA%\TalkToMe\Diagnostics\runtime-<UTC-date>-<PID>.jsonl` |
| Encrypted restart checkpoints | `%LOCALAPPDATA%\TalkToMe\Diagnostics\TranscriptionJobs\<profileId>\` |
| Silent update logs | `%LOCALAPPDATA%\TalkToMe\Updates\<version>\install.log` |

## Development Environment Overrides

Applied only after the corresponding provider is already selected (never change provider selection):

- `TALKTOME_AZURE_ENDPOINT`
- `TALKTOME_AZURE_API_KEY`
- `TALKTOME_AZURE_DEPLOYMENT`
- `TALKTOME_AZURE_API_VERSION`
- `TALKTOME_WHISPER_MODEL_PATH`
