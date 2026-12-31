#!/usr/bin/env -S npx tsx
/**
 * SpiderPublish Starter Kit build pipeline.
 *
 * Reads canonical content from ./shared and ./manifest.json, emits per-runtime
 * trees under ./runtimes/{claude-code,antigravity,cursor,claude-desktop,codex}.
 *
 * Run with: npm run build
 *
 * Idempotent: wipes & rebuilds runtimes/. Commit the output — degit pulls it.
 */
import * as fs from "node:fs";
import * as path from "node:path";
import { fileURLToPath } from "node:url";
import { z } from "zod";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, "..");
const shared = path.join(root, "shared");
const runtimesDir = path.join(root, "runtimes");

// ── Schemas ─────────────────────────────────────────────────────────────────

const RuntimeSchema = z.object({
  id: z.enum(["claude-code", "antigravity", "cursor", "claude-desktop", "codex"]),
  label: z.string(),
  root: z.string(),
  supports: z.array(z.string()),
  main_doc: z.string(),
  skill_path: z.string().nullable(),
  skill_format: z.enum(["claude-skill", "antigravity-ki", "cursor-rule", "agents-skill"]).nullable(),
  // A runtime that reads a second layout too. Antigravity reads `.agents/skills/` (its documented
  // skill folder, the same one Codex reads) besides the older Knowledge Items.
  extra_skill_formats: z.array(z.enum(["agents-skill"])).optional(),
});

const SkillSchema = z.object({
  id: z.string().regex(/^[a-z0-9-]+$/),
  kind: z.enum(["recipe", "core", "guide", "studio"]),
  ki_index: z.number().int().positive(),
  title: z.string().min(1),
  summary: z.string().min(40),
  multi_artifact: z.boolean().optional(),
});

const ManifestSchema = z.object({
  version: z.string(),
  description: z.string(),
  // Stamped onto every emitted artifact. MUST be a fixed date, never a build
  // clock: runtimes/ is committed and `build:check` compares it byte-for-byte
  // against a fresh build, so any wall-clock value makes the gate unpassable.
  // Bump it in the same commit that changes shared/.
  updated_at: z.string().regex(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$/),
  runtimes: z.array(RuntimeSchema).length(5),
  skills: z.array(SkillSchema).min(1),
});

type Skill = z.infer<typeof SkillSchema>;
type Runtime = z.infer<typeof RuntimeSchema>;

// ── Helpers ─────────────────────────────────────────────────────────────────

const log = (msg: string) => process.stdout.write(`${msg}\n`);

// shared/ folder per kind. "studio" = the designer studio (shared/studio/<id>/SKILL.md).
const sharedSub = (s: Skill): string =>
  s.kind === "recipe" ? "recipes" : s.kind === "core" ? "core-skills" : s.kind === "studio" ? "studio" : "guides";

const skillSourceDir = (s: Skill): string => path.join(shared, sharedSub(s), s.id);

const readMaybe = (p: string): string | null =>
  fs.existsSync(p) ? fs.readFileSync(p, "utf8") : null;

const writeFile = (p: string, contents: string): void => {
  fs.mkdirSync(path.dirname(p), { recursive: true });
  fs.writeFileSync(p, contents);
};

const copyDir = (from: string, to: string): void => {
  if (!fs.existsSync(from)) return;
  fs.mkdirSync(to, { recursive: true });
  for (const entry of fs.readdirSync(from, { withFileTypes: true })) {
    const a = path.join(from, entry.name);
    const b = path.join(to, entry.name);
    if (entry.isDirectory()) copyDir(a, b);
    else if (entry.isFile()) fs.copyFileSync(a, b);
  }
};

const copyFile = (from: string, to: string): void => {
  if (!fs.existsSync(from)) return;
  fs.mkdirSync(path.dirname(to), { recursive: true });
  fs.copyFileSync(from, to);
};

const skillBody = (s: Skill): string => {
  const dir = skillSourceDir(s);
  if (s.kind === "guide") {
    // guides live as antigravity-shape KIs: artifacts/*.md + metadata.json
    const artifactsDir = path.join(dir, "artifacts");
    if (!fs.existsSync(artifactsDir)) throw new Error(`Missing artifacts/ for guide ${s.id}`);
    const files = fs.readdirSync(artifactsDir).filter(f => f.endsWith(".md")).sort();
    if (files.length === 0) throw new Error(`No artifacts/*.md for guide ${s.id}`);
    return files
      .map(f => {
        const body = fs.readFileSync(path.join(artifactsDir, f), "utf8");
        return files.length > 1 ? `<!-- artifact: ${f} -->\n\n${body}` : body;
      })
      .join("\n\n---\n\n");
  }
  // recipes + core: SKILL.md is canonical
  const skillMd = readMaybe(path.join(dir, "SKILL.md"));
  if (!skillMd) throw new Error(`Missing SKILL.md for ${s.kind}/${s.id}`);
  return skillMd;
};

// ── Per-runtime emitters ────────────────────────────────────────────────────

const claudeSub = (s: Skill): string =>
  s.kind === "recipe" ? "recipes" : s.kind === "core" ? "core" : s.kind === "studio" ? "studio" : "guides";

const emitClaudeSkill = (rt: Runtime, s: Skill): void => {
  const subdir = claudeSub(s);
  const dest = path.join(runtimesDir, rt.id.replace("claude-code", "claude-code"), ".claude", "skills", subdir, s.id, "SKILL.md");
  const frontmatter = [
    "---",
    `name: ${s.id}`,
    `description: ${JSON.stringify(s.summary)}`,
    "---",
    "",
  ].join("\n");
  writeFile(dest, frontmatter + skillBody(s));
  // copy schema.yaml + impl.ts if present
  const src = skillSourceDir(s);
  for (const aux of ["schema.yaml", "impl.ts", "shell.md"]) {
    const from = path.join(src, aux);
    if (fs.existsSync(from)) copyFile(from, path.join(path.dirname(dest), aux));
  }
};

const emitAntigravityKi = (rt: Runtime, s: Skill, updatedAt: string): void => {
  const idx = String(s.ki_index).padStart(2, "0");
  const kiDir = path.join(runtimesDir, rt.id, "knowledge-items", `${idx}-spideriq-${s.id}`);
  // metadata.json
  const meta = {
    title: s.title,
    summary: s.summary,
    createdAt: "2026-05-08T00:00:00Z",
    updatedAt,
    references: [
      `shared/${sharedSub(s)}/${s.id}/`,
    ],
  };
  writeFile(path.join(kiDir, "metadata.json"), JSON.stringify(meta, null, 2) + "\n");
  // artifacts/
  if (s.kind === "guide") {
    // preserve original multi-file artifact structure
    const fromArtifacts = path.join(skillSourceDir(s), "artifacts");
    copyDir(fromArtifacts, path.join(kiDir, "artifacts"));
  } else {
    writeFile(path.join(kiDir, "artifacts", "workflow.md"), skillBody(s));
  }
};

const emitCursorRule = (rt: Runtime, s: Skill): void => {
  const dest = path.join(runtimesDir, rt.id, ".cursor", "rules", `${s.id}.mdc`);
  // Cursor MDC rules: short YAML frontmatter + body
  const frontmatter = [
    "---",
    `description: ${JSON.stringify(s.summary)}`,
    "alwaysApply: false",
    "---",
    "",
  ].join("\n");
  writeFile(dest, frontmatter + skillBody(s));
};

// `.agents/skills/<id>/SKILL.md` — the folder Codex reads (learn.chatgpt.com/docs/build-skills) and
// Antigravity reads (antigravity.google/docs/skills). Both need `name` and `description` frontmatter.
const emitAgentsSkill = (rt: Runtime, s: Skill): void => {
  const dest = path.join(runtimesDir, rt.id, ".agents", "skills", s.id, "SKILL.md");
  const frontmatter = [
    "---",
    `name: ${s.id}`,
    `description: ${JSON.stringify(s.summary)}`,
    "---",
    "",
  ].join("\n");
  writeFile(dest, frontmatter + skillBody(s));
  const src = skillSourceDir(s);
  for (const aux of ["schema.yaml", "impl.ts", "shell.md"]) {
    const from = path.join(src, aux);
    if (fs.existsSync(from)) copyFile(from, path.join(path.dirname(dest), aux));
  }
};

// ── Top-level doc emission ──────────────────────────────────────────────────

const buildClaudeMainDoc = (manifest: z.infer<typeof ManifestSchema>): string => {
  const intro = `# SpiderPublish — Claude Code Context

> **Built from canonical sources in [shared/](../../shared/).** Edit shared content there, run \`npm run build\` to regenerate.

This file binds your Claude Code session to the SpiderPublish content platform: the safety contract, the tool catalog, and pointers to skills you can pull in by name.

`;
  const binding = readMaybe(path.join(shared, "content", "claude-binding.md")) ?? "";
  const catalog = readMaybe(path.join(shared, "content", "agents-catalog.md")) ?? "";
  const skillIndex = renderSkillIndex(manifest.skills, "claude-code");
  return [intro, binding.trim(), "\n\n---\n\n", catalog.trim(), "\n\n---\n\n", skillIndex].join("");
};

const buildAntigravityMainDoc = (manifest: z.infer<typeof ManifestSchema>): string => {
  const intro = `# SpiderPublish — Antigravity AGENTS.md

> **Built from canonical sources in [shared/](../../shared/).** Edit shared content there, run \`npm run build\` to regenerate.

This kit ships **${manifest.skills.length} pre-built Knowledge Items** under [knowledge-items/](./knowledge-items/) covering capability discovery, page creation, marketplace search, deploy, personalized landing, booking, scroll-sequence, GEO readability, MCP package picking, CLI reference, and IDE extension setup. Install with \`bash install-knowledge-items.sh\`.

The same ${manifest.skills.length} skills are also in [.agents/skills/](./.agents/skills/), the folder Antigravity's own docs name for workspace skills (antigravity.google/docs/skills); it loads them from the folder you open, with no install step.

**Making sections, components, templates or palettes?** Read [STUDIO.md](./STUDIO.md): the designer studio, with its setup, preflight and check scripts under [scripts/](./scripts/).

`;
  const catalog = readMaybe(path.join(shared, "content", "agents-catalog.md")) ?? "";
  const skillIndex = renderSkillIndex(manifest.skills, "antigravity");
  return [intro, catalog.trim(), "\n\n---\n\n", skillIndex].join("");
};

const buildCursorMainDoc = (manifest: z.infer<typeof ManifestSchema>): string => {
  const intro = `# SpiderPublish — Cursor AGENTS.md

> **Built from canonical sources in [shared/](../../shared/).** Edit shared content there, run \`npm run build\` to regenerate.

Cursor reads this file plus per-skill rules under \`.cursor/rules/*.mdc\`. Each rule is loaded on demand based on its description match.

`;
  const catalog = readMaybe(path.join(shared, "content", "agents-catalog.md")) ?? "";
  const skillIndex = renderSkillIndex(manifest.skills, "cursor");
  return [intro, catalog.trim(), "\n\n---\n\n", skillIndex].join("");
};

// Codex reads AGENTS.md on every turn and stops at 32 KiB by default (project_doc_max_bytes), so
// this file stays short: the full tool catalog is CATALOG.md, read when needed.
const buildCodexMainDoc = (manifest: z.infer<typeof ManifestSchema>): string => {
  const intro = `# SpiderPublish — Codex AGENTS.md

> **Built from canonical sources in [shared/](../../shared/).** Edit shared content there, run \`npm run build\` to regenerate.

Codex reads this file and the skills under [.agents/skills/](./.agents/skills/) (each \`.agents/skills/<name>/SKILL.md\`, loaded by name or when the task matches its description). Antigravity reads the same two, so this folder works for both.

**Making sections, components, templates or palettes?** Read [STUDIO.md](./STUDIO.md) first: the designer studio. Set up once with \`bash scripts/studio-setup.sh\`; start every session with \`bash scripts/studio-preflight.sh\`; check every part with \`bash scripts/studio-check.sh\`.

**Driving SpiderPublish:** the full tool catalog, with the payload of every tool, is [CATALOG.md](./CATALOG.md). Read it before you change a site's content. The safety rules in short:

- Every write is two steps: a \`dry_run\` first, then the \`confirm_token\` it gives. Never pass \`--yes\`, \`-y\` or \`--force\` to a \`spideriq\` command.
- Never print, save or paste a key. A leftover \`SPIDERIQ_TOKEN\` in the shell wins over the saved sign-in: \`unset SPIDERIQ_TOKEN SPIDERIQ_WORKSPACE\`.
- Bind the folder to one workspace (\`spideriq use <cli_id>\` writes \`spideriq.json\`). Only a person publishes.

`;
  const skillIndex = renderSkillIndex(manifest.skills, "codex");
  return [intro, skillIndex].join("");
};

const buildClaudeDesktopReadme = (manifest: z.infer<typeof ManifestSchema>): string => {
  return `# SpiderPublish on Claude Desktop

Claude Desktop has no auto-bootstrap (no MCP discovery from a folder, no skill loading). Setup is manual.

## 1. Add MCP server

Edit \`~/Library/Application Support/Claude/claude_desktop_config.json\` (macOS) or the Windows equivalent:

\`\`\`json
{
  "mcpServers": {
    "spideriq-publish": {
      "command": "npx",
      "args": ["-y", "@spideriq/mcp-publish@latest"],
      "env": {
        "SPIDERIQ_TOKEN": "<your-PAT>",
        "SPIDERIQ_API_URL": "https://spideriq.ai"
      }
    }
  }
}
\`\`\`

Then restart Claude Desktop.

## 2. Authenticate + bind project

In a terminal:

\`\`\`bash
npx @spideriq/cli auth request --email admin@company.com
# wait for approval, then in your project root:
npx @spideriq/cli use <project>   # writes ./spideriq.json
\`\`\`

## 3. Reference docs in your prompts

Claude Desktop has no skill auto-loading, so paste relevant context manually:

- [shared/content/claude-binding.md](../../shared/content/claude-binding.md) — Phase 11+12 safety contract
- [shared/content/agents-catalog.md](../../shared/content/agents-catalog.md) — full tool catalog with payload schemas

For task-specific recipes, paste the relevant skill body from [shared/recipes/](../../shared/recipes/):

${manifest.skills.filter(s => s.kind === "recipe").map(s => `- **${s.title}** — \`shared/recipes/${s.id}/SKILL.md\``).join("\n")}

Making sections, components, templates or palettes: [STUDIO.md](./STUDIO.md), the designer studio, and its skills:

${manifest.skills.filter(s => s.kind === "studio").map(s => `- **${s.title}** — \`shared/studio/${s.id}/SKILL.md\``).join("\n")}

## 4. Optional: build via the CLI

If you prefer terminal-only, [@spideriq/cli](../../shared/guides/cli-quick-reference/) has the same primitives as MCP without an IDE:

\`\`\`bash
npx @spideriq/cli content list-pages --format yaml
npx @spideriq/cli content publish-page --page-id abc-123 --dry-run
\`\`\`
`;
};

const renderSkillIndex = (skills: Skill[], runtimeId: string): string => {
  const groups: Record<string, Skill[]> = { studio: [], recipe: [], core: [], guide: [] };
  for (const s of skills) groups[s.kind].push(s);
  const skillPath = (s: Skill) => {
    if (runtimeId === "claude-code") {
      return `.claude/skills/${claudeSub(s)}/${s.id}/SKILL.md`;
    }
    if (runtimeId === "codex") {
      return `.agents/skills/${s.id}/SKILL.md`;
    }
    if (runtimeId === "antigravity") {
      return `knowledge-items/${String(s.ki_index).padStart(2, "0")}-spideriq-${s.id}/`;
    }
    if (runtimeId === "cursor") {
      return `.cursor/rules/${s.id}.mdc`;
    }
    return `shared/${sharedSub(s)}/${s.id}/`;
  };
  const renderGroup = (label: string, items: Skill[]) =>
    items.length === 0
      ? ""
      : [
          `### ${label}`,
          "",
          ...items.map(s => `- [${s.title}](${skillPath(s)}) — ${s.summary.split(".")[0]}.`),
          "",
        ].join("\n");
  return [
    "## Skills bundled with this kit",
    "",
    renderGroup("Designer studio (make sections, components, templates, palettes — see STUDIO.md)", groups.studio),
    renderGroup("Recipes (multi-step workflows)", groups.recipe),
    renderGroup("Core MCP-namespace skills", groups.core),
    renderGroup("Guides (onboarding + decision aids)", groups.guide),
  ].join("\n");
};

// ── Asset copy (shared → each runtime) ──────────────────────────────────────

const copySharedAssets = (rt: Runtime): void => {
  const dest = path.join(runtimesDir, rt.id);
  copyDir(path.join(shared, "components"), path.join(dest, "components"));
  copyDir(path.join(shared, "examples"), path.join(dest, "examples"));
  copyDir(path.join(shared, "templates"), path.join(dest, "templates"));
  copyFile(path.join(shared, "content", "mcp-config.json"), path.join(dest, ".mcp.json"));
  copyFile(path.join(shared, "content", "spideriq.json.example"), path.join(dest, "spideriq.json.example"));
  copyFile(path.join(shared, "content", "llms-index.txt"), path.join(dest, "llms.txt"));
  // top-level concept docs as monoliths (preserve canonical UPPERCASE filenames)
  const docMap: Record<string, string> = {
    "capabilities.md": "CAPABILITIES.md",
    "surfaces.md": "SURFACES.md",
    "geo.md": "GEO.md",
    "merge-tags.md": "MERGE-TAGS.md",
    "learnings.md": "LEARNINGS.md",
  };
  for (const [src, out] of Object.entries(docMap)) {
    copyFile(path.join(shared, "content", src), path.join(dest, out));
  }
  copyStudio(dest);
};

// The designer studio: its map, its settings template, a briefs folder and its scripts, in every runtime.
const copyStudio = (dest: string): void => {
  const studio = path.join(shared, "studio");
  copyFile(path.join(studio, "README.md"), path.join(dest, "STUDIO.md"));
  copyFile(path.join(studio, "env.example"), path.join(dest, ".env.example"));
  copyFile(path.join(studio, "briefs", "README.md"), path.join(dest, "briefs", "README.md"));
  const scripts = path.join(studio, "scripts");
  if (!fs.existsSync(scripts)) return;
  for (const f of fs.readdirSync(scripts).sort()) {
    const from = path.join(scripts, f);
    if (!fs.statSync(from).isFile() || f.startsWith(".") || f.endsWith(".pyc")) continue;
    const to = path.join(dest, "scripts", f);
    copyFile(from, to);
    // studio-lib.sh is sourced and the fixtures are data; everything else runs.
    fs.chmodSync(to, f.endsWith(".json") || f === "studio-lib.sh" ? 0o644 : 0o755);
  }
};

const writeAntigravityInstaller = (): void => {
  const script = `#!/usr/bin/env bash
# Install SpiderPublish Antigravity Knowledge Items into ~/.gemini/antigravity/knowledge/
set -euo pipefail
HERE="$(cd "$(dirname "\${BASH_SOURCE[0]}")" && pwd)"
DEST="\${HOME}/.gemini/antigravity/knowledge"
mkdir -p "$DEST"
echo "Installing KIs from $HERE/knowledge-items → $DEST"
for ki in "$HERE"/knowledge-items/*/; do
  name="$(basename "$ki")"
  rm -rf "$DEST/$name"
  cp -r "$ki" "$DEST/$name"
  echo "  ✓ $name"
done
echo
echo "Installed $(ls -1 "$DEST" | wc -l) Knowledge Items. Restart Antigravity to pick them up."
`;
  const dest = path.join(runtimesDir, "antigravity", "install-knowledge-items.sh");
  writeFile(dest, script);
  fs.chmodSync(dest, 0o755);
};

const writeCursorRulesIndex = (): void => {
  const dest = path.join(runtimesDir, "cursor", ".cursor", "rules", "_index.mdc");
  const body = `---
description: "SpiderPublish starter kit — root rule. Always-apply: true. Pulls in per-skill rules on demand based on user intent."
alwaysApply: true
---

This project uses SpiderPublish (SpiderIQ's content platform). Read [AGENTS.md](../../AGENTS.md) for the tool catalog and the Phase 11+12 multi-tenant safety contract before mutating any tenant content.

When the user's intent matches one of the per-skill rules in this directory, that rule auto-loads. Recipes (multi-step workflows) are under \`recipe-*.mdc\`, core MCP namespaces under \`core-*.mdc\`, and onboarding/decision guides under \`guide-*.mdc\`.
`;
  writeFile(dest, body);
};

// ── Main ────────────────────────────────────────────────────────────────────

const main = (): void => {
  // Load + validate manifest
  const manifestPath = path.join(root, "manifest.json");
  const raw = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
  const manifest = ManifestSchema.parse(raw);
  log(`✓ manifest.json — ${manifest.skills.length} skills, ${manifest.runtimes.length} runtimes`);

  // Validate ki_index uniqueness
  const seen = new Set<number>();
  for (const s of manifest.skills) {
    if (seen.has(s.ki_index)) throw new Error(`Duplicate ki_index ${s.ki_index} for skill ${s.id}`);
    seen.add(s.ki_index);
    // verify source dir exists
    if (!fs.existsSync(skillSourceDir(s))) throw new Error(`Missing source dir for ${s.kind}/${s.id}: ${skillSourceDir(s)}`);
  }

  // Wipe runtimes/
  if (fs.existsSync(runtimesDir)) fs.rmSync(runtimesDir, { recursive: true });
  fs.mkdirSync(runtimesDir, { recursive: true });

  // Emit
  for (const rt of manifest.runtimes) {
    log(`\n→ ${rt.id}`);
    copySharedAssets(rt);

    let mainDoc: string;
    if (rt.id === "claude-code") mainDoc = buildClaudeMainDoc(manifest);
    else if (rt.id === "antigravity") mainDoc = buildAntigravityMainDoc(manifest);
    else if (rt.id === "cursor") mainDoc = buildCursorMainDoc(manifest);
    else if (rt.id === "codex") mainDoc = buildCodexMainDoc(manifest);
    else mainDoc = buildClaudeDesktopReadme(manifest);
    writeFile(path.join(runtimesDir, rt.id, rt.main_doc), mainDoc);

    if (rt.skill_format === "claude-skill") {
      for (const s of manifest.skills) emitClaudeSkill(rt, s);
      log(`  ✓ ${manifest.skills.length} skills as .claude/skills/`);
    } else if (rt.skill_format === "antigravity-ki") {
      for (const s of manifest.skills) emitAntigravityKi(rt, s, manifest.updated_at);
      writeAntigravityInstaller();
      log(`  ✓ ${manifest.skills.length} Knowledge Items + install-knowledge-items.sh`);
    } else if (rt.skill_format === "cursor-rule") {
      for (const s of manifest.skills) emitCursorRule(rt, s);
      writeCursorRulesIndex();
      log(`  ✓ ${manifest.skills.length} cursor rules + _index.mdc`);
    } else if (rt.skill_format === "agents-skill") {
      for (const s of manifest.skills) emitAgentsSkill(rt, s);
      log(`  ✓ ${manifest.skills.length} skills as .agents/skills/`);
    } else {
      log(`  ✓ ${rt.main_doc} (skills referenced inline; no skill files emitted)`);
    }
    for (const extra of rt.extra_skill_formats ?? []) {
      if (extra === "agents-skill") {
        for (const s of manifest.skills) emitAgentsSkill(rt, s);
        log(`  ✓ ${manifest.skills.length} skills also as .agents/skills/`);
      }
    }
    if (rt.id === "codex") {
      copyFile(path.join(shared, "content", "agents-catalog.md"), path.join(runtimesDir, rt.id, "CATALOG.md"));
      log(`  ✓ CATALOG.md (the tool catalog, kept out of AGENTS.md)`);
    }
  }

  log(`\n✓ Build complete. ${manifest.runtimes.length} runtime trees emitted under runtimes/.`);
};

main();
