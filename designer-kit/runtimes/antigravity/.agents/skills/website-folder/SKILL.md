---
name: website-folder
description: "Build or change a whole website as a folder of plain files (site.html, header.html, footer.html, pages/, sections/, read-only PARTS.md + parts/): read it with site_list/site_read, change it with site_edit/site_write (base_version), run site_check and apply each finding's fix, then give the person a site_preview link. A build key never publishes: the person publishes with their own key. Start a new site from an approved starter (site_starters, site_create). Use the shared sq-btn / sq-container classes for buttons and widths that match the theme. Use whenever the user asks to 'build my website', 'make a site for my business', 'change the home page', 'redo the header', or 'start a site from a starter'."
---
# recipes/website-folder

Build or change a whole website as a **folder of plain files**: read it, edit it, check it, send the person a preview link. You never publish: the person does, with their own key.

Use this whenever the user asks you to "build my website", "make a site for my business", "change the home page", "redo the header", or "start a site from a starter".

## What the folder holds

| File | What it is |
|---|---|
| `site.html` | name, colours, fonts, logo, SEO defaults, analytics ids, the business's facts (address, phone, hours) |
| `header.html`, `footer.html` | the header and footer every page shows |
| `pages/<name>.html` | one page each; `pages/index.html` is the home page |
| `sections/<name>.html` or `.jsx` | your own sections, when no ready-made part fits |
| `PARTS.md`, `parts/` | the ready-made parts you may use (headers, galleries, booking, forms). Read-only |
| `AGENTS.md` | the rules for this folder. Read it, and `PARTS.md`, before your first change |

## Two keys, two jobs

| Key | Can |
|---|---|
| build key (`site:build`) | list, read, write, edit, check, preview, history, diff, settings, domains |
| publish key (`site:publish`) | everything above, plus publish, undo, publish-when-slow, submit a starter |

You hold the build key. A publish call with it is refused in the server's own words: stop, and give the person the preview link.

## The loop (MCP, `@spideriq/mcp` 1.113.0+)

```js
site_list({ label: "happy-paws" })                       // → folder_version: 17, the files
site_read({ label: "happy-paws", path: "pages/index.html" })
site_edit({ label: "happy-paws", path: "pages/index.html", base_version: 17,
  old_text: "Grooming in Miami Beach", new_text: "Calm grooming in Miami Beach" })
// → "Saved as folder version 18. Compile: pass. Not published."
site_check({ label: "happy-paws" })
// → "warn: folder version 18 (0 fail, 0 error, 5 warn, 2 info)" + findings, each with its fix
site_preview({ label: "happy-paws", path: "/" })
// → a link good for 15 minutes. Give it to the person. They publish.
```

On `fail` or `error`: apply each finding's `fix` word for word, save, check again. A save is never live.

## The same loop from a terminal (`@spideriq/cli` 1.92.0+)

```bash
spideriq site pull happy-paws        # copy the folder to ./happy-paws
# edit files with any tool
spideriq site push --note "calmer hero"
spideriq site check                  # exit 1 on fail or error
spideriq site preview                # give this link to the person
```

## Start from a starter

A starter is a finished, checked folder: pages, sections, pictures, colours and fonts, never another business's name, phone or address.

```js
site_starters({ niche: "pet-groomer" })
site_create({ label: "happy-paws", niche: "pet-groomer", starter: "groomer-classic" })   // nothing is published
```

To offer your own folder as a starter, the person runs `site_submit_starter` (it needs the publish key). A file that still holds this website's phone, email, address or link is refused with `422 starter.private_value`: write a made-up business in its place.

## Buttons and widths that match the site

Every page already loads a small shared stylesheet. In page HTML use its classes instead of writing your own button CSS:

```html
<div class="sq-container sq-container-md">
  <a class="sq-btn sq-btn-primary" href="/book">Book a visit</a>
  <a class="sq-btn sq-btn-secondary" href="/services">See prices</a>
</div>
```

`sq-btn-primary` fills with the theme's main colour, `sq-btn-secondary` is outlined. `sq-btn-sm` is smaller. Inside page text they are not underlined like links. They do **not** reach inside most components, which draw in their own private area: use the component's own settings there.

## Anti-patterns

- Publishing, or asking for the publish key. The person publishes.
- Writing to `PARTS.md` or `parts/`: `409 folder.read_only`. Write a section in `sections/` instead.
- Writing without `base_version`, or ignoring `409 folder.stale_version`: read again, then write.
- One huge page file: a text file over 256 KB is `413 folder.too_large`. Move a section into `sections/`.
- Telling the person a site is done before `site_check` passes.

Full reference: https://publish.spideriq.ai/docs/mcp-reference/site-tools · https://publish.spideriq.ai/docs/cli-reference/site · how it works: https://publish.spideriq.ai/docs/websites-by-agent/overview
