---
name: make-section
description: "Make ONE SpiderPublish section (hero, features, pricing, footer) or one smaller component as files in the template folder, seen in the real engine (spideriq dev), with the studio's preflight (READY or what to fix), a study of 1-3 competitors (competitor-web / competitor-app), one build at a time (factory-site-by-section), the shelf's own colour check, /__warnings, the picture grid (1280/820/390, light/dark, long words, fewest/most items) and the hand-in for the shelf. Use whenever the user asks to 'design a section', 'make a component', 'a new hero / pricing / FAQ block for the marketplace', or 'a part every site can use'."
---
# Make a section or component (Workflow 1)

Make ONE SpiderPublish section (a component as wide as the page: hero, features, pricing, footer) or one smaller component (a pricing card, a sign-up box) that every website can use. It is built as files in the **template folder**, seen in the real engine (the dev server), checked, approved by the person, then handed in for the shelf.

The studio's map, the words and the two folders: `STUDIO.md` (in the studio folder's root). Built on three skills: `competitor-web`, `competitor-app` (study) and `factory-site-by-section` (build, one section per session).

**Use it for:** one new section or component. **Not for:** a whole site structure (`make-template`), a niche website for a startup (`make-starter`), only other colours (`make-palette`), or changing a part already on the shelf (copy it to a new name; nobody edits a shared part in place).

## Preflight

```bash
bash scripts/studio-preflight.sh --job section --site <test site> --brief briefs/<name>.md   # or --job component
```

It must print `READY`. One FAIL means stop and fix it: no design work starts.

## The brief

Copy this into `briefs/<name>.md` and replace every `<…>` with your own words: the preflight refuses a line that still holds one, or says "later". Each shelf line is `<slug> — <why it does not fit>`, in at least three words.

```
Making:        section
Name:          <slug, e.g. pricing-three-cards>
Job:           <what the visitor should understand or do here, in one sentence>
For whom:      <the visitor, and the kind of business>
Learn from:    <1 to 3 competitor pages (address + which section)>
Take:          <what works there (order, spacing, how it explains)>
Avoid:         <what does not>
Must hold:     <the fields: title, text, button, picture, number of items>
Test site:     <the site's domain>
Shelf 1:       <closest slug on the shelf> — <why it does not fit>
Shelf 2:       <next> — <why it does not fit>
Shelf 3:       <next> — <why it does not fit>
```

(`Making: component` for a smaller part.) Find the shelf lines with `spideriq marketplace search <words> -t component`.

## The steps

```
PREFLIGHT ─▶ 1 STUDY ─▶ 2 PLAN ─▶ 3 BUILD ─▶ 4 COLOUR ─▶ 5 LOOK ─▶ 6 YOU ─▶ 7 SHELF
```

| Step | What happens | Done when |
|---|---|---|
| 1 Study | `competitor-web` or `competitor-app` captures the section on computer and phone. | The table "What they do, take / avoid / ignore, why for us" is filled in, with pictures |
| 2 Plan | A plain sketch: what goes where, on computer and on phone. The list of editable fields. | Every item in the sketch is a field in the list, and the person said OK |
| 3 Build | `factory-site-by-section` builds one section as files in `components/<name>/` of the template folder: `component.json`, `template.liquid`, `style.css`, `props.schema.json`, `props.json` (and `script.js` only if needed). Never two at once. | `verify-section.py` passes on its records, and `curl -s 127.0.0.1:4321/__warnings` answers `{"warnings":[]}` |
| 4 Colour | Every fixed colour is replaced by one of the colour names (make-palette's table). | `bash scripts/studio-check.sh <test site>/components/<name>` finds 0 fixed colours and 0 invented names |
| 5 Look | The dev server shows it alone, at `/__component/<name>`. | Every box in the picture grid (`studio-check.sh` lists their addresses) is looked at and fine |
| 6 You | The person gets the pictures beside the competitor's section. | The person says "approve" |
| 7 Shelf | `spideriq dev push --site <test site> --dry-run`, then the push only when the person says so; then handed in (STUDIO.md § Hand it in), reviewed, put on the shelf with its notes. | A search in plain words finds it |

## The rules it touches

R1 and R2 (colours: machine), R3 (own style file, no Tailwind), R4 (`root`, never `document`), R5 (every word a field), R6 (nothing invented), R7 (pictures), R8 (no fixed height on text), R9 (contrast 4.5:1, buttons 44 px), R10 (one at a time), R11 (copy the idea, never the thing), R12 (notes for agents), R13 (no `--yes`, no key). Full table: `STUDIO.md` (in the studio folder's root) § The rules.

## Start prompt

Fill in the brief, then paste this into the agent, opened in the studio folder.

```
You are making ONE website section for SpiderPublish with me, on my computer.
Do the steps in order. After each step show me the result. If a check fails, stop and say so.
Never print, save or paste a key. Never use --yes, -y or --force on a spideriq command.

THE BRIEF is in briefs/<name>.md.

0. PREFLIGHT. Run: bash scripts/studio-preflight.sh --job section --site <test site> --brief briefs/<name>.md
   It must print READY. Any FAIL: stop and tell me the line.
1. FOLDER. Run spideriq dev --site <test site>. It pulls the site into ./<test site> and serves it on
   http://127.0.0.1:4321. If the site needs a read key, I set SPIDERIQ_CONTENT_READ_KEY in the shell;
   never show it, never write it to a file.
   Read ./<test site>/AGENTS.md and the six pages in .spideriq/docs/ before any edit.
2. STUDY with competitor-web (or competitor-app for a phone app). Give me the table:
   what they do / take, avoid or ignore / why for us.
   Learn the idea only. Never copy their words, pictures, icons, logo or exact layout.
3. PLAN. A plain text sketch for computer and phone, and the list of editable fields. Wait for my OK.
4. BUILD with factory-site-by-section, in SpiderPublish mode, in the TEMPLATE folder (never site pull).
   One section only, as components/<name>/ with component.json, template.liquid, style.css,
   props.schema.json, props.json (and script.js only if needed).
5. COLOUR. Replace every fixed colour with var(--name, fallback). Allowed names only: --primary,
   --primary-fg, --surface, --surface-elevated, --subtle (lines only, never text), --heading, --body-text,
   --overlay, --overlay-fg, --font-heading, --font-body, --font-mono. Never invent a name.
   No Tailwind classes. Scripts use root.querySelector, never document.querySelector.
6. CHECK. Run: bash scripts/studio-check.sh <test site>/components/<name>
   Fix until it prints PASS.
7. LOOK. Pictures at computer 1280, tablet 820 and phone 390 px (the look bar), with light colours and
   with dark colours, with very long words, and with the fewest and most items. studio-check lists the
   address of every box. Fix what is wrong and take them again.
8. SHOW ME your pictures beside the competitor's section. Wait for my "approve".
9. After my approve: bash scripts/studio-check.sh <test site>/components/<name> --receipt <records>.json,
   then spideriq dev push --site <test site> --dry-run, show me the plan, and push only when I say so.
   Do not publish anything to the shared shelf: that is a review step (STUDIO.md § Hand it in).
```
