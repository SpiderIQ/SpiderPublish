#!/usr/bin/env bash
# studio-preflight.sh — before every studio session. Prints READY, or the lines to fix.
#
#   bash scripts/studio-preflight.sh --job section   --site <domain> --brief briefs/<name>.md
#   bash scripts/studio-preflight.sh --job component --site <domain> --brief briefs/<name>.md
#   bash scripts/studio-preflight.sh --job template  --site <domain> --brief briefs/<name>.md
#   bash scripts/studio-preflight.sh --job starter   --site <folder> --brief briefs/<name>.md
#   bash scripts/studio-preflight.sh --job palette   --site <domain> --brief briefs/<name>.md
#
#   P1 Tools      Node 18+, the CLI and the dev server at the registry's latest (read live), both answer
#   P2 Login      SPIDERIQ_TOKEN not set; the CLI is signed in to the workspace you design in
#   P3 Folder     the right folder for the job (two folders, never mixed); never a bare `spideriq dev`
#   P4 Skills     competitor-web, competitor-app, factory-site-by-section are installed
#   P5 Brief      every line of the brief is filled in; none says "later"
#   P6 Shelf      the brief names the 3 closest parts on the shelf, each with why it does not fit
#   P7 No clash   the new name is not on the shelf or in the workspace yet
#   P8 Docs       the folder's AGENTS.md and its .spideriq/docs/ pages are there to read
#
# One FAIL = stop and fix it. No design work starts. Exit 0 READY, 1 not ready.
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/studio-lib.sh"
studio_load_env

job="" site="${SPIDERIQ_TEST_SITE:-}" brief="" port=4321
while [ $# -gt 0 ]; do
  case "$1" in
    --job) job="${2:-}"; shift 2 ;;
    --site) site="${2:-}"; shift 2 ;;
    --brief) brief="${2:-}"; shift 2 ;;
    --port) port="${2:-4321}"; shift 2 ;;
    -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
    *) echo "unknown option: $1 (see --help)"; exit 2 ;;
  esac
done
case "$job" in
  section|component|template|starter|palette) ;;
  *) echo "Give --job section|component|template|starter|palette (see --help)"; exit 2 ;;
esac

echo "Preflight: $job on ${site:-<no site>} — $STUDIO_ROOT"
echo

# ── P1 Tools ─────────────────────────────────────────────────────────────
p1=0
if have node && [ "$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)" -ge 18 ]; then :; else
  fail "P1 Node 18 or newer is needed (have: $(node --version 2>/dev/null || echo none)). Run scripts/studio-setup.sh"; p1=1
fi
if have spideriq; then
  cli_have="$(spideriq --version 2>/dev/null | tail -n1)"
  cli_floor="$(latest_of @spideriq/cli)"
  dev_have="$(installed_of @spideriq/dev-server)"
  dev_floor="$(latest_of @spideriq/dev-server)"
  if [ -z "$cli_floor" ] || [ -z "$dev_floor" ]; then
    fail "P1 cannot read the latest versions from $STUDIO_REGISTRY (signed in? npm whoami --registry $STUDIO_REGISTRY)"; p1=1
  else
    if ! ver_ge "$cli_have" "$cli_floor"; then
      fail "P1 @spideriq/cli $cli_have is behind the registry's $cli_floor. Run scripts/studio-setup.sh"; p1=1
    fi
    if [ -z "$dev_have" ] || ! ver_ge "$dev_have" "$dev_floor"; then
      fail "P1 @spideriq/dev-server ${dev_have:-not installed} is behind the registry's $dev_floor. Run scripts/studio-setup.sh"; p1=1
    fi
  fi
  if ! spideriq dev --help >/dev/null 2>&1; then
    fail "P1 spideriq dev --help does not answer (the dev server is missing). Run scripts/studio-setup.sh"; p1=1
  fi
  [ "$p1" -eq 0 ] && pass "P1 Node $(node --version), @spideriq/cli $cli_have, @spideriq/dev-server $dev_have (the registry's latest: $cli_floor, $dev_floor)"
else
  fail "P1 the spideriq CLI is not installed. Run scripts/studio-setup.sh"
fi

# ── P2 Login ─────────────────────────────────────────────────────────────
ws="${SPIDERIQ_DESIGN_WORKSPACE:-}"
if [ -n "${SPIDERIQ_TOKEN:-}" ]; then
  fail "P2 SPIDERIQ_TOKEN is set: it silently wins over the saved sign-in. Run: unset SPIDERIQ_TOKEN SPIDERIQ_WORKSPACE"
elif [ -z "$ws" ]; then
  fail "P2 SPIDERIQ_DESIGN_WORKSPACE is not set in .env (the cli_… id you design in)"
elif have spideriq; then
  got="$(signed_in_workspace)"
  if [ "$got" = "$ws" ]; then
    pass "P2 signed in to $ws, and this folder uses it"
  elif [ -n "$(signed_in_workspace "$ws")" ]; then
    fail "P2 signed in to $ws, but this folder uses ${got:-no workspace}. Run: spideriq use $ws"
  else
    fail "P2 not signed in to $ws. Run scripts/studio-setup.sh (it prints the sign-in steps)"
  fi
fi

# ── P3 Folder ────────────────────────────────────────────────────────────
template_mode=""
if [ -z "$site" ]; then
  fail "P3 no site: give --site <domain> (or set SPIDERIQ_TEST_SITE in .env). Never run a bare 'spideriq dev'."
else
  folder="$STUDIO_ROOT/$site"
  case "$job" in
    section|component|template)
      if [ -f "$folder/.spideriq-site.json" ]; then
        fail "P3 $site is a STARTER folder (site pull). A $job is made in the template folder: spideriq dev --site <domain>"
      elif [ ! -f "$folder/site.json" ]; then
        fail "P3 no template folder for $site yet. Run: spideriq dev --site $site   (it pulls ./$site and serves it)"
      elif ! grep -q "\"$site\"" "$folder/site.json"; then
        fail "P3 ./$site/site.json was pulled from another site. Pull this one: spideriq dev --site $site --pull"
      else
        served="$(curl -s -m 3 "http://127.0.0.1:$port/__docs/this-site.md" 2>/dev/null)"
        if [ -z "$served" ]; then
          pass "P3 template folder ./$site (the dev server is not running yet: spideriq dev --site $site)"
        elif printf '%s' "$served" | grep -q "$site"; then
          pass "P3 template folder ./$site, served by the dev server on 127.0.0.1:$port"
        else
          fail "P3 the dev server on 127.0.0.1:$port serves another site. Stop it, then: spideriq dev --site $site"
        fi
      fi
      if [ "$job" = "template" ] && have spideriq; then
        if spideriq dev --help 2>/dev/null | grep -q -- '--template'; then
          template_mode="yes"
        else
          template_mode="no"
        fi
      fi
      ;;
    starter)
      if [ -f "$folder/site.json" ] && [ ! -f "$folder/.spideriq-site.json" ]; then
        fail "P3 $site is a TEMPLATE folder (spideriq dev). A starter is made in the starter folder: spideriq site pull <site>"
      elif [ ! -f "$folder/.spideriq-site.json" ]; then
        fail "P3 no starter folder ./$site. Run: spideriq site new <slug> --starter <name>, or spideriq site pull <site> --dir $site"
      else
        pass "P3 starter folder ./$site (preview: spideriq site preview, never the dev server: it shows published pages only)"
      fi
      ;;
    palette)
      pass "P3 a palette needs no folder; it is tried on $site (the look bar, then spideriq templates apply-palette --dry-run)"
      ;;
  esac
fi

# ── P4 Skills ────────────────────────────────────────────────────────────
dir="$(skill_dir_for "${STUDIO_SKILL_RUNTIME:-antigravity}")"
missing=""
for s in $STUDIO_SKILLS; do [ -f "$dir/$s/SKILL.md" ] || missing="$missing $s"; done
if [ -z "$missing" ]; then
  pass "P4 the three skills are in ${dir#$STUDIO_ROOT/}"
else
  fail "P4 missing skill(s):$missing in ${dir#$STUDIO_ROOT/}. Run scripts/studio-setup.sh"
fi

# ── P5 Brief, P6 Shelf ───────────────────────────────────────────────────
name=""
if [ -z "$brief" ]; then
  fail "P5 no brief: give --brief <file> (copy the brief template from the skill for this job)"
  fail "P6 no brief, so no shelf search to check"
elif [ ! -f "$brief" ]; then
  fail "P5 brief $brief not found"
  fail "P6 no brief, so no shelf search to check"
else
  empty="" later=""
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*|'```'*|'>'*) continue ;; esac
    printf '%s' "$line" | grep -Eq '^[A-Z][A-Za-z /]*[0-9]?:' || continue
    label="${line%%:*}"
    value="$(printf '%s' "${line#*:}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    if [ -z "$value" ] || printf '%s' "$value" | grep -Eq '^<.*>$'; then
      empty="$empty, $label"
    elif printf '%s' "$value" | grep -Eqi '(^|[^a-z])(later|tbd|todo|to do|\?\?)([^a-z]|$)'; then
      later="$later, $label"
    fi
  done < "$brief"
  value_of() { sed -n "s/^$1:[[:space:]]*//p" "$brief" | head -n1 | sed 's/[[:space:]]*$//'; }
  making="$(value_of Making)"
  name="$(value_of Name)"
  bsite="$(value_of 'Test site')"
  p5=0
  [ -n "$empty" ] && { fail "P5 brief lines not filled in: ${empty#, }"; p5=1; }
  [ -n "$later" ] && { fail "P5 brief lines that say 'later': ${later#, }"; p5=1; }
  [ "$making" = "$job" ] || { fail "P5 the brief says 'Making: ${making:-?}', but this is --job $job"; p5=1; }
  [ -n "$name" ] || { fail "P5 the brief has no 'Name:'"; p5=1; }
  printf '%s' "$name" | grep -Eq '^[a-z0-9][a-z0-9-]*$' || { [ -n "$name" ] && { fail "P5 Name '$name' must be a slug: lower case, digits and dashes"; p5=1; }; }
  if [ -n "$site" ] && [ -n "$bsite" ] && [ "$bsite" != "$site" ]; then fail "P5 the brief's test site is $bsite, but --site is $site"; p5=1; fi
  [ "$p5" -eq 0 ] && pass "P5 brief $brief: every line filled in"

  if [ "$job" = "palette" ]; then
    s1="$(value_of 'Shelf 1')"
    [ -n "$s1" ] && pass "P6 closest ready palette named: $s1" || fail "P6 'Shelf 1:' must name the closest ready palette (spideriq templates palettes) and why it does not fit"
  else
    n=0
    for i in 1 2 3; do
      v="$(value_of "Shelf $i")"
      printf '%s' "$v" | grep -Eq '[^[:space:]].*(—|-|:|because|why).*[^[:space:]]' && n=$((n + 1))
    done
    if [ "$n" -eq 3 ]; then
      pass "P6 the brief names the 3 closest parts on the shelf, each with why it does not fit"
    else
      fail "P6 the brief names $n of 3 shelf parts with a reason. Search first: spideriq marketplace search <words> -t component,site_template"
    fi
  fi
fi

# ── P7 No clash ──────────────────────────────────────────────────────────
if [ -z "$name" ]; then
  fail "P7 no name to check (the brief's 'Name:')"
elif [ "$job" = "palette" ] || [ "$job" = "starter" ]; then
  if [ "$job" = "palette" ] && have spideriq && (cd "$STUDIO_ROOT" && spideriq templates palettes 2>/dev/null) | grep -qi "\"$name\"\|^ *$name\b"; then
    fail "P7 a palette called '$name' exists already. Pick another name."
  elif [ "$job" = "starter" ] && have spideriq && (cd "$STUDIO_ROOT" && spideriq site starters 2>/dev/null) | grep -q "\"$name\""; then
    fail "P7 a starter called '$name' exists already. Pick another name."
  else
    pass "P7 '$name' is not taken"
  fi
elif have spideriq; then
  hit="$(cd "$STUDIO_ROOT" && spideriq content components get-by-slug "$name" 2>/dev/null | grep -c "\"slug\": *\"$name\"")"
  if [ "${hit:-0}" -gt 0 ]; then
    fail "P7 a component '$name' exists already (shelf or this workspace). Pick another name, or improve that one."
  else
    pass "P7 '$name' is not on the shelf or in this workspace"
  fi
else
  fail "P7 cannot check the name without the CLI"
fi

# ── P8 Docs ──────────────────────────────────────────────────────────────
if [ -n "$site" ] && [ "$job" != "palette" ]; then
  folder="$STUDIO_ROOT/$site"
  if [ "$job" = "starter" ]; then
    [ -f "$folder/AGENTS.md" ] && pass "P8 read ./$site/AGENTS.md before any edit" || fail "P8 ./$site/AGENTS.md is missing: pull the folder again (spideriq site pull)"
  else
    docs=0
    [ -d "$folder/.spideriq/docs" ] && docs="$(ls "$folder/.spideriq/docs"/*.md 2>/dev/null | wc -l | tr -d ' ')"
    if [ -f "$folder/AGENTS.md" ] && [ "$docs" -ge 6 ]; then
      pass "P8 read ./$site/AGENTS.md and its $docs pages in .spideriq/docs/ (also at /__docs) before any edit"
    else
      fail "P8 ./$site/AGENTS.md or its six .spideriq/docs/ pages are missing ($docs found): spideriq dev --site $site --pull"
    fi
  fi
else
  pass "P8 a palette has no folder docs; read the make-palette skill"
fi

echo
if [ "$template_mode" = "no" ]; then
  info "NOTE: template mode (spideriq dev --template, every visitor screen at /__template) comes with the dev-server"
  info "release after 1.2.1; this one does not have it. Until then, open each screen at its own address with the look bar."
fi
if [ "$STUDIO_FAILS" -eq 0 ]; then
  echo "READY"
  exit 0
fi
echo "NOT READY: $STUDIO_FAILS line(s) to fix. No design work starts until this prints READY."
exit 1
