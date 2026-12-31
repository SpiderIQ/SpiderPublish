---
name: make-template
description: "Make a whole SpiderPublish template: pages, the sections of each page in order, and the style of every visitor screen, in the template folder with the dev server (template mode at /__template when the dev server has it). Three screens first, then each new section through make-section, then every screen, every palette light and dark, an agent test, and the hand-in. Use whenever the user asks to 'design a template', 'a new site structure', 'a theme for the marketplace', or 'restyle every screen'."
---
# Make a template (Workflow 2)

Make a whole SpiderPublish template: the pages, the sections of each page in order, and the style of every screen a visitor can see. A template holds no colours of its own; any palette works with it. It is built in the **template folder** (`theme/` + `components/`), on the design workspace where every visitor feature is filled in.

The studio's map, the words and the two folders: `STUDIO.md` (in the studio folder's root). Each new section in it goes through `make-section`. Built on `competitor-web`, `competitor-app` and `factory-site-by-section`.

**Use it for:** a complete new structure. **Not for:** one section (`make-section`), a site for one startup with at most 3 special sections (`make-starter`), only colours (`make-palette`).

## Preflight

```bash
bash scripts/studio-preflight.sh --job template --site <design site> --brief briefs/<name>.md
```

It must print `READY`. It also says whether your dev server has **template mode** (`spideriq dev --site <domain> --template`, every visitor screen at `/__template`, each state in three device frames, light or dark). Template mode comes with the dev-server release after 1.2.1. Until yours has it, open each screen at its own address with the look bar (`?__palette=<name>&__mode=light|dark&__device=tablet|phone`).

## The brief

Copy this into `briefs/<name>.md` and replace every `<…>` with your own words: the preflight refuses a line that still holds one, or says "later". Each shelf line is `<slug> — <why it does not fit>`, in at least three words.

```
Making:        template
Name:          <slug, e.g. clinic-calm>
Job:           <what a visitor of this kind of site must manage to do, in one sentence>
For whom:      <the visitor, and the kind of business>
Learn from:    <1 to 3 competitor sites (address + which pages)>
Take:          <what works there (structure, order, how it explains)>
Avoid:         <what does not>
Pages:         <every page it styles, e.g. home, about, services, contact, blog, sign-in>
Test site:     <the design site's domain>
Shelf 1:       <closest template on the shelf> — <why it does not fit>
Shelf 2:       <next> — <why it does not fit>
Shelf 3:       <next> — <why it does not fit>
```

Find the shelf lines with `spideriq marketplace search <words> -t site_template`.

## The steps

```
PREFLIGHT ─▶ 1 STRUCTURE ─▶ 2 THREE SCREENS ─▶ 3 SECTIONS ─▶ 4 ALL SCREENS ─▶ 5 PALETTES ─▶ 6 AGENT TEST ─▶ 7 SHELF
                                   │                                                               │
                                YOU SAY YES                                                    YOU SAY YES
```

| Step | What happens | Done when |
|---|---|---|
| 1 Structure | Pages, and the sections of each page in order. Each section is marked "from the shelf" or "new". | Every page has its list |
| 2 Three screens | Only the home page, the sign-in page and one feature page are made. | The person says yes to the look |
| 3 Sections | Each "new" section goes through `make-section`, one at a time. | Each one has passed `studio-check.sh` and the person's "approve" |
| 4 All screens | Every visitor screen of the design site (blog, press, changelog, courses, directory, forms, gallery, profile and the rest, with their empty and error states). With template mode: every row of `/__template`. | No row is left open |
| 5 Palettes | The whole template is shown in every palette, light and dark (the look bar). | Text is readable everywhere, and nothing keeps its old colour |
| 6 Agent test | A fresh agent on another AI model builds a site for an invented business, using only the template and its notes. | The person looks at the pages and says yes |
| 7 Shelf | `spideriq dev push --site <design site> --dry-run`, the push when the person says so; then handed in with its notes (STUDIO.md § Hand it in), then reviewed. | It can be applied to a test site |

**Screens a template cannot style yet:** the sign-in card, the staff and booking pages, the form card, comments and chat draw themselves in code. Each becomes a theme file in a later release; template mode shows which ones the folder can already restyle (it says whether the folder has its own copy of the file or uses the built-in one).

**Header and footer** are template files (`theme/sections/…`), not components. They reach the live site on its next deploy.

## The rules it touches

All of R1 to R13 (every section in it is a `make-section`), and above all R1/R2 across every screen in step 5, R6 (no invented proof in sample pages), R8 (long words on every screen), R12 (the notes the agent test reads). Full table: `STUDIO.md` (in the studio folder's root) § The rules.

## Start prompt

```
You are making ONE SpiderPublish template with me, on my computer, in the template folder.
Do the steps in order. After each step show me the result. If a check fails, stop and say so.
Never print, save or paste a key. Never use --yes, -y or --force on a spideriq command.

THE BRIEF is in briefs/<name>.md.

0. PREFLIGHT. Run: bash scripts/studio-preflight.sh --job template --site <design site> --brief briefs/<name>.md
   It must print READY. Tell me whether template mode is there.
1. FOLDER. spideriq dev --site <design site> (add --template if the preflight says it is there).
   Read ./<design site>/AGENTS.md and the six pages in .spideriq/docs/ before any edit.
2. STRUCTURE. List the pages and, for each, its sections in order, each marked "from the shelf" or "new".
   Study the reference sites with competitor-web first. Wait for my OK.
3. THREE SCREENS. Make the home page, the sign-in page and one feature page only. Show me pictures at
   computer, tablet and phone, light and dark. Wait for my yes.
4. SECTIONS. For each "new" section, run the make-section skill, one at a time.
5. ALL SCREENS. Style every visitor screen, with its empty and error states. Keep a list; tick each row.
6. PALETTES. Show the whole template in every palette, light and dark. Fix every screen where text is hard
   to read or something keeps its old colour. Run bash scripts/studio-check.sh on every component.
7. AGENT TEST. Write the notes for agents. Then I give the template and the notes to a fresh agent.
8. After my yes: spideriq dev push --site <design site> --dry-run, show me the plan, push only when I say so.
   Do not publish anything to the shared shelf: that is a review step (STUDIO.md § Hand it in).
```
