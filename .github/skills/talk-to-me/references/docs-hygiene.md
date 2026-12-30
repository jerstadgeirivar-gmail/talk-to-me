# TalkToMe Documentation Hygiene (`docs/` vs `.dev/`)

Keep enduring product/engineering documentation strictly separated from iterative working notes.

## Directory Contract

| Directory | Audience & Purpose | What Belongs Here |
|---|---|---|
| `README.md` | End users & GitHub visitors | Installation, first start, dictation, voice command, provider overview, privacy summary, quick troubleshooting. |
| `docs/` | Enduring product, user, operator, and architecture documentation | `architecture.md`, `configuration.md`, `development.md`, `manual-test-plan.md`, `threat-model.md`, `troubleshooting.md`, and `docs/adr/*.md` (Architectural Decision Records). |
| `.dev/` | Iterative development notes, plans, ledgers, reviews, and spec tracking | `implementation-plan.md`, `ledger.md`, `build-ledger.md`, `decisions.md`, `latest-commit-review.md`, `requirements-index.md`, `requirements-status.md`, and future feature/refactor scratchplans. |
| `.github/skills/` | Reusable AI agent skills (tracked in Git) | `talk-to-me` (companion skill), `install-talk-to-me` (packaging/install), `windows-uia` (GUI automation). |
| `artifacts/` | Ignored build, publish, installer, and validation outputs | `artifacts/validation/<run-name>/` screenshots, UIA trees, logs, and reports. Never commit private transcripts or screenshots. |

## Rules for Adding or Updating Docs

1. **Product/runtime behavior changed?** Update the relevant enduring file in `docs/` (`configuration.md`, `troubleshooting.md`, `architecture.md`, or `development.md`) and `README.md` if user-facing.
2. **Architectural trade-off made?** Add or amend an ADR under `docs/adr/NNN-<topic>.md`.
3. **Working plan, slice log, commit review, or spec-status matrix?** Put it in `.dev/`, never in `docs/`.
4. **Validation evidence recorded?** Summarize verified commands, pass/fail results, evidence directory names, and untested limitations in `docs/development.md` (for packaged releases) or `.dev/ledger.md` (for in-progress work), using [validation-record-template.md](../assets/validation-record-template.md).
5. **Preserve repo knowledge in Git:** Record operational fixes, verified commands, and conventions in tracked repository files—never leave them only in local assistant memory.
6. **Verify links after moves:** Whenever moving a file between `docs/` and `.dev/`, search the workspace for inbound and outbound relative Markdown links and update them immediately.
