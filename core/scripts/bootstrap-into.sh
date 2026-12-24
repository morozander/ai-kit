#!/bin/sh
# Write a pre-filled BOOTSTRAP.md (from bootstrap/bootstrap-cursor-claude.md) into a target project.
# Usage:
#   sh core/scripts/bootstrap-into.sh --target /path/to/project
#   sh core/scripts/bootstrap-into.sh --target /path/to/project --pack core,sdd --run
#   sh core/scripts/bootstrap-into.sh --target /path/to/project --name my-app --force
# Options:
#   --target <dir>   Project folder (created if missing)
#   --name <name>    Project name (default: from manifest, else folder name)
#   --pack <list>    Comma-separated packs to install first via install-into.sh (core goes first)
#   --run            Start `claude` in the target with BOOTSTRAP.md as the prompt
#   --force          Overwrite an existing BOOTSTRAP.md
set -e

KIT_ROOT="$(CDPATH='' cd -- "$(dirname "$0")/../.." && pwd)"
SRC_DOC="$KIT_ROOT/bootstrap/bootstrap-cursor-claude.md"
TARGET=""
NAME=""
PACKS=""
DO_RUN=0
FORCE=0
TODO="TODO(agent)"
PROMPT="Read BOOTSTRAP.md and execute it."

usage() {
  echo "Usage: sh core/scripts/bootstrap-into.sh --target <dir> [--name <name>] [--pack <p1,p2>] [--run] [--force]" >&2
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --target) [ $# -ge 2 ] || usage; TARGET=$2; shift 2 ;;
    --name) [ $# -ge 2 ] || usage; NAME=$2; shift 2 ;;
    --pack) [ $# -ge 2 ] || usage; PACKS=$2; shift 2 ;;
    --run) DO_RUN=1; shift ;;
    --force) FORCE=1; shift ;;
    -h|--help) usage ;;
    *) echo "Unknown arg: $1" >&2; usage ;;
  esac
done

[ -n "$TARGET" ] || usage
[ -f "$SRC_DOC" ] || { echo "Missing $SRC_DOC" >&2; exit 1; }
mkdir -p "$TARGET"
TARGET="$(CDPATH='' cd -- "$TARGET" && pwd)"
OUT="$TARGET/BOOTSTRAP.md"

if [ "$TARGET" = "$KIT_ROOT" ]; then
  echo "Target is the ai-kit itself. Pick a project folder." >&2
  exit 1
fi
if [ -e "$OUT" ] && [ "$FORCE" -ne 1 ]; then
  echo "$OUT already exists (use --force to overwrite)." >&2
  exit 1
fi

# --- Mode (before installing anything) -------------------------------------
# .agents/ is ignored: kit installs (this script, install-into.sh) create it.
MODE=greenfield
for p in "$TARGET"/* "$TARGET"/.[!.]* "$TARGET"/..?*; do
  [ -e "$p" ] || [ -L "$p" ] || continue
  case "$(basename "$p")" in
    .git|.agents|BOOTSTRAP.md) continue ;;
  esac
  MODE=existing
  break
done

# --- Packs -----------------------------------------------------------------
PACK_LIST=""
if [ -n "$PACKS" ]; then
  raw=$(printf '%s' "$PACKS" | tr ',' ' ')
  for p in $raw; do
    [ "$p" = core ] && PACK_LIST="core"
  done
  for p in $raw; do
    [ "$p" = core ] && continue
    PACK_LIST="${PACK_LIST:+$PACK_LIST }$p"
  done
  for p in $PACK_LIST; do
    sh "$KIT_ROOT/core/scripts/install-into.sh" --target "$TARGET" --pack "$p"
  done
fi

# Ensure the kit linker is present (same rule as install-into.sh)
if [ ! -f "$TARGET/.agents/scripts/link.sh" ]; then
  mkdir -p "$TARGET/.agents/scripts"
  cp "$KIT_ROOT/core/scripts/link.sh" "$TARGET/.agents/scripts/link.sh"
  chmod +x "$TARGET/.agents/scripts/link.sh"
  echo "Installed .agents/scripts/link.sh"
fi

# --- Helpers ---------------------------------------------------------------
has() { command -v "$1" >/dev/null 2>&1; }

# Print a top-level string field of a JSON file
json_field() {
  file="$1"; field="$2"
  if has node; then
    node -e 'try{const v=require(process.argv[1])[process.argv[2]];if(typeof v==="string")process.stdout.write(v)}catch(e){}' "$file" "$field"
  elif has jq; then
    jq -r --arg f "$field" '.[$f] // empty | strings' "$file" 2>/dev/null || true
  fi
}

# Print package.json script names, one per line
json_scripts() {
  file="$1"
  if has node; then
    node -e 'try{const s=require(process.argv[1]).scripts||{};process.stdout.write(Object.keys(s).join("\n"))}catch(e){}' "$file"
  elif has jq; then
    jq -r '.scripts // {} | keys[]' "$file" 2>/dev/null || true
  fi
}

# First `name = "x"` in a TOML file
toml_name() {
  sed -n 's/^name[[:space:]]*=[[:space:]]*["'\'']\([^"'\'']*\)["'\''].*/\1/p' "$1" | head -n 1
}

RUNTIME=""
add_rt() {
  RUNTIME="${RUNTIME}  - $1
"
}

# --- Name ------------------------------------------------------------------
if [ -z "$NAME" ] && [ -f "$TARGET/package.json" ]; then
  NAME=$(json_field "$TARGET/package.json" name)
fi
if [ -z "$NAME" ] && [ -f "$TARGET/pyproject.toml" ]; then
  NAME=$(toml_name "$TARGET/pyproject.toml")
fi
if [ -z "$NAME" ] && [ -f "$TARGET/Cargo.toml" ]; then
  NAME=$(toml_name "$TARGET/Cargo.toml")
fi
if [ -z "$NAME" ] && [ -f "$TARGET/go.mod" ]; then
  NAME=$(sed -n 's/^module[[:space:]]*//p' "$TARGET/go.mod" | head -n 1)
  NAME=${NAME##*/}
fi
[ -n "$NAME" ] || NAME=$(basename "$TARGET")

# --- Kind + runtime --------------------------------------------------------
KIND=""
for m in package.json pyproject.toml requirements.txt Cargo.toml go.mod Gemfile composer.json pom.xml build.gradle build.gradle.kts Makefile; do
  if [ -f "$TARGET/$m" ]; then
    KIND="software app (detected: $m)"
    break
  fi
done

if [ -f "$TARGET/package.json" ]; then
  if [ -f "$TARGET/pnpm-lock.yaml" ]; then pm=pnpm
  elif [ -f "$TARGET/yarn.lock" ]; then pm=yarn
  elif [ -f "$TARGET/bun.lockb" ] || [ -f "$TARGET/bun.lock" ]; then pm=bun
  else pm=npm
  fi
  add_rt "install: $pm install"
  scripts=$(json_scripts "$TARGET/package.json")
  if [ -z "$scripts" ] && ! has node && ! has jq; then
    add_rt "scripts: $TODO (read package.json; node/jq not available)"
  fi
  for s in dev start build test lint typecheck format; do
    if printf '%s\n' "$scripts" | grep -qx "$s"; then
      add_rt "$s: $pm run $s"
    fi
  done
fi
if [ -f "$TARGET/uv.lock" ]; then add_rt "install: uv sync"
elif [ -f "$TARGET/poetry.lock" ]; then add_rt "install: poetry install"
elif [ -f "$TARGET/requirements.txt" ]; then add_rt "install: pip install -r requirements.txt"
fi
if [ -f "$TARGET/Cargo.toml" ]; then
  add_rt "build: cargo build"
  add_rt "test: cargo test"
fi
if [ -f "$TARGET/go.mod" ]; then
  add_rt "build: go build ./..."
  add_rt "test: go test ./..."
fi
if [ -f "$TARGET/Makefile" ]; then
  for t in install dev run build test lint check fmt format; do
    if grep -Eq "^${t}[[:space:]]*:" "$TARGET/Makefile"; then
      add_rt "$t: make $t"
    fi
  done
fi
if [ -z "$RUNTIME" ]; then
  if [ -n "$KIND" ]; then RUNTIME="  - $TODO
"
  else RUNTIME="  - $TODO (omit if not a software app)
"
  fi
fi
[ -n "$KIND" ] || KIND="$TODO"

# --- Existing instructions -------------------------------------------------
INSTR=""
for f in AGENTS.md CLAUDE.md .cursorrules .github/copilot-instructions.md; do
  if [ -L "$TARGET/$f" ]; then
    INSTR="${INSTR}- $f (symlink → $(readlink "$TARGET/$f"))
"
  elif [ -f "$TARGET/$f" ]; then
    INSTR="${INSTR}- $f (real file)
"
  fi
done
for f in "$TARGET"/.cursor/rules/*.mdc; do
  [ -f "$f" ] || continue
  INSTR="${INSTR}- .cursor/rules/$(basename "$f") (leave in place; mention in report)
"
done
[ -n "$INSTR" ] || INSTR="- none
"

# --- .agents/ content ------------------------------------------------------
list_names() {
  dir="$1"
  out=""
  [ -d "$dir" ] || return 0
  for path in "$dir"/*; do
    [ -e "$path" ] || continue
    base=$(basename "$path")
    out="${out:+$out, }${base%.md}"
  done
  printf '%s' "$out"
}
INSTALLED=""
[ -n "$PACK_LIST" ] && INSTALLED="${INSTALLED}- packs (this run): $(printf '%s' "$PACK_LIST" | sed 's/ /, /g')
"
for kind in skills commands agents; do
  names=$(list_names "$TARGET/.agents/$kind")
  [ -n "$names" ] && INSTALLED="${INSTALLED}- $kind: $names
"
done
[ -n "$INSTALLED" ] || INSTALLED="- none
"

# --- Top-level dirs --------------------------------------------------------
DIRS=""
for d in "$TARGET"/*/; do
  [ -d "$d" ] || continue
  base=$(basename "$d")
  case "$base" in
    node_modules|dist|build|out|target|vendor|coverage|__pycache__) continue ;;
  esac
  DIRS="${DIRS:+$DIRS, }$base/"
done
[ -n "$DIRS" ] || DIRS="none"

# --- Write BOOTSTRAP.md ----------------------------------------------------
BRIEF=$(mktemp)
INTRO=$(mktemp)
trap 'rm -f "$BRIEF" "$INTRO"' EXIT

cat > "$INTRO" <<EOF
Generated by \`ai-kit/core/scripts/bootstrap-into.sh\` on $(date +%Y-%m-%d) from \`$KIT_ROOT\`.
Fields marked \`$TODO\` are yours to fill in step 0 (from the repository, then confirmed with the user).

Working examples of the result: \`$KIT_ROOT/templates/markdown-coach/\` and \`$KIT_ROOT/templates/software-app/\`.
EOF

cat > "$BRIEF" <<EOF
\`\`\`
Mode: $MODE
Project name: $NAME
Kind: $KIND
One-line role: $TODO
Reply language: $TODO

Skills (kebab-case names, one per line; optional one-line purpose after —):
- $TODO

Commands (kebab-case, no slash; optional purpose after —):
- $TODO

Agents (kebab-case; first is the orchestrator):
- $TODO

Hard limits (bullets; copy into AGENTS.md as-is):
- $TODO

Generated artifacts / extra source-of-truth dirs (optional, e.g. result/, profile/): $TODO
First-session command order (optional, e.g. /setup-profile then /plan): $TODO
Install / dev / build / test / lint (detected; verify):
$RUNTIME
Packs installed from ai-kit (already under .agents/; do not rewrite):
$INSTALLED
Existing instructions to merge (existing mode only):
${INSTR}
Top-level dirs (hints for the file map): $DIRS
\`\`\`
EOF

kit_esc=$(printf '%s' "$KIT_ROOT" | sed 's/[&|\\]/\\&/g')
awk -v brief="$BRIEF" -v intro="$INTRO" '
  /<!-- INTRO:START -->/ { while ((getline l < intro) > 0) print l; skip = 1; next }
  /<!-- INTRO:END -->/   { skip = 0; next }
  /<!-- BRIEF:START -->/ { print; while ((getline l < brief) > 0) print l; skip = 1; next }
  /<!-- BRIEF:END -->/   { skip = 0 }
  !skip { print }
' "$SRC_DOC" | sed "s|{{KIT_ROOT}}|$kit_esc|g" > "$OUT"

echo "Wrote $OUT (mode: $MODE, name: $NAME)"

# --- Run -------------------------------------------------------------------
if [ "$DO_RUN" -eq 1 ]; then
  if has claude; then
    rm -f "$BRIEF" "$INTRO"
    cd "$TARGET"
    exec claude "$PROMPT"
  fi
  echo "claude not found on PATH."
fi
echo "Next: open $TARGET in Claude Code or Cursor and say: \"$PROMPT\""
