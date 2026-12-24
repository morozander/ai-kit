# Bootstrap Cursor + Claude Code (agent prompt)

<!-- INTRO:START -->
**Recommended:** generate this file from the ai-kit root, so the brief is pre-filled from the target project:

```sh
sh core/scripts/bootstrap-into.sh --target /path/to/project [--pack core,sdd] [--run]
```

That writes `BOOTSTRAP.md` into the target. `--run` starts `claude` on it. Otherwise open the target in Cursor or Claude Code and say: *Read BOOTSTRAP.md and execute it.*

**Manual fallback:** fill the brief below by hand (leave unknown fields as `TODO(agent)`), then paste the whole file to an agent in the target folder. Read `{{KIT_ROOT}}` as the path of your ai-kit checkout.

Working examples of the result: `{{KIT_ROOT}}/templates/markdown-coach/` (document review coach) and `{{KIT_ROOT}}/templates/software-app/` (software project starter).
<!-- INTRO:END -->

---

## Project brief

<!-- BRIEF:START -->
```
Mode: (greenfield | existing)
Project name:
Kind: (markdown coach | software app | other — one line)
One-line role: (who the agent is)
Reply language: (user's language | always English | …)

Skills (kebab-case names, one per line; optional one-line purpose after —):
-

Commands (kebab-case, no slash; optional purpose after —):
-

Agents (kebab-case; first is the orchestrator):
-

Hard limits (bullets; copy into AGENTS.md as-is):
-

Generated artifacts / extra source-of-truth dirs (optional, e.g. result/, profile/):
First-session command order (optional, e.g. /setup-profile then /plan):
Install / dev / build / test / lint (software apps only; omit if none):

Packs installed from ai-kit (already under .agents/; do not rewrite):
-

Existing instructions to merge (existing mode only):
-
```
<!-- BRIEF:END -->

---

## You are the bootstrap agent

Work in the current working directory. You set up the AI tooling layout only: do not invent a product, stack, UI, or domain facts that are not in the brief or the repository.

### Layout

Real files are the source of truth. IDE folders hold only **relative symlinks**, created by `.agents/scripts/link.sh`.

| Path | Kind | Role |
|------|------|------|
| `AGENTS.md` | real | Master root context (Cursor, Codex) |
| `.agents/skills/<name>/SKILL.md` | real | Domain knowledge. Put `reference.md` in the **same** folder only if the skill needs tables or matrices |
| `.agents/agents/<name>.md` | real | Subagents (Claude Code). Cursor reads them when a command says to |
| `.agents/commands/<name>.md` | real | Slash-command bodies, kept thin: name the skills to load and the artifacts to write |
| `.agents/scripts/link.sh` | real | Recreates adapters (the kit's linker; finds names on its own) |
| `CLAUDE.md`, `.cursorrules` | link | → `AGENTS.md` |
| `.claude/skills/<name>` | link | → `../../.agents/skills/<name>` (**directory** link) |
| `.claude/agents/<name>.md` | link | → `../../.agents/agents/<name>.md` |
| `.claude/commands/<name>.md`, `.cursor/commands/<name>.md` | link | → `../../.agents/commands/<name>.md` |

Cursor loads `.agents/skills/` natively, so there is no `.cursor/skills/` and no `.cursor/agents/`.

---

## Steps (do in order)

### 0. Complete the brief and confirm

1. Resolve every `TODO(agent)` field from the repository: README, manifests (`package.json`, `pyproject.toml`, …), existing instruction files, and the top-level layout. If something cannot be found, leave it empty. Do not guess.
2. If skills, commands and agents are all empty, plan only the orchestrator agent and a stub `AGENTS.md` file map. Do not invent extra skills or commands.
3. Show the user the completed brief **and** the list of files you will create or change (mark each one *new* or *modify*). In existing mode, say which instruction files you will merge into `AGENTS.md` and then replace with symlinks.
4. **Wait for the user's yes.** Apply any corrections before continuing.

### 1. Write `AGENTS.md`

Include these sections:

- Title: `{Project name} — IDE guide`
- What the project is (from Kind). For a markdown coach: no build, no tests, no product UI unless the brief says otherwise.
- **Single source of truth:** Cursor and Codex read `AGENTS.md`. `.cursorrules` is a symlink. Claude Code reads `CLAUDE.md`, also a symlink. Edit **this file only** for root instructions.
- **Your role** (from the brief).
- **Runtime** (software apps): the commands from the brief, as given.
- **File map**: an ASCII tree of `.agents/` plus the main project dirs.
- **Slash commands** table: `/name` → purpose, including the commands from installed packs. Rule: when the user invokes a command, read `.agents/commands/<name>.md` and execute it exactly, and read the skills it names.
- **How to work a session** (numbered): find or create the artifact dir if there is one; load skills from disk rather than relying on memory; in Cursor the model *is* the orchestrator and `.agents/agents/` files are extra reads; in Claude Code route to the matching subagent when one exists.
- **Skill routing** table: situation → `.agents/skills/<name>/SKILL.md`, including skills from installed packs.
- **Hard limits**: those from the brief, plus always:
  - Do not replace `CLAUDE.md` or `.cursorrules` with real copies — they must stay symlinks.
  - Do not add copies of skill bodies under `.cursor/rules/` unless the user asks.
- **Recreating adapters:** `sh .agents/scripts/link.sh` from repo root.

**Existing mode:** if `AGENTS.md`, `CLAUDE.md` or `.cursorrules` are real files, carry their project-specific content (stack, conventions, architecture notes, rules) into the matching sections. Keep its meaning; drop only duplicates. Leave `.cursor/rules/*.mdc` and `.github/copilot-instructions.md` in place, and list them in the final report.

### 2. Write agents

Use this YAML frontmatter on every `.agents/agents/<name>.md`:

```yaml
---
name: kebab-case-name
model: inherit
description: One or two sentences. When to use this agent. Mention matching /commands if any.
tools: Read, Glob, Grep, Write
---
```

**Orchestrator** (first agent in the brief): a routing table (user need → optional specialist → skills). "When a slash command is used, execute `.agents/commands/<name>.md` exactly." Hard limits: "same as `AGENTS.md`", plus any one-liners from the brief.

**Specialists:** load `AGENTS.md`, the named skills, and any artifact files the brief mentions. Do not duplicate skill text.

### 3. Write skills

Each `.agents/skills/<name>/SKILL.md`:

```yaml
---
name: kebab-case-name
description: When to use this skill (and which /commands).
---
```

With no domain prose in the brief, write a **stub**: the purpose, "read user artifacts before advising", "do not invent missing fields". Point to `reference.md` only if you create it. Skills hold the how-to; commands stay thin.

Do not rewrite skills, agents or commands that came from installed packs.

### 4. Write commands

One `.agents/commands/<name>.md` per command. Required reads, numbered: artifacts if any, then `.agents/skills/.../SKILL.md` (and specialists if useful). If prerequisites are missing, tell the user which command to run first. End with the output path to write. Add the reply-language rule if the brief sets one.

### 5. Link adapters

Do not hand-write `link.sh`. If `.agents/scripts/link.sh` is missing, copy `{{KIT_ROOT}}/core/scripts/link.sh` there.

**Existing mode:** once the content from step 1 is merged, delete the real `CLAUDE.md` / `.cursorrules` (the linker refuses to replace real files).

Then run `sh .agents/scripts/link.sh` from repo root.

### 6. README and `.gitignore`

- **Greenfield:** write a short `README.md`: project name; "edit `AGENTS.md` only"; a table (Codex/Cursor → `AGENTS.md`; Claude Code → `CLAUDE.md` → `AGENTS.md`; Cursor legacy → `.cursorrules`); "after clone run `sh .agents/scripts/link.sh` if adapters are missing"; the first-session command order; one-line hard limits.
- **Existing:** do not rewrite `README.md`. Append a short "AI tooling" section with the same points.
- `.gitignore`: only if the brief names a generated dir. Ignore that dir's contents (keep a `.gitkeep` if useful). In existing mode, append; never replace.

### 7. Verify, report, clean up

Check all of these:

- `CLAUDE.md` and `.cursorrules` are symlinks to `AGENTS.md` (`ls -la`).
- `.claude/skills/*` are directory symlinks. `.claude/commands/*`, `.cursor/commands/*` and `.claude/agents/*` are file symlinks. There is no `.cursor/skills/`.
- Running `sh .agents/scripts/link.sh` a second time changes nothing.
- Every skill, agent and command in the brief exists as a real file under `.agents/`.

Report what you created and changed, and any instruction files you left in place. Then offer to delete `BOOTSTRAP.md`.

---

## Forbidden

- Replacing `CLAUDE.md` or `.cursorrules` with copies of `AGENTS.md`
- Real files (rather than relative symlinks) inside `.claude/` or `.cursor/`
- `.cursor/skills/` adapters, or `.cursor/rules/*.mdc` dumps of skill text
- Gemini, Copilot, Windsurf or other tool instruction files unless the brief asks for them
- Inventing a stack, product UI, or domain facts absent from the brief and the repo
- Deleting or overwriting existing project files beyond what step 0 listed and the user confirmed
- `git commit` unless the user asks
