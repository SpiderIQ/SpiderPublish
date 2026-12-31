---
name: make-starter
description: "Make a finished niche website a startup's customers begin from, in the STARTER folder (spideriq site new / site pull, preview with spideriq site preview, never the dev server): pick the closest starter, a palette, the startup's own words, at most 3 special sections, spideriq site check, the person publishes, then spideriq site submit-starter. Use whenever the user asks for 'a site for a startup', 'a starter for a niche', 'ten dog-groomer starters', or 'submit a starter'."
---
# Make a starter: a site for a startup (Workflow 3)

Make a finished niche website a startup's customers begin from: pages and sample words for one niche, on top of a template. It is built in the **starter folder** (`spideriq site pull`: `site.html` + `pages/*.html`), never in the template folder. The look comes from a template (`make-template`); the starter adds pages and words.

The studio's map, the words and the two folders: `STUDIO.md` (in the studio folder's root). Built on `competitor-web` (study the niche) and `factory-site-by-section` in SpiderPublish mode, starter folder.

**Use it for:** a site for a startup, or a starter for one niche. **Not for:** a new look (`make-template`), one new section (`make-section`). If a startup needs more than 3 special sections, it probably needs its own template: go to `make-template`.

**The trap:** the dev server shows **published** pages only. A draft saved with `spideriq site push` does not appear in it. For a starter the preview is `spideriq site preview` (a draft link), never the dev server.

## Preflight

```bash
bash scripts/studio-preflight.sh --job starter --site <folder> --brief briefs/<name>.md
```

The sign-in needs `site:build` and `site:publish` too (STUDIO.md § Set up, S6). It must print `READY`.

## The brief

Copy this into `briefs/<name>.md` and replace every `<…>` with your own words: the preflight refuses a line that still holds one, or says "later". Each shelf line is `<slug> — <why it does not fit>`, in at least three words.

```
Making:        starter
Name:          <slug, e.g. dog-groomer-calm>
Job:           <what the startup's customer must manage with this site, in one sentence>
For whom:      <the startup, its customers' kind of business, and their visitors>
Niche:         <the niche, e.g. dog groomers>
Startup:       <the startup's vendor slug>
From:          <the starter or template it begins from (spideriq site starters)>
Palette:       <a ready palette, or "new from" and a brand colour (make-palette)>
Learn from:    <1 to 3 sites in the niche (address + which pages)>
Test site:     <the starter folder's name>
Shelf 1:       <closest starter> — <why it does not fit>
Shelf 2:       <next> — <why it does not fit>
Shelf 3:       <next> — <why it does not fit>
```

## The steps

| Step | What happens | Done when |
|---|---|---|
| 1 Pick | The closest starter (`spideriq site starters`) or template on the shelf. `spideriq site new <slug> --starter <name>`, or `spideriq site pull <site>`. | The person agrees with the choice |
| 2 Palette | A ready palette, or a new one from the startup's brand colour (`make-palette`). | The person agrees with the colours |
| 3 Words | The startup's own texts and pictures go in. No invented customers, numbers or reviews. | No sample text is left |
| 4 Special | At most 3 sections made only for this startup, through `make-section`. | Each one has passed |
| 5 Check | `spideriq site check` is clean; every page in three sizes from `spideriq site preview`. All links and forms are tried. | No open point |
| 6 Live | The site is published. Only the person publishes (`publish` asks for a yes; never `--yes`). | The person says yes first |
| 7 Starter (optional) | Owner data stripped from a copy (names, addresses, phone numbers, photos of real people, real customer content), then `spideriq site submit-starter --slug <niche-look> --niche <niche> --vendor <startup>`; SpiderIQ approves it. | It shows in `spideriq site starters` for that niche |

## The rules it touches

R5 (every word editable), R6 (no invented customers, numbers or reviews), R7 (pictures), R8 (long words), R9 (contrast), R11 (copy the idea only), R13 (only the person publishes; no `--yes`, no key). Its special sections: all of `make-section`'s. Full table: `STUDIO.md` (in the studio folder's root) § The rules.

## Start prompt

```
You are making ONE SpiderPublish starter site with me, on my computer, in the STARTER folder.
Do the steps in order. After each step show me the result. If a check fails, stop and say so.
Never print, save or paste a key. Never use --yes, -y or --force on a spideriq command. Only I publish.

THE BRIEF is in briefs/<name>.md.

0. PREFLIGHT. Run: bash scripts/studio-preflight.sh --job starter --site <folder> --brief briefs/<name>.md
   It must print READY.
1. PICK. spideriq site starters; show me the closest three. After my choice:
   spideriq site new <slug> --starter <name> (or spideriq site pull <site>). Read the folder's AGENTS.md first.
2. PALETTE. Show me the ready palettes, or make one with the make-palette skill. Wait for my OK.
3. WORDS. Put in the startup's own words and pictures. Invent no customers, numbers or reviews.
4. SPECIAL. At most 3 sections only for this startup, each with the make-section skill.
5. CHECK. spideriq site check must be clean. spideriq site push --dry-run, then spideriq site push --note "<what>".
   Give me the spideriq site preview link, and pictures of every page at computer, tablet and phone.
   Never use the dev server to preview this folder: it shows published pages only.
6. LIVE. I publish. You stop at the preview link.
7. STARTER, only if I ask: strip the owner's data from a copy, then
   spideriq site submit-starter --slug <niche-look> --niche <niche> --vendor <startup>, and I approve it.
```
