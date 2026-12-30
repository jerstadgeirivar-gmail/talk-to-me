### <Feature or Change Name>, version <X.Y.Z> (<YYYY-MM-DD>)

<One-paragraph summary of the runtime, UI, or packaging change and any key invariants affected.>

Live Debug validation (`artifacts/validation/<run-dir>`, executed against `src\TalkToMe.App\bin\Debug\net10.0-windows\TalkToMe.App.exe` using `--diagnostic-data-directory`):

- **Normal path (`<evidence-subdir>`, PASS/FAIL):** <Exact steps exercised, observable UI/transcript/log result, and key metrics.>
- **Failure / recovery path (`<evidence-subdir>`, PASS/FAIL):** <Real failure triggered, recovery action taken, and verified end state.>
- **Isolation check:** <Confirm whether any running production `TalkToMe.App` process remained undisturbed.>

Installed-binary validation (if packaged via `.github/skills/install-talk-to-me/SKILL.md`, installer SHA-256 `<SHA256>`, install log `artifacts/validation/<install.log>`):

- **Installed normal & recovery journeys (`artifacts/validation/<installed-dir>`, PASS/FAIL):** <Summary against `%LOCALAPPDATA%\Programs\TalkToMe\TalkToMe.App.exe`.>
- **Normal launch outside driver (`<evidence-subdir>`, PASS/FAIL):** <Verified visible version, `Ready` status, and responsive window/process.>
- **Not exercised in this change:** <Explicit list of environments, providers, or edge cases not tested.>
