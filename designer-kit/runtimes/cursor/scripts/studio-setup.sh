#!/usr/bin/env bash
# studio-setup.sh — set up this computer for the SpiderPublish designer studio. Once per computer.
#
#   bash scripts/studio-setup.sh
#
# It does the safe steps itself and prints the rest (the two sign-ins need you):
#   S1  Node 18 or newer
#   S2  the @spideriq package registry, and your sign-in to it (npm login)
#   S3  @spideriq/cli and @spideriq/dev-server at the registry's latest version
#   S4  the skill installer (@opvs-ai/skills) at its latest version
#   S5  the three design skills: competitor-web, competitor-app, factory-site-by-section
#   S6  your SpiderIQ sign-in, to the workspace you design in
#
# Run it again after fixing a line: it skips what is already done.
# It never prints a key, a login file or an .npmrc line, and never answers a question for you.
set -u
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/studio-lib.sh"
studio_load_env

echo "SpiderPublish designer studio — setup in $STUDIO_ROOT"
echo

# ── S1 Node ──────────────────────────────────────────────────────────────
if ! have node; then
  fail "S1 Node is not installed."
  info "Install Node 18 or newer (https://nodejs.org, or: brew install node), then run this again."
  exit 1
fi
node_major="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)"
if [ "$node_major" -lt 18 ]; then
  fail "S1 Node $(node --version) is too old: 18 or newer is needed."
  info "Update Node (https://nodejs.org, or: brew upgrade node), then run this again."
  exit 1
fi
pass "S1 Node $(node --version)"

# ── S2 registry + npm login ─────────────────────────────────────────────
reg="$(npm config get @spideriq:registry 2>/dev/null)"
case "$reg" in
  "$STUDIO_REGISTRY"|"$STUDIO_REGISTRY/") pass "S2 the @spideriq packages come from $STUDIO_REGISTRY" ;;
  *)
    npm config set @spideriq:registry "$STUDIO_REGISTRY" >/dev/null 2>&1 \
      && pass "S2 set: the @spideriq packages now come from $STUDIO_REGISTRY" \
      || { fail "S2 could not set the @spideriq registry."; info "Run: npm config set @spideriq:registry $STUDIO_REGISTRY"; exit 1; }
    ;;
esac
if npm whoami --registry "$STUDIO_REGISTRY" >/dev/null 2>&1; then
  pass "S2 signed in to $STUDIO_REGISTRY"
else
  fail "S2 not signed in to $STUDIO_REGISTRY (the dev server is only served to a signed-in person)."
  info "Run: npm login --registry $STUDIO_REGISTRY"
  info "Then run this script again."
  exit 1
fi

# ── S3 CLI + dev server at the registry's latest ────────────────────────
cli_latest="$(latest_of @spideriq/cli)"
dev_latest="$(latest_of @spideriq/dev-server)"
if [ -z "$cli_latest" ] || [ -z "$dev_latest" ]; then
  fail "S3 could not read the latest versions from $STUDIO_REGISTRY."
  info "Check the sign-in above (npm whoami --registry $STUDIO_REGISTRY) and your network."
  exit 1
fi
cli_have="$(installed_of @spideriq/cli)"
dev_have="$(installed_of @spideriq/dev-server)"
if [ "$cli_have" = "$cli_latest" ] && [ "$dev_have" = "$dev_latest" ]; then
  pass "S3 @spideriq/cli $cli_have and @spideriq/dev-server $dev_have (the latest)"
else
  info "S3 installing @spideriq/cli@$cli_latest and @spideriq/dev-server@$dev_latest (you have: cli ${cli_have:-none}, dev-server ${dev_have:-none})"
  if npm install -g "@spideriq/cli@$cli_latest" "@spideriq/dev-server@$dev_latest" --registry "$STUDIO_REGISTRY" >/dev/null 2>"$STUDIO_ROOT/.studio-npm.log"; then
    rm -f "$STUDIO_ROOT/.studio-npm.log"
    pass "S3 installed @spideriq/cli $cli_latest and @spideriq/dev-server $dev_latest"
  else
    fail "S3 the install failed."
    if grep -q EACCES "$STUDIO_ROOT/.studio-npm.log" 2>/dev/null; then
      info "npm may not write to its global folder. Fix it once (no sudo needed):"
      info "  mkdir -p ~/.npm-global && npm config set prefix ~/.npm-global"
      info "  echo 'export PATH=~/.npm-global/bin:\$PATH' >> ~/.zshrc && source ~/.zshrc"
    else
      info "The last lines npm wrote:"
      tail -n 5 "$STUDIO_ROOT/.studio-npm.log" 2>/dev/null | sed 's/^/       /'
    fi
    info "Then run this script again."
    exit 1
  fi
fi
if spideriq dev --help >/dev/null 2>&1; then
  pass "S3 spideriq dev answers"
else
  fail "S3 spideriq dev --help does not answer."
  info "Is the npm global bin folder on your PATH? (npm prefix -g shows it; add <prefix>/bin to PATH)"
  exit 1
fi

# ── S4 the skill installer ──────────────────────────────────────────────
inst_latest="$(latest_of @opvs-ai/skills)"
inst_have="$(installed_of @opvs-ai/skills)"
if [ -n "$inst_have" ] && [ -n "$inst_latest" ] && [ "$inst_have" = "$inst_latest" ]; then
  pass "S4 the skill installer (@opvs-ai/skills $inst_have)"
else
  info "S4 installing the skill installer @opvs-ai/skills@${inst_latest:-latest} (you have: ${inst_have:-none})"
  if npm install -g "@opvs-ai/skills@${inst_latest:-latest}" >/dev/null 2>&1; then
    pass "S4 installed @opvs-ai/skills ${inst_latest:-latest}"
  else
    fail "S4 could not install @opvs-ai/skills."
    info "Run: npm install -g @opvs-ai/skills, then this script again."
    exit 1
  fi
fi

# ── S5 the three design skills ──────────────────────────────────────────
runtime="${STUDIO_SKILL_RUNTIME:-antigravity}"
dir="$(skill_dir_for "$runtime")"
for s in $STUDIO_SKILLS; do
  if [ -f "$dir/$s/SKILL.md" ]; then
    pass "S5 $s is installed ($dir/$s)"
    continue
  fi
  if (cd "$STUDIO_ROOT" && opvs-skills install "$STUDIO_SKILL_VENDOR/$s" --runtime "$runtime" --dest "$STUDIO_ROOT" >/dev/null 2>"$STUDIO_ROOT/.studio-skill.log") \
     && [ -f "$dir/$s/SKILL.md" ]; then
    rm -f "$STUDIO_ROOT/.studio-skill.log"
    pass "S5 installed $s for $runtime ($dir/$s)"
  elif grep -qiE '401|sign in' "$STUDIO_ROOT/.studio-skill.log" 2>/dev/null; then
    rm -f "$STUDIO_ROOT/.studio-skill.log"
    fail "S5 $STUDIO_SKILL_VENDOR/$s needs an OPVS sign-in to download (the skills live on the OPVS marketplace)."
    need_opvs=1
  else
    fail "S5 could not install $STUDIO_SKILL_VENDOR/$s."
    tail -n 3 "$STUDIO_ROOT/.studio-skill.log" 2>/dev/null | sed 's/^/       /'
    rm -f "$STUDIO_ROOT/.studio-skill.log"
    info "Run: opvs-skills install $STUDIO_SKILL_VENDOR/$s --runtime $runtime --dest ."
  fi
done
if [ "${need_opvs:-0}" -eq 1 ]; then
  info "Sign in to OPVS once, then run this script again:"
  have opvs || info "  npm install -g @opvs-ai/cli"
  info "  opvs auth request --email <the email that approves your OPVS sign-in>   (approve the email)"
fi
case "$runtime" in
  antigravity) info "Antigravity and Codex both read $dir: one install serves both." ;;
esac

# ── S6 SpiderIQ sign-in ─────────────────────────────────────────────────
if [ -n "${SPIDERIQ_TOKEN:-}" ]; then
  fail "S6 SPIDERIQ_TOKEN is set in this shell: a leftover key silently wins over your saved sign-in."
  info "Run: unset SPIDERIQ_TOKEN SPIDERIQ_WORKSPACE   (and remove it from ~/.zshrc if it is there)"
fi
ws="${SPIDERIQ_DESIGN_WORKSPACE:-}"
if [ -z "$ws" ]; then
  fail "S6 no design workspace set."
  info "Copy .env.example to .env and set SPIDERIQ_DESIGN_WORKSPACE to the cli_… id you design in."
else
  got="$(signed_in_workspace "$ws")"
  if [ "$got" = "$ws" ]; then
    pass "S6 signed in to the design workspace $ws"
    if [ ! -f "$STUDIO_ROOT/spideriq.json" ]; then
      (cd "$STUDIO_ROOT" && spideriq use "$ws" >/dev/null 2>&1) \
        && pass "S6 this folder is bound to $ws (spideriq.json)" \
        || { fail "S6 could not bind this folder."; info "Run: spideriq use $ws"; }
    fi
  else
    fail "S6 not signed in to $ws."
    info "Run these three, and approve the email in between:"
    info "  unset SPIDERIQ_TOKEN SPIDERIQ_WORKSPACE"
    info "  spideriq auth request --email ${SPIDERIQ_EMAIL:-<your email>} --workspace $ws"
    info "  spideriq use $ws"
    info "A starter (Workflow 3) also needs: --scopes content:read,content:write,content:deploy,site:build,site:publish"
  fi
fi

echo
info "Optional: the VS Code extension SpiderIQ.spideriq-publish (Open VSX) shows the same checks in Problems."
echo
if [ "$STUDIO_FAILS" -eq 0 ]; then
  echo "SETUP DONE. Every session starts with: bash scripts/studio-preflight.sh --job <section|component|template|starter|palette> --site <domain>"
  exit 0
fi
echo "SETUP NOT DONE: $STUDIO_FAILS line(s) above to fix. Fix them, then run this again."
exit 1
