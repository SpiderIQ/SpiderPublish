#!/usr/bin/env bash
# studio-check.sh — check one section or component before you show it or hand it in.
#
#   bash scripts/studio-check.sh <site>/components/<slug>
#   bash scripts/studio-check.sh <site>/components/<slug> --receipt <records>.json [--phase review|build|release|closeout]
#
#   1 Colour     the shelf's own colour rule on style.css (and each layout's style.css):
#                0 fixed colours, 0 invented names. The shelf refuses a part that fails this.
#   2 Scripts    script.js reaches its own markup through `root`, never `document` (each hit is listed
#                to look at: a page-level target such as window scroll is allowed)
#   3 Warnings   the dev server draws /__component/<slug>, then /__warnings answers {"warnings":[]}
#   4 Records    factory-site-by-section's verify-section.py on the section's records file (--receipt)
#   5 Pictures   the picture grid to look at: 1280 / 820 / 390 x light / dark x long words x fewest / most items
#
# Exit 0 = every machine check passed; 1 = a check failed; 2 = cannot check.
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/studio-lib.sh"
studio_load_env

target="" receipt="" phase="review" port=4321
while [ $# -gt 0 ]; do
  case "$1" in
    --receipt) receipt="${2:-}"; shift 2 ;;
    --phase) phase="${2:-review}"; shift 2 ;;
    --port) port="${2:-4321}"; shift 2 ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    -*) echo "unknown option: $1 (see --help)"; exit 2 ;;
    *) target="$1"; shift ;;
  esac
done
[ -n "$target" ] || { echo "Give the component folder: <site>/components/<slug>"; exit 2; }
[ -d "$target" ] || { echo "CANNOT $target is not a folder"; exit 2; }
target="$(cd "$target" && pwd)"
slug="$(basename "$target")"
[ -f "$target/template.liquid" ] || { echo "CANNOT $target has no template.liquid: is this a component folder?"; exit 2; }

echo "Check: $slug ($target)"
echo

# ── 1 Colour ─────────────────────────────────────────────────────────────
if have python3; then
  if python3 "$STUDIO_SCRIPTS/colour_check.py" "$target"; then :; else
    rc=$?
    [ "$rc" -eq 2 ] && fail "1 colour: cannot check (no style.css?)" || STUDIO_FAILS=$((STUDIO_FAILS + 1))
  fi
else
  fail "1 colour: python3 is needed (macOS: xcode-select --install)"
fi

# ── 2 Scripts ────────────────────────────────────────────────────────────
js_files=""
[ -f "$target/script.js" ] && js_files="$target/script.js"
for f in "$target"/layouts/*/script.js; do [ -f "$f" ] && js_files="$js_files $f"; done
if [ -z "$js_files" ]; then
  pass "2 scripts: none (nothing to check)"
else
  hits="$(grep -nE 'document\.(querySelector(All)?|getElementById|getElementsBy[A-Za-z]+)\(' $js_files 2>/dev/null)"
  if [ -z "$hits" ]; then
    pass "2 scripts: every lookup goes through root"
  else
    printf 'LOOK 2 scripts: these look at the whole page. Your own markup is inside the part: use root.querySelector.\n'
    printf '%s\n' "$hits" | sed "s#^$target/#       #"
    info "Keep one only if it is a page target on purpose (a data-target outside the part), and say so in a comment."
  fi
fi

# ── 3 Warnings ───────────────────────────────────────────────────────────
base="http://127.0.0.1:$port"
code="$(curl -s -o /dev/null -m 20 -w '%{http_code}' "$base/__component/$slug" 2>/dev/null)"
if [ -z "$code" ] || [ "$code" = "000" ]; then
  fail "3 warnings: the dev server is not running on 127.0.0.1:$port. Start it: spideriq dev --site <domain>"
elif [ "$code" != "200" ]; then
  fail "3 warnings: $base/__component/$slug answered $code (is the folder inside the site the dev server serves?)"
else
  w="$(curl -s -m 10 "$base/__warnings" 2>/dev/null)"
  if printf '%s' "$w" | tr -d ' \n' | grep -q '^{"warnings":\[\]}$'; then
    pass "3 warnings: /__component/$slug drawn, /__warnings is empty"
  else
    fail "3 warnings: /__warnings is not empty:"
    printf '%s\n' "$w" | head -c 2000 | sed 's/^/       /'
    echo
    info "Each rule and its fix: $base/__docs/warnings.md"
  fi
fi

# ── 4 Records ────────────────────────────────────────────────────────────
vs=""
for d in "$STUDIO_ROOT/.agents/skills" "$STUDIO_ROOT/.claude/skills" "$STUDIO_ROOT/.windsurf/skills"; do
  [ -f "$d/factory-site-by-section/scripts/verify-section.py" ] && { vs="$d/factory-site-by-section/scripts/verify-section.py"; break; }
done
records_done=""
if [ -z "$receipt" ]; then
  skip "4 records: no --receipt given. Before you hand it in, run this again with the section's records file."
elif [ -z "$vs" ]; then
  fail "4 records: verify-section.py not found (factory-site-by-section is not installed). Run scripts/studio-setup.sh"
elif python3 "$vs" "$receipt" --phase "$phase"; then
  pass "4 records: verify-section.py --phase $phase"
  records_done="yes"
else
  fail "4 records: verify-section.py --phase $phase found faults (listed above)"
fi

# ── 5 Pictures ───────────────────────────────────────────────────────────
echo
echo "5 pictures — look at every box (the look bar sets palette, mode and device):"
for mode in light dark; do
  for dev in computer:desktop tablet:tablet phone:phone; do
    label="${dev%%:*}"; d="${dev#*:}"
    q="__palette=modern&__mode=$mode"
    [ "$d" = "desktop" ] || q="$q&__device=$d"
    printf '  [ ] %-5s %-8s %s/__component/%s?%s\n' "$mode" "$label" "$base" "$slug" "$q"
  done
done
echo "  [ ] very long words      computer, tablet, phone: set the longest real words in props.json, look again"
echo "  [ ] fewest and most items computer, tablet, phone: the smallest and the largest list in props.json"
echo "  Also try the other palettes (minimal, enterprise, playful, mono): nothing may keep its old colour."

echo
if [ "$STUDIO_FAILS" -eq 0 ]; then
  if [ -n "$records_done" ]; then
    echo "PASS — every machine check passed. Look at the pictures, then show them beside the reference."
  else
    echo "PASS — the machine checks passed (records not checked yet: add --receipt before you hand it in)."
  fi
  exit 0
fi
echo "FAIL — $STUDIO_FAILS check(s) failed. Fix them and run this again."
exit 1
