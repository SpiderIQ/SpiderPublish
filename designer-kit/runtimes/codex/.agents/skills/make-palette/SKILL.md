---
name: make-palette
description: "Make a palette: six colours (--primary, --surface, --surface-elevated, --subtle, --heading, --body-text) in a light and a dark version, with every text pair checked for contrast, looked at on home, sign-in and one feature page with the dev server's look bar, then kept on a site with spideriq templates apply-palette --dry-run or handed in as a new named palette. Use whenever the user asks for 'new colours', 'a palette', 'a dark version', or 'match the brand colour'."
---
# Make a palette (Workflow 4)

Make a palette: six colours, in a light and a dark version. They already exist on every website, so changing them recolours every part that follows the colour rule. A palette changes colours only; fonts and corners stay with the template.

The studio's map and the words: `STUDIO.md` (in the studio folder's root).

**Use it for:** other colours for a site, or a new named palette for everyone. **Not for:** a part that keeps its old colour when the palette changes. That part breaks the colour rule: fix it with `make-section` step 4.

## The six colours

| Colour | Name in the design | Used for |
|---|---|---|
| Main colour | `--primary` | buttons, links, highlights |
| Background | `--surface` | page and section backgrounds |
| Card | `--surface-elevated` | cards and raised boxes |
| Line | `--subtle` | borders and quiet fills, **never text** |
| Title | `--heading` | titles |
| Text | `--body-text` | paragraphs, and muted or secondary text |

Beside them: `--primary-fg` (text on the main colour), `--overlay` / `--overlay-fg` (a scrim over a photo and the text on it), the status colours `--success`, `--warning`, `--danger` (each with `-fg`), and the fonts `--font-heading`, `--font-body`, `--font-mono`. On a site these are its settings `primary_color`, `surface_color`, `surface_elevated_color`, `subtle_color`, `heading_color` and `body_text_color`. `primary_color` is the accent; the page background is `surface_color`.

## Preflight

```bash
bash scripts/studio-preflight.sh --job palette --site <test site> --brief briefs/<name>.md
```

## The brief

Copy this into `briefs/<name>.md` and replace every `<…>` with your own words: the preflight refuses a line that still holds one, or says "later". Each shelf line is `<slug> — <why it does not fit>`, in at least three words.

```
Making:        palette
Name:          <slug, e.g. harbour>
Job:           <the feeling the colours should give, in one sentence>
For whom:      <the kind of business>
Main colour:   <one colour to start from, e.g. #1f6f8b>
Test site:     <the site's domain>
Shelf 1:       <the closest ready palette: spideriq templates palettes> — <why it does not fit>
```

## The steps

| Step | What happens | Done when |
|---|---|---|
| 1 Start | Start from one main colour. Look at the ready palettes first (`spideriq templates palettes`: Modern, Minimal, Enterprise, Playful, Mono). | The person agrees a new one is needed |
| 2 Fill in | Fill in the other five, for light and for dark. | Twelve values written down |
| 3 Contrast | Check the contrast: text on background and on card at least 4.5 to 1, `--primary-fg` on `--primary` too. | Every pair measured, none under 4.5 |
| 4 Look | Look at the three screens (home, sign-in, one feature) in both versions. With a ready palette, the dev server's look bar shows it in one click (`?__palette=<name>&__mode=light|dark`). | The person says yes |
| 5 Keep | On a site: `spideriq templates apply-palette <name> --mode dark --dry-run`, show the plan, then confirm with the token it gives. A new named palette: hand it in (STUDIO.md § Hand it in) with its name and twelve values. | It is on the site, or handed in |

## The rules it touches

R1 (only these names), R9 (contrast 4.5:1), R13 (dry run first; never `--yes`). Full table: `STUDIO.md` (in the studio folder's root) § The rules.

## Start prompt

```
You are making ONE colour palette for SpiderPublish with me.
Never print, save or paste a key. Never use --yes, -y or --force on a spideriq command.

THE BRIEF is in briefs/<name>.md.

0. PREFLIGHT. Run: bash scripts/studio-preflight.sh --job palette --site <test site> --brief briefs/<name>.md
1. Show me the ready palettes (spideriq templates palettes) next to my main colour. Wait for my OK.
2. Fill in surface, surface-elevated, subtle, heading and body-text, for light and for dark. Show the twelve values.
3. Measure every text pair (heading and body-text on surface and on surface-elevated, primary-fg on primary)
   and show the ratios. None under 4.5.
4. Show me home, sign-in and one feature page in light and in dark.
5. After my yes: spideriq templates apply-palette <name> --mode <light|dark> --dry-run, show me the plan,
   and confirm only when I say so. A brand-new named palette is handed in instead (STUDIO.md § Hand it in).
```
