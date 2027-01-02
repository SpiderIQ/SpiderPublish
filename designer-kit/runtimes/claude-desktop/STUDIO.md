# The designer studio: make sections, components, templates and palettes

The exact steps, the rules and the checks for making the parts every SpiderPublish website can use. A step does not start until the check before it passes.

**Who this is for:** a person designing with a coding agent (Antigravity, Codex or Claude Code) on their own computer, and the agent itself.

## What do you want to make?

```
What do you need?
  ├─ one part or one section ..............▶ make-section   (Workflow 1, template folder)
  ├─ a complete new structure .............▶ make-template  (Workflow 2, template folder)
  ├─ a site for a startup .................▶ make-starter   (Workflow 3, starter folder)
  └─ only other colours ...................▶ make-palette   (Workflow 4)
```

Always look on the shelf first (`spideriq marketplace search <words>`). Build something new only when nothing there fits.

Each workflow is a skill in this folder. Your agent loads it by name, or when you ask for that kind of work:

| Skill | Makes | Folder |
|---|---|---|
| `make-section` | one section, or one smaller component | template folder |
| `make-template` | a whole template: sections in order, and the style of every visitor screen | template folder |
| `make-starter` | a finished niche website a startup's customer begins from | starter folder |
| `make-palette` | six colours, light and dark | none |

## The idea

A template is only a structure: which sections, in which order, and how they are laid out. It holds no colours of its own. A palette is a set of colours. Any template works with any palette.

```
  STRUCTURE (template)          PALETTE                 WEBSITE
  ┌──────────────┐
  │ header       │              Modern   ■ ■ □
  │ hero         │              Minimal  ■ □ □          same structure,
  │ features     │      +       Playful  ■ ■ □    ──▶   different colours,
  │ pricing      │              Startup's own           nothing redrawn
  │ footer       │
  └──────────────┘
```

| Word | What it is | Example |
|---|---|---|
| **Component** | One reusable part, on the shelf for every website | a pricing card, a sign-up box |
| **Section** | A component as wide as the page | hero, features, pricing, footer |
| **Template** | Sections in an order, plus the style of every screen a visitor can see | a complete site for a clinic |
| **Palette** | Six colours, in a light and a dark version | Modern, Minimal |
| **Starter** | A finished niche website a startup's customer begins from: pages and sample words, on top of a template | one of ten dog-groomer starters |
| **Startup site** | A template, a palette, and the startup's own words and pictures | a new startup |

## Two folders, never mixed

SpiderPublish has two different site folders. They stay two. Pick the one for the job before the session starts; the preflight refuses the wrong one.

```
 TEMPLATES, SECTIONS, COMPONENTS                 STARTERS for a startup's customers
 (the look: Liquid theme + components)           (a website: HTML pages + parts)
 ───────────────────────────────────             ──────────────────────────────────
 spideriq dev --site <test site>                 spideriq site new <slug> --starter <name>
   └─ folder: theme/ + components/<slug>/        spideriq site pull <site>
 preview: the dev server, 127.0.0.1:4321           └─ folder: site.html + pages/*.html
   the real engine, hot reload, look bar         preview: spideriq site preview (a draft link)
 save: spideriq dev push --site … --dry-run      check:   spideriq site check
 shelf: handed in, then reviewed                 save:    spideriq site push (a draft)
                                                 shelf:   spideriq site submit-starter
                                                            --niche <niche> --vendor <startup>
```

**The trap:** the dev server shows a site's **published** pages, read-only. A draft saved from the starter folder (`site push`) does not appear in it until someone publishes it. For a starter, the preview is `spideriq site preview`, never the dev server.

## Set up the computer once

```bash
cp .env.example .env          # set SPIDERIQ_DESIGN_WORKSPACE, SPIDERIQ_EMAIL, SPIDERIQ_TEST_SITE (no keys)
bash scripts/studio-setup.sh  # prints PASS per line, or what to fix; run it again until SETUP DONE
```

| # | Step | What the script does | Passes when |
|---|---|---|---|
| S1 | Node 18 or newer | checks `node --version` | v18 or higher |
| S2 | Our package server | sets the `@spideriq` registry to `https://npm.spideriq.ai`. No sign-in to it: your SpiderIQ key is enough | `npm config get @spideriq:registry` names it |
| S3 | The CLI and the dev server | installs `@spideriq/cli` at the registry's latest, then `spideriq dev install` downloads the dev server with your SpiderIQ key, checks it and installs it. The key needs the `dev:server` scope; without a key the script prints the sign-in lines (S6's, with the scopes) | `spideriq dev --help` exits 0. The dev server never comes with the CLI on its own |
| S4 | The skill installer | installs `@opvs-ai/skills` at its latest version | `opvs-skills --version` answers |
| S5 | The three design skills | `opvs-skills install @di-atomic/<skill> --runtime antigravity --dest .` for each | they are in `.agents/skills/`, which **Antigravity and Codex both read** |
| S6 | Sign in to the workspace you design in | prints the steps: `unset SPIDERIQ_TOKEN SPIDERIQ_WORKSPACE`, `spideriq auth request --email <you> --workspace <cli_id>` (approve the email), `spideriq use <cli_id>` | the CLI names that workspace. A leftover `SPIDERIQ_TOKEN` silently wins over the saved login. Ask with `--scopes jobs:submit,jobs:read,content:read,content:write,content:deploy,dev:server` (`dev:server` is the dev server download); a starter adds `site:build,site:publish`. A new key replaces the old one's scopes, so list every scope you use |
| S7 | VS Code extension (optional) | — | `SpiderIQ.spideriq-publish` 0.6.2 or later, from Open VSX |

**Where to design:**
- a whole template: the design workspace SpiderIQ gives you, where every visitor feature is filled in (blog, press, courses, directory, forms, gallery, members).
- a shelf section or component: a test site of your own workspace. Shelf parts are added under SpiderIQ's authoring brand only after review.

**Versions:** the scripts read the newest version every time (the CLI's from the package server, the dev server's with your SpiderIQ key) and never trust a number written here. Template mode in the dev server (`spideriq dev --site <domain> --template`, every visitor screen at `/__template`) comes with the dev-server release after 1.2.1; the preflight tells you whether yours has it.

## The three skills

| Skill | Used in | What it does here |
|---|---|---|
| `competitor-web` | Study step | Studies a rival website section by section: words, colours, buttons, screenshots, one report |
| `competitor-app` | Study step, when the rival is a phone app | The same for a rival phone app or its App Store / Google Play pages |
| `factory-site-by-section` | Build steps | One section per session: you see it, say change or remove, then "approve". A feature with no back end yet becomes a plain button plus a must-build note. Its records check: `scripts/verify-section.py` |

`factory-site-by-section` has a SpiderPublish mode. Use it with the folder table above: for a template or section it works in the **template folder** with the dev server; for a starter it works in the **starter folder** with `site preview`. Its own text mixes the two (it previews a starter folder in the dev server): this studio's two-folder rule wins.

## Preflight: before every session

```bash
bash scripts/studio-preflight.sh --job section --site <test site> --brief briefs/<name>.md
```

It prints `READY`, or the lines to fix:

| # | Check | Passes when |
|---|---|---|
| P1 | Tools | Node 18 or newer. `spideriq --version` and the dev server are at the registry's latest, and `spideriq dev --help` answers |
| P2 | Login | `SPIDERIQ_TOKEN` is not set, and the CLI here is signed in to the workspace you design in |
| P3 | Right folder | The folder matches the job (two folders table). The dev server serves the site you named and no other: `spideriq dev --site <domain>`, never bare |
| P4 | Skills | `competitor-web`, `competitor-app` and `factory-site-by-section` are installed |
| P5 | Brief | Every line of the brief is filled in: no `<…>` hint is left in it, and no line says "later" |
| P6 | Shelf | The shelf was searched. The closest 3 parts are listed as `<slug> — <why it does not fit>`, each reason at least three words |
| P7 | No clash | The new name is not used yet. Nobody else is making the same part (ask SpiderIQ) |
| P8 | Docs read | The folder's `AGENTS.md` and its six pages under `.spideriq/docs/` were read (also at `/__docs`) |

One failed line means stop and fix it. No design work starts.

`bash scripts/studio-preflight.sh --self-test` proves P5 and P6 themselves: every brief template as the skills print it must be refused, and a filled-in brief per job must pass. It needs no CLI and no sign-in.

## Check: before you show a part, and before you hand it in

```bash
bash scripts/studio-check.sh <test site>/components/<name>
bash scripts/studio-check.sh <test site>/components/<name> --receipt <records>.json   # before the hand-in
```

| # | Check | Passes when |
|---|---|---|
| 1 | Colour | The shelf's own colour rule finds 0 fixed colours and 0 invented names in `style.css` (and each layout's). The same rule the shelf uses to refuse a part, copied line for line (`scripts/colour_check.py`, kept equal by `scripts/test_colour_check.py`) |
| 2 | Scripts | `script.js` reaches its own markup through `root`, never `document` |
| 3 | Warnings | The dev server draws `/__component/<name>`, then `curl -s 127.0.0.1:4321/__warnings` answers `{"warnings":[]}` |
| 4 | Records | `factory-site-by-section`'s `verify-section.py` passes on the section's records file |
| 5 | Pictures | It lists the picture grid below, with the address of every box |

**The picture grid** (the dev server's look bar sizes)

| | Computer 1280 | Tablet 820 | Phone 390 |
|---|---|---|---|
| Light palette | ☐ | ☐ | ☐ |
| Dark palette | ☐ | ☐ | ☐ |
| Very long words | ☐ | ☐ | ☐ |
| Fewest and most items | ☐ | ☐ | ☐ |

## Hand it in

| You made | Hand in |
|---|---|
| one section or component | With `@spideriq/cli` 1.104.0 or newer (`spideriq --version`), from the folder that holds `<test site>/`: `spideriq dev submit-component <name> --site <test site> --dry-run` runs the shelf's checks and lists every finding; nothing is stored. When it passes, run the same line without `--dry-run`. The folder needs two more things first: see "One part: what the folder needs" below |
| a whole template | Today: give SpiderIQ the `theme/` folder and the pictures of every screen, on a card on your SpiderIQ design board. Handing in a whole theme from the dev server comes later |
| a starter | `spideriq site submit-starter --slug <niche-look> --niche <niche> --vendor <startup>`; SpiderIQ approves it |
| a palette | its name and its twelve colours (six light, six dark), on a card on your design board |

Nothing is published to the shared shelf by you: that is a review step.

**One part: what the folder needs.** The hand-in reads `components/<name>/` the way `spideriq dev push` does (`component.json`, `template.liquid`, `style.css`, `script.js`, `props.schema.json`, `props.json`, and each layout's files), plus two things beside them:

```
<test site>/components/<name>/
  notes.json            the notes for agents (rule R12)
  pictures/light.png    the part in the light palette
  pictures/dark.png     the part in the dark palette
  pictures/phone.png    the part at phone width (390)
```

- `notes.json`: `use_when` (when an agent should pick it), `avoid_when` (when it should not) and `example` (the props of one real use) must not be empty. It may also hold `fields` (one line per field, `{"<field>": "<line>"}`), `tags` (a list of words) and `marketplace_category` (the shelf category; `--category <slug>` on the command line wins over it). Give the category now: an approval needs one.
- The pictures: png, jpg or webp, at most 1.5 MB each, all three.
- The name is the folder's name: small letters, numbers and dashes. A name starting with `sys-` is SpiderIQ's own and is refused.

**A refusal** lists every finding at once, one line each, and stores nothing (not even a picture):

```
  ✗ notes.avoid_when: empty — Say when an agent should not.
  ✗ pictures.phone: missing — Hand in a phone picture: png, jpeg or webp, at most 1500000 bytes.
```

Each line is `where: what was found — how to fix it`. Fix every line in the folder and run the hand-in again; `--dry-run` first.

**After it is handed in:** `spideriq dev submissions --site <test site>` lists every hand-in of your workspace with its status: `submitted` (waiting), `approved` or `rejected` (with the reviewer's reason). A SpiderIQ super admin reviews it. An approved part is on the shelf for every client's website. A rejected one stays rejected: fix the folder and hand it in again, which makes a new version. While one version waits, a second hand-in of the same name is refused; a hand-in with exactly the files and notes of the last approved version is refused too.

## The rules

"Machine" means a check refuses it. "Eyes" means someone must look.

| # | Rule | Checked by |
|---|---|---|
| R1 | No fixed colours. Only the names in make-palette, plus `--primary-fg` for text on the main colour, `--overlay` and `--overlay-fg` for text over a photo, and the status colours. A part may name its own colours (`--dir-accent`) if it declares them from these | Machine: `studio-check.sh` 1, and the shelf refuses it |
| R2 | No invented colour names, such as `--accent` or `--border`, used without being declared | Machine: `studio-check.sh` 1, and the shelf refuses it |
| R3 | The design goes in the component's own style file. Tailwind classes do not work inside a component | Eyes: view it in the dev server |
| R4 | Scripts look inside their own part (`root`), never at the whole page (`document`) | Machine: `studio-check.sh` 2 lists each one to look at |
| R5 | Every word, link and picture is an editable field with a sensible default | Eyes: `props.schema.json` against the template |
| R6 | No invented customers, reviews, logos, ratings or numbers | Eyes |
| R7 | No broken pictures and no grey boxes. Every picture has a description | Eyes |
| R8 | No fixed height on anything that holds text | Eyes: the "very long words" pictures |
| R9 | Text contrast at least 4.5 to 1. Buttons at least 44 px high | Eyes, and `verify-section.py` records it |
| R10 | One section at a time | You see one at a time |
| R11 | Nothing from a competitor is copied: words, pictures, icons, logo, exact layout | Eyes: shown side by side |
| R12 | Notes for agents: when to use it, when not, which fields to fill in, one good example | Eyes, then the agent test |
| R13 | Never `--yes`, `-y` or `--force` on a `spideriq` command. Never print, save or paste a key | Eyes |

**We copy the idea, never the thing.** Order, spacing and the way something is explained may be learned from a competitor. Their words, pictures, icons, logo and exact layout may not.

**Known traps:**
- A rival's site has fixed colours, and a study copies them. That is why the colour step exists. Without it, the shelf refuses the section.
- `spideriq dev` without `--site` renders an empty site named after 127.0.0.1.
- A component called `footer` does not replace the footer. The header and footer are template files (`theme/sections/…`) and reach the live site on its next deploy.
- `primary_color` is the accent. The page background is `surface_color`.
- No read key, no content: a site that needs one is served with `--read-key`, or `SPIDERIQ_CONTENT_READ_KEY` set in the shell for that session. Never save it in a file.
