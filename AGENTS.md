# AI Kit — IDE guide

Personal portable kit of reusable Cursor / Claude Code skills, agents, commands, scripts, and project bootstrap. Not a product app.

This file is the **single source of truth** for kit-maintenance context.

- **Cursor** and **Codex** read `AGENTS.md` at the repo root. `.cursorrules` is a symlink to this file.
- **Claude Code** reads `CLAUDE.md`, which is a symlink to this file.

Edit **this file only** for root instructions. Do not copy it into other agent filenames.

## Your role

You maintain this kit. Prefer small, focused changes. Do not invent product stacks or domain advice that belongs in a consuming project. When installing into a project, **copy** packs (default); do not silently overwrite without `--force`.

## File map

```
AGENTS.md                         ← this file (master)
CHANGELOG.md                      ← version history
bootstrap/
  bootstrap-cursor-claude.md      ← agent prompt; bootstrap-into.sh pre-fills it into a project
core/
  skills/                         ← shared workflow skills
    git-workflow/
    systematic-debugging/
    meta-task-observer/
    resolving-merge-conflicts/
    grilling/                     ← consolidated from packs
    grill-with-docs/
    tdd/
    domain-modeling/
    codebase-design/
    code-review/
  commands/                       ← git slash commands
  scripts/
    bootstrap-into.sh
    install-into.sh
    link.sh
    validate-pack.sh
  pack.yaml
packs/
  software-frontend/              ← React skills and agents
    skills/ agents/ pack.yaml README.md
  hiking-tutor/                   ← domain pack with profile/
    skills/ agents/ commands/ profile/ pack.yaml
  sdd/                            ← spec-driven loop
    skills/ commands/ pack.yaml README.md
  mattpocock-fork/                ← idea-to-ship skills
    skills/ commands/ pack.yaml README.md
  workflow-lapa/                  ← feature loop
    skills/ agents/ commands/ pack.yaml README.md
templates/
  markdown-coach/                 ← includes working /review example
    .agents/ AGENTS.md.stub README.md
  software-app/                   ← includes working /setup example
    .agents/ AGENTS.md.stub README.md
docs/
  architecture.md
  how-to-add-a-pack.md
```

## How to work

1. Shared software workflow pieces live under `core/`.
2. Domain or stack bundles live under `packs/<name>/` with a `pack.yaml`.
3. New or existing projects: `sh core/scripts/bootstrap-into.sh --target <path> [--pack core,...] [--run]` writes a pre-filled `BOOTSTRAP.md` into the target (fallback: fill and paste `bootstrap/bootstrap-cursor-claude.md` by hand). Keep the `<!-- INTRO -->` / `<!-- BRIEF -->` markers in that file; the script replaces those blocks.
4. Add packs to a project only: `sh core/scripts/install-into.sh --target <path> --pack <name>`.
5. Target projects use `.agents/skills/`, `.agents/agents/`, `.agents/commands/` as source of truth; recreate IDE adapters with the project's `.agents/scripts/link.sh` (or the kit linker after install).
6. Validate changes with `sh core/scripts/validate-pack.sh`.

## Pack dependencies

Some packs depend on `core` for shared skills:
- `workflow-lapa` → requires grilling, tdd, domain-modeling, codebase-design, code-review from core
- `mattpocock-fork` → requires grilling, tdd, domain-modeling, codebase-design, code-review from core
- `software-frontend` → requires tdd, code-review from core

Install `core` first when using these packs.

## Hard limits

1. Do not replace `CLAUDE.md` or `.cursorrules` with real copies — they must stay symlinks.
2. Do not put skill bodies under `.cursor/rules/` unless the user asks.
3. Do not copy Shield-only assets into the kit (`deploy-stage`, `ds-audit`, training commands, product `.mdc` rules).
4. Do not commit unless the user asks.
5. Ticket prefixes in `git-workflow` are placeholders (`TICKET-1234`); consuming projects may override.

## Recreating adapters (this kit)

From the kit root: `sh core/scripts/link.sh` (links kit-local adapters only if you add kit `.agents/` skills later). For installed projects, run that project's `.agents/scripts/link.sh`.
