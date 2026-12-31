---
name: members-gated-page
description: "Put a page behind a members login wall (Site Members — the site's OWN members, not the SpiderIQ dashboard). Every page has an access level: public (default) | logged_in (any member of this site) | group-restricted (named groups only). Set it with page_set_access (access + allowed_groups), ensure a login page on the SAME site uses auth_target=site_members (the member cookie is host-only ⇒ same-host sign-in), then publish + deploy so the Cloudflare edge enforces the gate, and visual-check (anonymous → redirected to /login; member → renders). Members / groups / invitations / SSO / Data Restrictions are managed in the dashboard Content → Users area. Use whenever the user asks for 'a members-only page', 'gate this page behind login', 'only logged-in users should see X', 'a client portal', or 'restrict this page to a group'."
---
# recipes/members-gated-page

Put a page behind a **members login wall** — the site's own members, not the SpiderIQ dashboard. This is SpiderPublish's "Site Members" (Softr-Users-class): a page can be `public`, `logged_in` (any member of this site), or `group-restricted` (members of named groups only).

Use this whenever the user asks for "a members-only page", "gate this page behind login", "only logged-in users should see X", "a client portal", or "restrict this page to a group".

## The two pieces

A members-gated site needs **two** things on the same site:

1. **A page with an access level** — set `access` to `logged_in` or `group-restricted` on the page you want to protect.
2. **A login page members can use** — an Authentication brick with `auth_target="site_members"` so a visitor has somewhere to sign in (see `recipes/build-a-login-page`).

The member session cookie is **host-only**: it is set on the site's own domain, so the login form must live on the **same site** as the gated pages. SpiderPublish wires the login brick to the page's own origin automatically when you leave `members_base` unset.

## Steps

```
# 1. Create (or pick) the page to protect
content_create_page(slug="portal", title="Client Portal")

# 2. Set its access level
#    public (default) | logged_in | group-restricted
page_set_access(
  page_id = "<portal page uuid>",
  access = "logged_in"
)
# For group-restricted, also pass the allowed group slugs:
# page_set_access(page_id=..., access="group-restricted", allowed_groups=["clients"])

# 3. Make sure a login page exists (auth_target = site_members)
#    See recipes/build-a-login-page — insert spideriq/auth-login with
#    auth_target="site_members" on a /login page of THIS site.

# 4. Publish + deploy so the edge picks up the gate
content_publish_page(id="<portal page uuid>")
content_deploy_production(confirm_token="<from dry_run>")

# 5. Verify the gate
content_visual_check(page_url="https://<site>/portal")
# Anonymous → redirected to /login (the gate works).
# A signed-in member → the page renders.
```

## The three access levels

| `access` | Who sees the page |
|---|---|
| `public` (default) | everyone — no gating, no overhead |
| `logged_in` | any signed-in member of this site |
| `group-restricted` | only members whose group is in the page's `allowed_groups` |

New pages are `public` by default, so adding members never changes a page you didn't explicitly gate.

## Managing members, profiles and the community

Your agent can now run members and the community itself. The tools are in **`@spideriq/mcp` 1.108.0** (the full MCP package from the SpiderIQ registry, see the Quick Start registry step), **not** in `@spideriq/mcp-publish`. On the command line, `@spideriq/cli` 1.89.0 has `spideriq members` and `spideriq community`.

| Area | Tools |
|---|---|
| Members (14) | `members_list` · `members_get` · `members_invite` · `members_approve` · `members_set_type` · `members_set_groups` · `members_ban` · `members_unban` · `members_delete_login` · `members_erase` · `members_profile_get` · `members_profile_set` · `members_profile_schema_get` · `members_profile_schema_set` |
| Community (18) | `community_settings_get` · `community_settings_set` · `community_comments_list` · `community_comment_hide` · `community_comment_unhide` · `community_comment_pin` · `community_comment_unpin` · `community_comment_delete` · `community_reports_list` · `community_report_resolve` · `community_ban_commenting` · `community_unban_commenting` · `community_bans_list` · `community_rooms_list` · `community_messages_list` · `community_message_hide` · `community_message_unhide` · `community_message_delete` |

- **Scopes.** Inviting and editing need a token with `members:write`, moderating needs `members:moderate`. A brand admin approves each scope. `members:read` is not enforced yet.
- **Preview first.** `members_ban`, `members_delete_login` and `members_erase` (and the community deletes and bans) return a preview and a `confirm_token` on the first call; only the second call with that token acts.
- **On the page.** Comments and likes are the `spideriq/community` component (put it in your post template once and every post gets it). Group chat is the `spideriq/community-chat` component ("Member chat rooms"): an All members room plus one room per member group, polled every 5 seconds.
- **Profiles.** `members_profile_schema_set` picks which People fields of your CRM make up a member profile; members edit theirs at `/members/profile` on the site.

## Anti-patterns

- **Putting the login form on a different host than the gated pages.** The member session cookie is host-only — a cross-origin login form silently fails to sign the visitor in. Keep the login page on the same site; leave `members_base` unset so the renderer wires it to the page's own origin.
- **Confusing `auth_target`.** For Site Members the login brick MUST use `auth_target="site_members"` — `auth_target="dashboard"` signs into the SpiderIQ dashboard, a different identity system that won't unlock your gated pages.
- **Forgetting to deploy.** The access level is enforced at the Cloudflare edge — it only takes effect after you publish the page and deploy the site.
- **Expecting one site's members to work on another.** Members are isolated per site by design; a member of site A cannot access site B.

Pairs with: `recipes/build-a-login-page` • `examples/members-gated-page.sh`
