# SpiderPublish — Codex AGENTS.md

> **Built from canonical sources in [shared/](../../shared/).** Edit shared content there, run `npm run build` to regenerate.

Codex reads this file and the skills under [.agents/skills/](./.agents/skills/) (each `.agents/skills/<name>/SKILL.md`, loaded by name or when the task matches its description). Antigravity reads the same two, so this folder works for both.

**Making sections, components, templates or palettes?** Read [STUDIO.md](./STUDIO.md) first: the designer studio. Set up once with `bash scripts/studio-setup.sh`; start every session with `bash scripts/studio-preflight.sh`; check every part with `bash scripts/studio-check.sh`.

**Driving SpiderPublish:** the full tool catalog, with the payload of every tool, is [CATALOG.md](./CATALOG.md). Read it before you change a site's content. The safety rules in short:

- Every write is two steps: a `dry_run` first, then the `confirm_token` it gives. Never pass `--yes`, `-y` or `--force` to a `spideriq` command.
- Never print, save or paste a key. A leftover `SPIDERIQ_TOKEN` in the shell wins over the saved sign-in: `unset SPIDERIQ_TOKEN SPIDERIQ_WORKSPACE`.
- Bind the folder to one workspace (`spideriq use <cli_id>` writes `spideriq.json`). Only a person publishes.

## Skills bundled with this kit

### Designer studio (make sections, components, templates, palettes — see STUDIO.md)

- [Make a Section or Component (Designer Studio, Workflow 1)](.agents/skills/make-section/SKILL.md) — Make ONE SpiderPublish section (hero, features, pricing, footer) or one smaller component as files in the template folder, seen in the real engine (spideriq dev), with the studio's preflight (READY or what to fix), a study of 1-3 competitors (competitor-web / competitor-app), one build at a time (factory-site-by-section), the shelf's own colour check, /__warnings, the picture grid (1280/820/390, light/dark, long words, fewest/most items) and the hand-in for the shelf.
- [Make a Template (Designer Studio, Workflow 2)](.agents/skills/make-template/SKILL.md) — Make a whole SpiderPublish template: pages, the sections of each page in order, and the style of every visitor screen, in the template folder with the dev server (template mode at /__template when the dev server has it).
- [Make a Starter Site for a Startup (Designer Studio, Workflow 3)](.agents/skills/make-starter/SKILL.md) — Make a finished niche website a startup's customers begin from, in the STARTER folder (spideriq site new / site pull, preview with spideriq site preview, never the dev server): pick the closest starter, a palette, the startup's own words, at most 3 special sections, spideriq site check, the person publishes, then spideriq site submit-starter.
- [Make a Colour Palette (Designer Studio, Workflow 4)](.agents/skills/make-palette/SKILL.md) — Make a palette: six colours (--primary, --surface, --surface-elevated, --subtle, --heading, --body-text) in a light and a dark version, with every text pair checked for contrast, looked at on home, sign-in and one feature page with the dev server's look bar, then kept on a site with spideriq templates apply-palette --dry-run or handed in as a new named palette.

### Recipes (multi-step workflows)

- [Build a Scroll-Linked Hero from a Video](.agents/skills/scroll-sequence/SKILL.md) — Build a cinematic scroll-scrubbed hero from a video file using ffmpeg frame extraction and the sys-scroll-sequence component.
- [Search the SpiderIQ Component Marketplace](.agents/skills/marketplace-search-and-insert/SKILL.md) — Search the curated SpiderIQ component marketplace by kind / mood / palette / brand_fit_tags / scene_type, then insert a result into a page.
- [Suggest agent_meta for Marketplace Assets (LLM-Inferred)](.agents/skills/marketplace-suggest-agent-meta/SKILL.md) — Use the SpiderGate-powered marketplace_suggest_agent_meta tool to infer mood / palette / brand_fit_tags / scene_type / agent_meta for a marketplace asset (component, bg-video, site template).
- [Update a Shared Component and Propagate Across All Pages](.agents/skills/component-update-and-propagate/SKILL.md) — Update a shared component AND repoint every consuming page's block pin in one MCP call + one confirm_token (v2.
- [Roll Back a Shared Component to an Earlier Version](.agents/skills/component-rollback/SKILL.md) — Restore a component to an earlier version's content.
- [Safe Edit Loop with Preview → Confirm](.agents/skills/preview-iteration/SKILL.md) — Iterate on a page or template safely: template_preview (no state mutation) → browser-check → publish (dry_run → confirm_token).
- [Upload a Local Directory of Files via Multipart POST](.agents/skills/bulk-media-upload/SKILL.md) — Upload a local directory of files directly via multipart POST.
- [Build a Programmatic Directory (Category / City / Listing)](.agents/skills/directory/SKILL.md) — Build /directory/{category}/{city}/{listing} pages programmatically: create category → bulk-upsert listings (or import from IDAP) → deploy.
- [Audit Internal Links Before Deploy](.agents/skills/link-audit/SKILL.md) — Scan the tenant's published surface for broken internal links (404s, redirects, mistyped slugs) before deploy.
- [Migrate a Tilda / Webflow / Lovable Site to SpiderPublish](.agents/skills/tilda-migration/SKILL.md) — End-to-end migration from a Tilda export (or Webflow / Lovable export): section → component → page → publish, with auto_extract_css for one-file imports.
- [Build a Multi-Step Lead-Gen Form (end-to-end)](.agents/skills/build-lead-gen-form/SKILL.md) — Author a multi-step lead-capture Form with the form_* MCP surface: create with initial fields + theme → add follow-up fields + hidden UTM captures → client-side validate → 2-phase publish → fetch the copy-paste embed snippet for any third-party page.
- [Design a Form — Presets, Token Overrides, Per-Question Media](.agents/skills/design-a-form/SKILL.md) — Give a Form a visual identity.
- [Fill the CRM from a Form — IDAP Field Types + crm_target](.agents/skills/idap-fill-from-form/SKILL.md) — Make a Form populate the tenant CRM on submit.
- [Build a Login Page — Authentication Components + auth_target](.agents/skills/build-a-login-page/SKILL.md) — Add a sign-in / forgot-password / reset-password page using the designable Authentication components (spideriq/auth-login, auth-forgot-password, auth-reset-password).
- [Build a Dynamic Component — Live, Server-Filtered Collections](.agents/skills/build-a-dynamic-component/SKILL.md) — Build a kind='dynamic' component that binds a live CMS collection (posts / authors / categories / tags / changelog) with server-side filtering, then place it on a page and deploy.
- [Members-Gated Page — Site Members + per-page access](.agents/skills/members-gated-page/SKILL.md) — Put a page behind a members login wall (Site Members — the site's OWN members, not the SpiderIQ dashboard).
- [Tripwire + OTO Commerce Funnel](.agents/skills/tripwire-oto/SKILL.md) — Build a commerce funnel that sells a product — a tripwire checkout, a one-time-offer (OTO) upsell, then thank-you — taking real Stripe payments and landing a canonical order.
- [Website Folder — your agent builds the site, the person publishes](.agents/skills/website-folder/SKILL.md) — Build or change a whole website as a folder of plain files (site.

### Core MCP-namespace skills

- [SpiderPublish Content Platform — Full MCP Surface](.agents/skills/content-platform/SKILL.md) — Full content_* / directory_* / playbook_* MCP namespace overview: pages, posts, docs, navigation, settings, components, domains, directory pages, component site-wide propagation, section overrides.
- [SpiderBook — Appointment-Booking MCP Surface](.agents/skills/booking/SKILL.md) — Full booking_* MCP namespace: cal.
- [SpiderFlow — Multi-Step Form Authoring MCP Surface](.agents/skills/forms/SKILL.md) — Full form_* MCP namespace (20 tools): Typeform-class multi-step forms, lead capture, NPS / CSAT surveys, intake forms.
- [Liquid Templates + Themes + Edge Deploy](.agents/skills/templates-engine/SKILL.md) — template_* / content_deploy_site_* MCP surface for Liquid templates, themes, and Cloudflare edge deploy.
- [SpiderMedia — Image / File / Video Upload](.agents/skills/upload-host-media/SKILL.md) — media_* MCP namespace: upload images, files, videos to the SpiderMedia CDN.
- [AgentDocs — Versioned Documentation Projects](.agents/skills/agentdocs/SKILL.md) — agentdocs_* MCP namespace: build versioned documentation projects (Mintlify-style) with sidebar config, MDX pages, full-text search, and edge deploy.

### Guides (onboarding + decision aids)

- [Create a SpiderIQ Tenant Page](.agents/skills/create-page/SKILL.md) — Create a new published page on a SpiderIQ tenant via the @spideriq/mcp-publish MCP server.
- [Build a SpiderIQ Personalized Landing Page](.agents/skills/personalized-landing/SKILL.md) — Build a personalized landing page via /lp/{slug}/{place_id} with merge tags fed by IDAP.
- [Pick the Right @spideriq/mcp-* Package](.agents/skills/pick-mcp-package/SKILL.md) — Decide which @spideriq/mcp-* npm package to install for a SpiderIQ project, and fix tools that don't load.
- [@spideriq/cli Quick Reference](.agents/skills/cli-quick-reference/SKILL.md) — Run SpiderIQ from the terminal via @spideriq/cli — auth flow, project binding, pages CRUD, marketplace search, deploy, output formats.
- [Install + Set Up the SpiderPublish IDE Extension](.agents/skills/ide-extension-setup/SKILL.md) — Install + bind the SpiderPublish IDE extension (SpiderIQ.
- [Design Reusable Sections & Page Templates](.agents/skills/design-reusable-sections/SKILL.md) — Rules for building a SpiderPublish section (component) or page template that other brands can reuse: colours only through theme tokens (--primary, --primary-fg, --surface, --surface-elevated, --subtle, --heading, --body-text, --overlay/-fg), CSS in the css field with :host, no Tailwind inside the shadow DOM, JS through root not document, every word a prop, no fake social proof, light + dark + responsive checks, content_visual_check.
