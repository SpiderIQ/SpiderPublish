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
#   bash scripts/studio-preflight.sh --self-test   P5 and P6 refuse every untouched brief template
#                                                  and pass a filled-in one (no CLI, no sign-in)
#
# One FAIL = stop and fix it. No design work starts. Exit 0 READY, 1 not ready.
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/studio-lib.sh"
studio_load_env

# A value still holds a hint from the template when it has a <…> anywhere in it.
has_hint() { printf '%s' "$1" | grep -Eq '<[^>]*>'; }

# A shelf line counts only as: a name, then " — ", " – ", " - ", ": " or " because ",
# then a reason of at least three words, and no <…> left in it.
# "faq-accordion" alone, or a slug that merely holds a dash, does not count.
shelf_line_ok() {
  local v="$1" sep nm="" rs="" found=""
  [ -n "$v" ] || return 1
  has_hint "$v" && return 1
  for sep in ' — ' ' – ' ' - ' ': ' ' because '; do
    case "$v" in
      *"$sep"*) nm="${v%%"$sep"*}"; rs="${v#*"$sep"}"; found=1; break ;;
    esac
  done
  [ -n "$found" ] || return 1
  nm="$(printf '%s' "$nm" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  [ -n "$nm" ] || return 1
  rs="$(printf '%s' "$rs" | sed -e 's/^[[:space:]]*//' -e 's/^[Bb]ecause[[:space:]]*//')"
  [ "$(printf '%s\n' "$rs" | wc -w | tr -d ' ')" -ge 3 ]
}

# P5 + P6 on one brief file. Sets $name (the brief's Name:) for P7.
check_brief() {
  local brief="$1" job="$2" site="$3" line label value empty="" later="" making bsite p5=0 s1 n i v
  name=""
  if [ -z "$brief" ]; then
    fail "P5 no brief: give --brief <file> (copy the brief template from the skill for this job)"
    fail "P6 no brief, so no shelf search to check"
    return
  elif [ ! -f "$brief" ]; then
    fail "P5 brief $brief not found"
    fail "P6 no brief, so no shelf search to check"
    return
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in ''|'#'*|'```'*|'>'*) continue ;; esac
    printf '%s' "$line" | grep -Eq '^[A-Z][A-Za-z /]*[0-9]?:' || continue
    label="${line%%:*}"
    value="$(printf '%s' "${line#*:}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    if [ -z "$value" ] || has_hint "$value"; then
      empty="$empty, $label"
    elif printf '%s' "$value" | grep -Eqi '(^|[^a-z])(later|tbd|todo|\?\?)([^a-z]|$)'; then
      later="$later, $label"
    fi
  done < "$brief"
  value_of() { sed -n "s/^$1:[[:space:]]*//p" "$brief" | head -n1 | sed 's/[[:space:]]*$//'; }
  making="$(value_of Making)"
  name="$(value_of Name)"
  bsite="$(value_of 'Test site')"
  [ -n "$empty" ] && { fail "P5 brief lines not filled in (empty, or a <…> hint left in them): ${empty#, }"; p5=1; }
  [ -n "$later" ] && { fail "P5 brief lines that say 'later': ${later#, }"; p5=1; }
  [ "$making" = "$job" ] || { fail "P5 the brief says 'Making: ${making:-?}', but this is --job $job"; p5=1; }
  [ -n "$name" ] || { fail "P5 the brief has no 'Name:'"; p5=1; }
  if [ -n "$name" ] && ! printf '%s' "$name" | grep -Eq '^[a-z0-9][a-z0-9-]*$'; then
    fail "P5 Name '$name' must be a slug: lower case, digits and dashes"; p5=1
    name=""
  fi
  if [ -n "$site" ] && [ -n "$bsite" ] && [ "$bsite" != "$site" ]; then fail "P5 the brief's test site is $bsite, but --site is $site"; p5=1; fi
  [ "$p5" -eq 0 ] && pass "P5 brief $brief: every line filled in"

  if [ "$job" = "palette" ]; then
    s1="$(value_of 'Shelf 1')"
    if shelf_line_ok "$s1"; then
      pass "P6 closest ready palette named, with why it does not fit: $s1"
    else
      fail "P6 'Shelf 1:' must name the closest ready palette (spideriq templates palettes), then ' — ' and why it does not fit"
    fi
  else
    n=0
    for i in 1 2 3; do
      v="$(value_of "Shelf $i")"
      shelf_line_ok "$v" && n=$((n + 1))
    done
    if [ "$n" -eq 3 ]; then
      pass "P6 the brief names the 3 closest parts on the shelf, each with why it does not fit"
    else
      fail "P6 the brief names $n of 3 shelf parts as '<slug> — <why it does not fit>'. Search first: spideriq marketplace search <words> -t component,site_template"
    fi
  fi
}

# The brief template exactly as a skill prints it: the first ``` block after "## The brief".
brief_template_of() {
  awk '/^## The brief/{f=1; next} f && /^```/{ if (inb) exit; inb=1; next } f && inb' "$1"
}

# Where this folder keeps the make-<job> skill (source tree or any runtime), or empty.
skill_file_for() {
  local j="$1" c
  for c in "$STUDIO_ROOT/make-$j/SKILL.md" \
           "$STUDIO_ROOT/.agents/skills/make-$j/SKILL.md" \
           "$STUDIO_ROOT/.claude/skills/studio/make-$j/SKILL.md" \
           "$STUDIO_ROOT/.cursor/rules/make-$j.mdc"; do
    [ -f "$c" ] && { printf '%s' "$c"; return; }
  done
}

# --self-test: P5 + P6 must FAIL on every brief template as the skills print it,
# and PASS on one filled-in brief per job. Needs no CLI, no network, no sign-in.
self_test() {
  local tmp j f out p5line missed label ok=0 bad=0 skipped=0
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t studio)"
  trap 'rm -rf "$tmp"' EXIT
  echo "Self-test: P5 and P6 on the four brief templates and on one filled-in brief per job"
  for j in section template starter palette; do
    f="$(skill_file_for "$j")"
    if [ -z "$f" ]; then
      echo "SKIP template $j: this folder holds no make-$j skill (Claude Desktop loads none); the runtimes with skills test it"
      skipped=$((skipped + 1)); continue
    fi
    brief_template_of "$f" > "$tmp/template-$j.md"
    if ! [ -s "$tmp/template-$j.md" ]; then
      echo "FAIL template $j: no brief block in ${f#$STUDIO_ROOT/}"; bad=$((bad + 1)); continue
    fi
    out="$( (STUDIO_FAILS=0; check_brief "$tmp/template-$j.md" "$j" "") )"
    # Every line but "Making:" is a hint, so every one must be named as not filled in.
    p5line="$(printf '%s\n' "$out" | grep '^FAIL P5 brief lines not filled in' | sed 's/^[^:]*: /, /')"
    missed=""
    while IFS= read -r label; do
      case "$p5line, " in *", $label, "*) ;; *) missed="$missed, $label" ;; esac
    done <<LABELS
$(sed -n 's/^\([A-Z][A-Za-z /]*[0-9]\{0,1\}\):.*/\1/p' "$tmp/template-$j.md" | grep -v '^Making$')
LABELS
    if [ -n "$p5line" ] && [ -z "$missed" ] && printf '%s\n' "$out" | grep -q '^FAIL P6'; then
      echo "PASS template $j (untouched, from ${f#$STUDIO_ROOT/}) is refused on P5 (every hint line) and P6"; ok=$((ok + 1))
    else
      echo "FAIL template $j (untouched) not refused as it should be${missed:+ (hint lines that pass P5:${missed#,})}"
      printf '%s\n' "$out" | grep -E '^(FAIL|PASS) P[56]' | sed 's/^/       /'; bad=$((bad + 1))
    fi
  done

  cat > "$tmp/filled-section.md" <<'BRIEF'
Making:        section
Name:          pricing-three-cards
Job:           the visitor sees three plans side by side and knows what to do next
For whom:      a visitor comparing plans at a small software company
Learn from:    two competitor pricing pages, their plan sections
Take:          the middle plan stands out, one line of fine print under each price
Avoid:         a table wider than a phone, ten lines of features per plan
Must hold:     title, text, three plans each with name, price, five features and a button
Test site:     my-tests.example.com
Shelf 1:       pricing-table — a table, it does not fit on a phone
Shelf 2:       plans-compare because it only holds two plans side by side
Shelf 3:       cta-banner: one button only, no prices at all
BRIEF
  cat > "$tmp/filled-template.md" <<'BRIEF'
Making:        template
Name:          clinic-calm
Job:           a patient finds a free time and books it in under a minute
For whom:      patients of a small health clinic
Learn from:    two clinic sites, their home and booking pages
Take:          the booking button on every screen, short opening hours near the top
Avoid:         long welcome text before anything useful
Pages:         home, about, services, contact, blog, sign-in
Test site:     my-tests.example.com
Shelf 1:       studio-bold — loud colours and big type, wrong for a clinic
Shelf 2:       shop-classic — built around a product grid, there are no products here
Shelf 3:       agency-dark - dark first and full of portfolio pictures
BRIEF
  cat > "$tmp/filled-starter.md" <<'BRIEF'
Making:        starter
Name:          dog-groomer-calm
Job:           a dog owner books a grooming slot and sees the prices first
For whom:      a booking startup, its dog groomers, and their customers
Niche:         dog groomers
Startup:       groomly
From:          clinic-calm
Palette:       Playful
Learn from:    three groomer sites, their price and booking pages
Test site:     dog-groomer-calm
Shelf 1:       salon-basic — made for hair salons, no pet details at all
Shelf 2:       clinic-calm — the right calm, but the words are about patients
Shelf 3:       shop-classic — a shop, the groomers sell no products here
BRIEF
  cat > "$tmp/filled-palette.md" <<'BRIEF'
Making:        palette
Name:          harbour
Job:           calm and trustworthy, like a quiet harbour in the morning
For whom:      small sailing and boat-hire businesses
Main colour:   #1f6f8b
Test site:     my-tests.example.com
Shelf 1:       Enterprise — the right calm, but its blue is too grey for water
BRIEF
  for j in section template starter palette; do
    out="$( (STUDIO_FAILS=0; check_brief "$tmp/filled-$j.md" "$j" "") )"
    if printf '%s\n' "$out" | grep -q '^FAIL P[56]'; then
      echo "FAIL filled-in $j brief was refused:"; printf '%s\n' "$out" | sed 's/^/       /'; bad=$((bad + 1))
    else
      echo "PASS filled-in $j brief passes P5 and P6"; ok=$((ok + 1))
    fi
  done

  # Near misses the review measured: a bare shelf slug; a slug that merely holds a dash; a hint left mid-line.
  sed 's/^Shelf 1:.*/Shelf 1:       faq-accordion/' "$tmp/filled-section.md" > "$tmp/miss-bare.md"
  sed 's/^Shelf 2:.*/Shelf 2:       plans-compare-two/' "$tmp/filled-section.md" > "$tmp/miss-dash.md"
  sed 's/^Job:.*/Job:           the visitor sees <what> and picks one/' "$tmp/filled-section.md" > "$tmp/miss-hint.md"
  sed 's/^Shelf 3:.*/Shelf 3:       cta-banner — too small/' "$tmp/filled-section.md" > "$tmp/miss-short.md"
  sed 's/^Avoid:.*/Avoid:         TBD/' "$tmp/filled-section.md" > "$tmp/miss-later.md"
  for m in "bare:P6:a shelf line with only a slug" "dash:P6:a slug that merely holds a dash" \
           "hint:P5:a <…> hint left inside a line" "short:P6:a reason of two words" \
           "later:P5:a line that says TBD"; do
    j="${m%%:*}"; rest="${m#*:}"; want="${rest%%:*}"; what="${rest#*:}"
    out="$( (STUDIO_FAILS=0; check_brief "$tmp/miss-$j.md" section "") )"
    if printf '%s\n' "$out" | grep -q "^FAIL $want"; then
      echo "PASS near miss refused on $want: $what"; ok=$((ok + 1))
    else
      echo "FAIL near miss NOT refused on $want: $what"; printf '%s\n' "$out" | sed 's/^/       /'; bad=$((bad + 1))
    fi
  done

  echo
  if [ "$bad" -eq 0 ]; then echo "SELF-TEST OK: $ok of $ok as expected${skipped:+, $skipped skipped}" | sed 's/, 0 skipped$//'; exit 0; fi
  echo "SELF-TEST FAILED: $bad of $((ok + bad)) not as expected"; exit 1
}

job="" site="${SPIDERIQ_TEST_SITE:-}" brief="" port=4321
while [ $# -gt 0 ]; do
  case "$1" in
    --job) job="${2:-}"; shift 2 ;;
    --site) site="${2:-}"; shift 2 ;;
    --brief) brief="${2:-}"; shift 2 ;;
    --port) port="${2:-4321}"; shift 2 ;;
    --self-test) self_test ;;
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
  dev_server_latest "${SPIDERIQ_DESIGN_WORKSPACE:-}"
  dev_floor="$DEV_LATEST"
  rm -f "$STUDIO_ROOT/.studio-dev.log"
  if [ -z "$cli_floor" ]; then
    fail "P1 cannot read the latest @spideriq/cli from $STUDIO_REGISTRY (your network?)"; p1=1
  elif [ "$DEV_CHECK_RC" != 0 ] && [ "$DEV_CHECK_RC" != 3 ]; then
    fail "P1 cannot read the dev server's latest version with your SpiderIQ key (it needs the dev:server scope). Run scripts/studio-setup.sh"; p1=1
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
check_brief "$brief" "$job" "$site"

# ── P7 No clash ──────────────────────────────────────────────────────────
if [ -z "$name" ]; then
  fail "P7 no name to check (the brief's 'Name:')"
elif [ "$job" = "palette" ] || [ "$job" = "starter" ]; then
  if [ "$job" = "palette" ] && have spideriq && (cd "$STUDIO_ROOT" && spideriq templates palettes 2>/dev/null) | grep -Eqi "\"name\": *\"$name\""; then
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
