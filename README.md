# AI Kit

Portable Cursor + Claude Code kit: reusable skills, agents, commands, scripts, and a greenfield bootstrap.

## Layout

| Path | Purpose |
|------|---------|
| [AGENTS.md](AGENTS.md) | Kit maintenance instructions (edit this only for root context) |
| [bootstrap/bootstrap-cursor-claude.md](bootstrap/bootstrap-cursor-claude.md) | Agent prompt that scaffolds the AI tooling layout; `bootstrap-into.sh` pre-fills it |
| [core/](core/) | Shared git, debug, observation, and workflow skills, plus git slash commands |
| [packs/workflow-lapa/](packs/workflow-lapa/README.md) | Feature loop: `/feature-dev` (grill spec → `docs/specs/` → plan → verify → TDD → review) |
| [packs/software-frontend/](packs/software-frontend/README.md) | React-oriented skills and agents |
| [packs/hiking-tutor/](packs/hiking-tutor/) | Hiking coach domain pack (from esc-tutor) |
| [packs/sdd/](packs/sdd/README.md) | Spec-driven loop. See the pack README for commands, artifacts, and notes. Separate from `/feature-dev` |
| [packs/mattpocock-fork/](packs/mattpocock-fork/README.md) | Idea-to-ship engineering and productivity skills. Install beside `core`. See the pack README |
| [templates/](templates/) | Minimal project stubs with working examples |
| [docs/](docs/) | Architecture and how to add a pack |
| [CHANGELOG.md](CHANGELOG.md) | Version history |

| Tool | Reads |
|------|--------|
| Codex / Cursor | `AGENTS.md` |
| Claude Code | `CLAUDE.md` → `AGENTS.md` |
| Cursor (legacy) | `.cursorrules` → `AGENTS.md` |

Do not replace those symlinks with copies.

## Install a pack into a project

From the kit root:

```bash
sh core/scripts/install-into.sh --target /path/to/project --pack core
sh core/scripts/install-into.sh --target /path/to/project --pack software-frontend
sh core/scripts/install-into.sh --target /path/to/project --pack hiking-tutor --link
sh core/scripts/install-into.sh --target /path/to/project --pack sdd
sh core/scripts/install-into.sh --target /path/to/project --pack mattpocock-fork
sh core/scripts/install-into.sh --target /path/to/project --pack workflow-lapa
```

`--force` overwrites existing names. `--link` runs the project's `.agents/scripts/link.sh` after copy. `--skip-validate` bypasses pack validation.

Some packs depend on `core` for shared skills (grilling, tdd, domain-modeling, codebase-design, code-review). Install `core` first for those packs.

Target projects keep **`.agents/skills/`**, **`.agents/agents/`**, **`.agents/commands/`** as source of truth (Cursor loads `.agents/skills/` natively; Claude adapters under `.claude/`), not Shield's `.claude/`-canonical layout.

## Bootstrap a project

From the kit root, write a pre-filled `BOOTSTRAP.md` into a new or existing project:

```bash
sh core/scripts/bootstrap-into.sh --target /path/to/project
sh core/scripts/bootstrap-into.sh --target /path/to/project --pack core,sdd --run
```

The script detects the mode (greenfield or existing), project name, kind, runtime commands (package manager scripts, Makefile, uv/poetry, cargo, go), existing instruction files (`CLAUDE.md`, `.cursorrules`, `.cursor/rules/*.mdc`, …), installed pack content, and top-level dirs. Anything it can't detect is marked `TODO(agent)`. The agent fills those in from the repo and confirms the brief with you before it writes anything. In existing projects it merges a real `CLAUDE.md` / `.cursorrules` into `AGENTS.md` and turns them into symlinks.

- `--pack` installs packs first via `install-into.sh` (`core` goes first).
- `--run` starts `claude` in the target with the prompt. Without it, open the target and say *"Read BOOTSTRAP.md and execute it."*
- `--name` overrides the detected name; `--force` overwrites an existing `BOOTSTRAP.md`.

Manual fallback: fill the brief in `bootstrap/bootstrap-cursor-claude.md` and paste the whole file to an agent. For a working example of the result, see `templates/markdown-coach/` or `templates/software-app/`.

## Validation

Run `sh core/scripts/validate-pack.sh` to check all packs for consistency (pack.yaml vs actual files, reference links, symlinks).

## Ticket placeholders

`core` git-workflow uses `TICKET-1234` examples. Override naming in the consuming project's `AGENTS.md` or a local fork of the skill.
