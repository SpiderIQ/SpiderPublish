# studio-lib.sh — shared helpers for the studio scripts. Sourced, never run.
#
# Works with the bash a Mac ships (3.2): no associative arrays, no ${x,,}, no mapfile.
# Never prints a key, a login file or an .npmrc line.

STUDIO_REGISTRY="https://npm.spideriq.ai"
STUDIO_SKILLS="competitor-web competitor-app factory-site-by-section"
STUDIO_SKILL_VENDOR="@di-atomic"

STUDIO_SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STUDIO_ROOT="$(cd "$STUDIO_SCRIPTS/.." && pwd)"

STUDIO_FAILS=0
pass() { printf 'PASS %s\n' "$*"; }
fail() { printf 'FAIL %s\n' "$*"; STUDIO_FAILS=$((STUDIO_FAILS + 1)); }
info() { printf '     %s\n' "$*"; }
skip() { printf 'SKIP %s\n' "$*"; }

have() { command -v "$1" >/dev/null 2>&1; }

# .env: only these names are read, and nothing in it may look like a key.
STUDIO_ENV_NAMES="SPIDERIQ_DESIGN_WORKSPACE SPIDERIQ_TEST_SITE SPIDERIQ_EMAIL STUDIO_SKILL_RUNTIME"
studio_load_env() {
  local f="$STUDIO_ROOT/.env" line name value
  [ -f "$f" ] || return 0
  # Key prefixes count only at the start of a value (or a bare line), so a domain such as
  # desk-demo.example.com or task-board.example.com is not taken for a key. Names are checked anywhere.
  if grep -Eq '(^|=)[[:space:]]*["'"'"']?(ck_|spq_|pat_|sk-)' "$f" || grep -Eq '(_authToken|_password|TOKEN=|KEY=)' "$f"; then
    printf 'FAIL .env holds something that looks like a key. Remove it: the studio never stores a key.\n'
    exit 1
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*) continue ;; esac
    name="${line%%=*}"
    value="${line#*=}"
    value="${value%%#*}"
    value="$(printf '%s' "$value" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'$/\1/")"
    case " $STUDIO_ENV_NAMES " in
      *" $name "*) [ -z "$(eval "printf '%s' \"\${$name:-}\"")" ] && [ -n "$value" ] && export "$name=$value" ;;
    esac
  done < "$f"
  return 0
}

# Compare dotted versions: ver_ge 1.2.10 1.2.9 -> true
ver_ge() {
  [ "$(printf '%s\n%s\n' "$2" "$1" | sort -t. -k1,1n -k2,2n -k3,3n | head -n1)" = "$2" ]
}

# The registry's latest version of a package (the floor; never typed).
latest_of() {
  case "$1" in
    @spideriq/*) npm view "$1" version --registry "$STUDIO_REGISTRY" 2>/dev/null | tail -n1 ;;
    *) npm view "$1" version 2>/dev/null | tail -n1 ;;
  esac
}

# The globally installed version of a package, or empty.
installed_of() {
  local root
  root="$(npm root -g 2>/dev/null)" || return 0
  [ -f "$root/$1/package.json" ] || return 0
  sed -n 's/^[[:space:]]*"version":[[:space:]]*"\([^"]*\)".*/\1/p' "$root/$1/package.json" | head -n1
}

# Where the three design skills live for a runtime.
skill_dir_for() {
  case "${1:-antigravity}" in
    claude-code) printf '%s/.claude/skills' "$STUDIO_ROOT" ;;
    cursor) printf '%s/.cursor/rules' "$STUDIO_ROOT" ;;
    windsurf) printf '%s/.windsurf/skills' "$STUDIO_ROOT" ;;
    *) printf '%s/.agents/skills' "$STUDIO_ROOT" ;;   # Antigravity and Codex both read .agents/skills
  esac
}

# The workspace the CLI is signed in to here, or empty. Prints no key.
signed_in_workspace() {
  local ws="${1:-}" out
  if [ -n "$ws" ]; then
    out="$(cd "$STUDIO_ROOT" && spideriq auth whoami -w "$ws" 2>/dev/null)"
  else
    out="$(cd "$STUDIO_ROOT" && spideriq auth whoami 2>/dev/null)"
  fi
  printf '%s\n' "$out" | sed -n 's/^[[:space:]]*Client ID:[[:space:]]*\(cli_[A-Za-z0-9_]*\).*/\1/p' | head -n1
}
