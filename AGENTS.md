# Repository validation requirements

**Response language:** Always respond in English, even when the user writes in another language. Keep technical terminology in English.

## Primary operational skills

- Use `.github/skills/talk-to-me/SKILL.md` as the primary TalkToMe companion skill for repository orientation, architecture, build/debug workflows, diagnostics, and `docs/` vs `.dev/` documentation hygiene.
- Use `.github/skills/windows-uia/SKILL.md` for Windows UI Automation inspection and GUI validation. It bundles an app-neutral FlaUI UIA3 engine, JSON journeys, evidence/lifecycle safeguards and the TalkToMe adapter. Load only the relevant references and reuse the scripts before writing new automation code.
- Use `.github/skills/install-talk-to-me/SKILL.md` whenever installing, reinstalling, upgrading, or locally deploying TalkToMe.
- The installer workflow must terminate every running `TalkToMe.App` process and verify none remain before launching the installer.

Live application validation is a mandatory part of the definition of done.

- For every change that can affect runtime behavior, UI behavior, installation, packaging, updates, operating-system integration, audio handling, transcription, clipboard handling, or persisted settings, run the affected journey against the real built application.
- A successful build, static analysis, mocks, and unit tests do not substitute for live application validation.
- Exercise both the normal path and relevant failure/recovery paths. Re-run existing end-to-end scenarios that could reasonably regress because of the change.
- Inspect the observable result and generated evidence. Do not infer success merely from process exit or compilation.
- Report which live journeys were run, their results, and evidence locations. Explicitly identify anything that was not tested.
- If the environment prevents a required live test, state that the work is not fully validated; never describe it as complete or passing without that qualification.
- Documentation-only changes require link/content validation but do not require launching the application unless they describe runtime behavior that also changed.
