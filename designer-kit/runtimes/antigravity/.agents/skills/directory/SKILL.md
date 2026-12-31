---
name: directory
description: "Build /directory/{category}/{city}/{listing} pages programmatically: create category → bulk-upsert listings (or import from IDAP) → deploy. Use for SEO directories with thousands of generated pages."
---
# recipes/directory

Build a programmatic-SEO directory — categories + per-city pages + individual listings — with SEO title/description templates that auto-interpolate `{category}`, `{city}`, and `{listing}`.

Two concepts, three URLs:

- **Category** (e.g. `plumbers`) — a vertical with SEO templates
- **Listing** — an individual business inside a category, tagged with `{city, state, country, ...}`
- URLs: `/{directory_base}/{category}` → cities list · `/{directory_base}/{category}/{city}` → listings · `/{directory_base}/{category}/{city}/{listing}` → detail
- `{directory_base}` defaults to `directory` and is **renamable per site** (see *Renaming the prefix* below), so do not hard-code `/directory/`

## The one-shot path (v2.89.0+)

### MCP — recommended

```
directory_create_category(
  name = "Plumbers",
  seo_title_template = "Best {category} in {city} | Your Brand",
  seo_description_template = "Compare top-rated {category} in {city}. Ratings, reviews, hours, directions."
)

directory_bulk_upsert_listings(
  category_slug = "plumbers",
  listings = [
    {
      name: "Aqua Fix",
      city: "Miami Beach",
      state: "Florida",
      phone: "+1-305-555-1234",
      website: "https://aquafix.example.com",
      rating: 4.7,
      review_count: 182,
      data: { hours: [{day: "Mon-Fri", open: "08:00", close: "18:00"}] }
    },
    // ... up to 5000 listings per call
  ]
)
```

Returns `{upserted: N, failed: 0, affected_cities: ["miami-beach-florida", ...]}`. No publish step (listings default to `status: "published"`). No deploy step — the public `/directory/*` routes render live.

### Import a niche from the site's own business data, page by page

If the account has run SpiderMaps, SpiderSite, SpiderCompanyData or SpiderPeople, the businesses are already stored and you do not need a file at all. The page cursor, the filters below and `directory_idap_category_values` ship in `@spideriq/mcp-publish@1.50.0+`, kitchen-sink `@spideriq/mcp@1.109.0+` and `@spideriq/cli@1.90.0+`.

**1. Pick the niche from the values the data actually carries.** Businesses label one trade several ways, so list the values first:

```
directory_idap_category_values(contains = "marketing", limit = 20)
# → { values: [{ value: "Marketing agency", count: 583 }, ...], truncated, cached }
```

Biggest first, at most 500 values, cached for ten minutes. CLI: `spideriq directory idap-categories --contains marketing`.

**2. Preview with a dry run.** It returns the counts and the businesses it would load, and writes nothing:

```
directory_import_from_idap(
  category_slug  = "digital-marketing",
  categories_any = ["Marketing agency", "Internet marketing service"],   # any of these values
  state          = "NY",               # "NY" or "New York"
  dry_run        = True
)
```

The filters combine with AND: `categories_any` (up to 500 values), `state`, `city_exact` / `cities` (exact town names; pair with `state`), `country_code`, `rating_min`. `city` is still a substring match (`"Chicago"` also matches Chicago Heights), so prefer `city_exact`.

**3. Walk it.** A call reads at most `limit` businesses (default and maximum 5000). When more match, the answer says `truncated: true` and carries `next_after` and `run_id`; send both back for the next page, and each business is read once. Close the run with `finish`:

```
directory_import_from_idap(category_slug = "digital-marketing", categories_any = [...], state = "NY")
# → truncated: true, next_after, run_id
directory_import_from_idap(category_slug = "digital-marketing", after = next_after, run_id = run_id)
# → ... until truncated: false
directory_import_from_idap(category_slug = "digital-marketing", run_id = run_id, finish = True, prune = True)
# → { finished: true, pages, source_rows, area, pruned }
```

Walk a big account one state at a time: one run per state keeps each finish inside its state.

It reads the store directly — no export step, no sync pipeline — and carries every column the data declares: into a typed column where one exists, otherwise into the listing's `data` object. Read `fields_mapped` in the response to see what landed.

### CLI

```bash
spideriq directory categories create \
  --name "Plumbers" \
  --seo-title "Best {category} in {city} | Your Brand" \
  --seo-description "Compare top-rated {category} in {city}. Ratings, reviews, hours."

spideriq directory listings import plumbers --file plumbers-miami.json
```

`plumbers-miami.json` is a JSON array of listing objects.

## URL structure

| URL | What it renders |
|---|---|
| `/directory/{category_slug}` | Category landing — grid of every city that has published listings |
| `/directory/{category_slug}/{city_slug}` | Listings in that city, sorted by rating DESC then review_count DESC |
| `/directory/{category_slug}/{city_slug}/{listing_slug}` | Single listing with contact info + hours + optional breadcrumbs |

**`city_slug` is auto-computed** as `LOWER(city + '-' + state)` with non-alphanumeric stripped. "Miami Beach" + "Florida" → `miami-beach-florida`. Don't manage city slugs by hand — the materialized view does it.

## SEO templates

The three placeholders are substituted server-side on every directory page:

- `{category}` — the category's display name (e.g. "Plumbers")
- `{city}` — the listing's city (e.g. "Miami Beach")
- `{listing}` — the listing's name (e.g. "Aqua Fix")

Example templates:

```
seo_title_template:       "Best {category} in {city} | Your Brand"
seo_description_template: "Compare top-rated {category} in {city}. Ratings, reviews, hours, directions."
```

Categories with listings, city pages with at least two listings, and every published listing land in `/sitemap.xml`, each with its own `<lastmod>`. A city page with a single listing stays out as a thin page. Past 45,000 addresses `/sitemap.xml` becomes a sitemap index over `/sitemap-{file}.xml` files (`directory`, `listings-1`, `listings-2`, … at 45,000 listings each). A site served by its **own** Cloudflare Worker gets the index only once that Worker forwards `/sitemap-*.xml`.

### What a listing page puts in `<head>`

A listing detail page hands `head.liquid` a `page` object, so a custom head snippet that reads `page.*` gets the listing, not the bare site name:

| Key | Value, first one that exists wins |
|---|---|
| `page.title` | the listing's name |
| `page.seo_title` | the listing's published AI title (`seo_title`) → the category's rendered `seo_title_template` → the listing's name |
| `page.seo_description` | the listing's published AI description (`meta_description`) → the category's rendered `seo_description_template` |
| `page.json_ld` | one `@graph` (a `LocalBusiness` from `schema_org`, plus an `FAQPage` from `faq`), only when the listing has published AI content; otherwise absent |

AI content comes from an Enrichment run that writes to the directory. It starts as a draft, and a draft never reaches the page: an unpublished listing renders the category's templates and no JSON-LD.

## Listing fields

Only `name` is required. Everything else shapes the page + the merge-tag pipeline:

| Field | Required? | Notes |
|---|---|---|
| `name` | ✓ | Display name |
| `slug` | — | Auto-generated from name if omitted |
| `description` | — | Rendered on detail page |
| `city`, `state`, `country` | — | Drives `city_slug` computation + sitemap grouping |
| `address`, `latitude`, `longitude` | — | Detail page + future map support |
| `phone`, `email`, `website` | — | Contact card |
| `rating`, `review_count` | — | Sort order on city page + ★ badge |
| `data` | — | Free-form JSONB. `data.hours: [{day, open, close}]` renders automatically. Anything else is available to custom templates. |
| `source_job_id` | — | SpiderIQ job UUID for provenance. Set this when importing from SpiderMaps so you can audit which campaign produced each listing. |
| `status` | — | `published` (default), `draft`, `archived` |

## Ecosystem integration

### IDAP dump → directory

IDAP stores every business SpiderIQ has seen. A single call dumps an entire IDAP result set into a directory category:

```
# 1. Run a SpiderMaps campaign — collect N businesses with full IDAP context
# 2. Transform the results into listing objects
# 3. One call:
directory_bulk_upsert_listings(
  category_slug = "plumbers",
  listings = idap_results.map(biz => ({
    name: biz.company_name,
    city: biz.city,
    state: biz.region,
    country: biz.country_code,
    phone: biz.phone,
    website: biz.website,
    rating: biz.rating,
    review_count: biz.reviews_count,
    source_job_id: biz.source_job_id,  # traceability
    data: { categories: biz.categories, pain_points: biz.pain_points }
  }))
)
```

### Merge tags do NOT work on directory pages

`{{ first_name }}`, `{{ company_name }}` and the rest are **lead-scoped to `/lp/` only**. They are built from a lead resolved by the `/lp/{page}/{identifier}` routes, and on every other route — directory pages included — they resolve to the canonical empty shape.

They do not error. They render as empty strings, silently, at HTTP 200. Use `listing.*` for the typed columns and `data.*` for whatever you stored in the listing's `data` object.

## Staleness — the one that bites

**Both import paths are an UPSERT and neither removes anything.** A business deleted from the source, or renamed so it derives a different slug, leaves its old listing published forever, and every re-import drifts the category further from its source. Nothing errors.

The fix is `prune`, and it is **off by default**. Prune on the **finish** of a run:

```
directory_import_from_idap(category_slug = "plumbers", run_id = run_id, finish = True, prune = True)
```

`prune` **archives** (`status: "archived"` — never deletes, and reversible with `directory_upsert_listing`) the listings this import owns that the run did not produce. On a finish it stays inside the run's state, city and country: a listing in another state stays published. Bulk-upserted listings are never touched. `dry_run = True` on the finish returns `would_prune` and changes nothing.

⚠️ **Older versions pruned the whole category.** Before the page cursor, `prune` with a filter archived every imported listing in the category that the filtered import did not produce, including those in other states. Now `prune` with a filter or a page cursor, outside a finish, is refused with a **422** that says why. A script that sent `prune = True` with `state` or `city` gets the 422 instead of the old archive: move `prune` to the finish call.

When it cannot prune safely it skips and names the reason in `prune_skipped_reason`:

| reason | why refusing is correct |
|---|---|
| `source_returned_no_rows` | an empty result is far more often a filter that matched nothing than a category that genuinely emptied. Pruning there would archive everything. |
| `source_truncated_at_limit` | the read hit `limit`, so "absent from this page" is a pagination artefact, not a deletion. Walk the pages and prune on the finish. |

A refusal is an **answer**, not a transient error: re-running unchanged refuses identically. Change the inputs.

There is no scheduler. Re-running the import is a decision someone makes.

## Renaming the prefix

`directory_base` defaults to `directory` and is a per-site setting:

```
template_update_config(directory_base = "ls")   →  /ls/plumbers/miami-florida/aqua-fix
```

The old `/directory/...` URLs keep serving as permanent **301** redirects and `sitemap.xml` switches to advertising only the new prefix. It is rejected if malformed, if it collides with a reserved namespace (`admin`, `api`, `blog`, `book`, `changelog`, `courses`, `dashboard`, `docs`, `f`, `l`, `lp`, `members`, `new`, `newsroom`, `press`), or if it collides with an existing page slug or collection address. The same list (plus the site's own directory folder) is refused as a collection address, with a 422 "is a reserved namespace".

🔴 **The rename is not atomic — do it and deploy in one operation.** The prefix is read from two places at different speeds: the API and `sitemap.xml` read a database column and move immediately, while the renderer reads a deploy-time config and only moves when you deploy. In the gap, the sitemap advertises addresses the site does not serve yet. Never rename while deploys are failing.

⚠️ Verifying a rename has its own trap: directory routes are cached for 60 seconds, so a path you probed *before* the rename returns its cached not-found afterwards. Wait out the TTL before believing it.

## Common variants

### Two things that make a directory quietly wrong

**An inconsistent `state` splits one city into two pages.** `city_slug` is derived server-side from each listing's city **and state**, so `New York` stored once as `NY` and once as `New York` produces both `new-york-ny` and `new-york-new-york` — two live pages competing for one city. Canonicalise `state` **before** importing; merging two slugs afterwards changes live URLs.

**A listing with an empty `city` appears on no city page at all.** It produces no city rollup, so the hub never lists it, yet it is still returned by `directory_list_listings` and still reachable at its own URL. Audit with `directory_list_listings` and compare against the hub, never the other way round — absence of a page is not absence of a listing.

### Bulk import from a file (CLI)

```bash
spideriq directory listings import plumbers --file ./exports/miami-plumbers.json
```

### Verify import

```
directory_list_listings(category_slug="plumbers", city="Miami Beach")
# → paginated result set, including your freshly imported rows
```

### Read options for your own front end

`directory_list_listings` and the public listings read take optional search and map options, for a site's own front end, an agent-built page or a Worker:

| Option | What it does |
|---|---|
| `q` | search the business **name**, 3 to 100 characters |
| `search` | 2 to 100 characters: **every** word must appear somewhere in the listing (name, city, state code or full name, address, description, category name, ZIP, services, subtypes, categories, brands, local tags, SEO summary). Never phone, email or website |
| `location` | 2 to 100 characters, split on spaces and commas: every part must appear in the city, state or ZIP (`"houston tx"`, `"77002"`) |
| `near`, `radius_km` | `"lat,lng"` and a radius up to 200 km (default 25): nearest first, each with `distance_km` |
| `bbox` | `"minLng,minLat,maxLng,maxLat"`, at most 5 degrees wide and tall; not with `near` |
| `facets` | `"category,state,city"`: counts per value, each ignoring its own filter |
| `fields` | `summary` (adds `photo_url`) or `points` (a map pin: ids, name, category, latitude, longitude, city, state, rating, review_count) |
| `after` | the previous page's `next_cursor`: walks every listing once |
| `updated_since` | what changed since a time, plus a `removed` list |

With none set, the answer is the old one. A refused option answers `422` with `error.code` `invalid_directory_query`, naming the option and its limit.

### Whole-site reads — counts and map pins in two calls

A page never lists every listing to build its counts or its map. Two cached reads answer both, each gzipped with an `ETag` (send it back as `If-None-Match`; an unchanged directory answers `304`):

```
directory_summary({ domain: "your-site.com" })
# → { version, totals: { listings, categories, cities, states },
#     categories: [{ slug, name, listing_count, city_count }], states: [...], cities: [...] }

directory_points({ domain: "your-site.com", state: "TX" })
# → { version, fields: ["public_id","slug","name","category_slug","lat","lng","rating"], total, points: [[...], ...] }
```

Over HTTP: `GET /content/directory/summary` and `GET /content/directory/points[?category=&state=]`. CLI: `spideriq directory summary <domain>` and `spideriq directory points <domain>`. Needs `@spideriq/mcp-publish` 1.52.0 or `@spideriq/mcp` 1.115.0.

### A finder out of the box — restyle it, do not build it

The default theme gives every directory finder pages under `/{directory_base}`: `/search?search=&location=`, `/near?near=lat,lng`, `/map`, `/state/{code}`, `/brands` (only when the site lists brands), `/l/{slug}-{public_id}` (a short link) and `/list-your-business`. Those words are page addresses, so a category cannot use them as its slug.

Restyle the finder with **settings, never a template**: `content_update_settings({ extensions: { directory: { ... } } })`. It takes `words` (the niche's nouns and headings, e.g. `listing: "gun range"`), `category_labels`, `brands`, `hero_chips`, `popular_searches`, `how_it_works`, `page_size`, `near_radius_km` (1 to 200), `distance_unit`, `map` and `signup_form_id`. A settings change needs no deploy. Once these settings exist, the category, city and listing pages also gain sort, filters, a map and nearby listings; without them they render as before.

A site built from pages and parts uses the eight directory parts instead: `sys-directory-search`, `-results`, `-filters`, `-card`, `-profile`, `-map`, `-near-me` and `-list-your-business`. Insert one with `page_insert_section({ page_id, component_slug, props })`.

A site that keeps its own copy of the directory templates keeps its old look until those copies are refreshed.

### Rebuild the city_stats materialized view manually

```
directory_refresh_stats()
```

Normally auto-refreshed on `directory_bulk_upsert_listings` success. Call manually if you've been hand-editing rows or importing via raw SQL.

### Let the businesses claim their listing

A business proves a listing is theirs on your site and becomes an owner. The claim door is public; the site is named by its host (or an `X-Content-Domain` header).

```
POST /api/v1/content/directory/claims {public_id, campaign?}         → 201 claim_id + routes
POST /api/v1/content/directory/claims/{id}/send-code {local_part}    → a 6-digit code to <local_part>@<the listing's own domain>
POST /api/v1/content/directory/claims/{id}/confirm {code, name}      → claimed: true
POST /api/v1/content/directory/claims/{id}/ask-team {name, role, callback_phone, email}  → your team decides
```

- The code goes only to an address **at the listing's own website domain**; with no domain, the business asks your team. The code works 10 minutes and 5 tries.
- The door is the API; ready-made claim screens for your site are coming. Until your site has a claim page, build one on these calls. An outreach link such as `/claim/<public_id>?c=<campaign>` holds no secret (pass the `c` value as `campaign`), so a forwarded link is harmless.
- The claimant becomes a member of the site and an owner. One business can have several equal owners; owners cannot remove each other.
- Your team's side, in the full `@spideriq/mcp` server (not `@spideriq/mcp-publish`): `directory_claims_list`, `directory_claim_approve`, `directory_claim_refuse` (the reason is emailed), `directory_listing_owners`, `directory_owner_remove`. The three writes preview first and act on a second call with `confirm_token`. CLI: `spideriq directory claims list|approve|refuse` and `spideriq directory owners list|remove`.

## When to use

- You have an SEO strategy around "best {category} in {city}" long-tail queries
- You've run a SpiderMaps/IDAP campaign and want the results to surface as a directory
- You're migrating a Yellow Pages-style site and need per-category + per-city pages + individual business details
- You want to reuse the SpiderPublish render pipeline (Liquid templates, theme, merge tags) for a directory product

## When NOT to use

- You have fewer than 20 listings — just make normal pages
- Your "listings" are actually products (SKUs) — use blog posts or a separate product model
- You need filtering the finder does not offer (price range, tag intersection). The finder pages search every word, near me up to 200 km, a map box and filter counts by category, state and city; for anything past those, pair with a dedicated search index.

## Anti-patterns

- DO NOT create a category per city ("plumbers-miami", "plumbers-austin") — one category spans all cities. The platform derives cities from the listings' `city` field.
- DO NOT manage `city_slug` by hand — the materialized view computes it. Editing it directly will desync from the index.
- DO NOT bulk-import more than 5000 listings per call — paginate. Transactions time out and you'll need to retry.
- DO NOT bypass the bulk endpoint for IDAP dumps — individual `directory_upsert_listing` calls for a 3000-row dump burns 3000× the API budget.
- DO NOT add listings to a category that doesn't exist — you'll get 404. Create the category first, then import.

## Files in this skill

- `SKILL.md` — this file
- `schema.yaml` — Tier 2 tool-sequence for MCP consumers

## See also

- [AGENTS.md → Content → Directory](../../../AGENTS.md)
- [recipes/bulk-media-upload](../bulk-media-upload/SKILL.md) — how to upload listing images
- [LEARNINGS.md → Content](../../../LEARNINGS.md#content) — gotchas
- [SpiderIQ `/content/help` → `build_a_directory`](https://spideriq.ai/api/v1/content/help?format=yaml)
- [SpiderIQ `/content/playbook` → `build_a_directory`](https://spideriq.ai/api/v1/content/playbook?intent=build_a_directory&format=yaml)
