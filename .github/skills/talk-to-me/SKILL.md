---
name: talk-to-me
description: "Companion skill for developing, building, running, debugging, validating, documenting, and operating the TalkToMe Windows 11 WPF dictation application. Use for: TalkToMe architecture, coding conventions, build and debug workflows, audio and transcription providers, DPAPI settings, diagnostics inspection, docs vs .dev organization, and routing to specialized UIA or installer skills. WHEN: develop TalkToMe, work on TalkToMe, build TalkToMe, run TalkToMe, debug TalkToMe, TalkToMe architecture, TalkToMe workflow, TalkToMe diagnostics, TalkToMe docs, where do dev notes go, release TalkToMe, deploy TalkToMe."
argument-hint: "Develop, debug, validate, or organize work in the TalkToMe repository"
---

# TalkToMe Companion Skill

Central operational and engineering companion for the TalkToMe (.NET 10 WPF) repository. Load only the reference needed for the current task.

## Skill Ecosystem & Routing

Keep specialized operational skills separate and delegate to them directly instead of duplicating their procedures:

| Need | Action / Skill |
|---|---|
| Local packaging, Inno Setup installer build, process stop, local install/upgrade | Delegate to sibling skill [install-talk-to-me](../install-talk-to-me/SKILL.md) |
| Windows UI Automation inspection, PrintWindow screenshots, live WPF UI journeys | Delegate to sibling skill [windows-uia](../windows-uia/SKILL.md) |
| Architecture, build/debug workflows, provider rules, diagnostics, docs hygiene | Stay in this skill and load the matching reference below |

## Progressive Loading Map

Load only the references relevant to your task:

- **Invariants, privacy, testing policy, and safety rules:** [references/principles.md](./references/principles.md)
- **Solution layout, runtime pipeline, state machine, and local paths:** [references/architecture.md](./references/architecture.md)
- **Build, diagnostic launch, UiDriver journeys, logs, and GitHub release flow:** [references/workflows.md](./references/workflows.md)
- **Documentation boundary (`docs/` vs `.dev/` vs `artifacts/`):** [references/docs-hygiene.md](./references/docs-hygiene.md)
- **Definition of Done and validation gates:** [references/checklist.md](./references/checklist.md)
- **Environment & process preflight script:** [scripts/dev-status.ps1](./scripts/dev-status.ps1)
- **Validation record template:** [assets/validation-record-template.md](./assets/validation-record-template.md)

## Core Workflow

1. **Orient and inspect live state.**
   Run [dev-status.ps1](./scripts/dev-status.ps1) to inspect running `TalkToMe.App` instances, the installed binary version, Debug build freshness, `.NET` SDK, and recent runtime diagnostics before touching code or launching the app.
2. **Respect product invariants.**
   Read [principles.md](./references/principles.md) before changing providers, settings, credentials, audio handling, clipboard insertion, or single-instance behavior.
3. **Implement within clear project boundaries.**
   Consult [architecture.md](./references/architecture.md) to keep `TalkToMe.Core` platform-independent, `TalkToMe.Infrastructure` responsible for audio/providers/Win32/persistence, and `TalkToMe.App` responsible for WPF composition and lifecycle.
4. **Validate against the real application.**
   Follow [workflows.md](./references/workflows.md) and delegate GUI journeys to `windows-uia`. Use `--diagnostic-data-directory` for isolated Debug runs so a running production instance is never disturbed. Exercise both normal and failure/recovery paths; never substitute unit tests or mocks for live validation.
5. **Install or upgrade locally when deploying changes.**
   Delegate packaging, process termination, silent installation, and installed-binary verification to `install-talk-to-me`. Never launch an installer while any `TalkToMe.App` process is running.
6. **Keep documentation and dev notes clean.**
   Follow [docs-hygiene.md](./references/docs-hygiene.md): enduring user, architecture, configuration, troubleshooting, and ADR docs belong in `docs/`; iterative working plans, ledgers, commit reviews, and spec-tracking tables belong in `.dev/`. Record live validation runs using [validation-record-template.md](./assets/validation-record-template.md).
7. **Pass the completion gate.**
   Verify every applicable item in [checklist.md](./references/checklist.md) before declaring work done.

## Completion Gate

Do not declare runtime, UI, packaging, or settings work complete until the real built application has passed the affected normal and failure/recovery journeys, observable evidence has been inspected, untested boundaries are explicitly disclosed, and repository documentation reflects the current behavior.
