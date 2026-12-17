# Cloudflare Pages -> Workers (static assets)

Runbook for moving each Cloudflare Pages project to a Worker without changing
its domain. The shared targets live in `antinvestor/common/Makefile.cloudflare`
(`cf-check`, `cf-deploy`, `cf-verify`, `cf-cutover`, `cf-pages-list`,
`cf-retire-pages`); include it in a repo Makefile:

```make
CF_WORKER_NAME   := thesa
CF_CONFIG        := ui/wrangler.jsonc
CF_ASSETS_DIR    := ui/build/web
CF_DOMAIN        := thesa-dev.stawi.org
CF_PAGES_PROJECT := thesa-dev
CF_MAKEFILE      := .tmp/Makefile.cloudflare
ifeq (,$(wildcard $(CF_MAKEFILE)))
  $(shell mkdir -p .tmp && curl -sSfL \
    https://raw.githubusercontent.com/antinvestor/common/main/Makefile.cloudflare \
    -o $(CF_MAKEFILE))
endif
-include $(CF_MAKEFILE)
```

## Credentials

Never commit the token. Export it in the shell or load it from the secret
store used by the repo:

```sh
export CLOUDFLARE_API_TOKEN=...   # rotate the token pasted into chat
export CLOUDFLARE_ACCOUNT_ID=c358ea38bde6fd03d13bf87068635230
```

Token permissions needed: Workers Scripts:Edit, Pages:Edit, Zone:Workers
Routes:Edit and DNS:Edit (the Worker custom domain creates the DNS record).

## Per-repo configuration

Set the variables before the include (or pass them on the command line).
`CF_ASSETS_DIR` defaults to `public`, or `$(UI_DIR)/build/web` when
`HAS_UI=true`. `CF_VERIFY_URL` defaults to `https://$(CF_DOMAIN)`.
`CF_ENV` defaults to `production` and selects the wrangler environment
(`wrangler deploy --env $(CF_ENV)`).

## Standard Worker layout

Every site has one Worker with two environments: `production` (the live
domain) and `dev` (the staging domain or a `workers.dev` name). The Worker
name matches the brand:

| Site | Worker | Dev Worker | Domains |
|---|---|---|---|
| stawi.org (website) | `stawi-org` | `stawi-org-dev` | stawi.org / staging.stawi.org |
| stawicv.com (opportunities) | `stawicv` | `stawicv-dev` | stawicv.com, www / - |
| thesa.stawi.org | `thesa` | `thesa-dev` | thesa.stawi.org / thesa-dev.stawi.org |
| antinvestor (service-fintech) | `antinvestor` | `antinvestor-dev` | - / - |

Shared settings live at the top level; each environment sets `name` and
`routes` (assets, `main` and `compatibility_date` are inherited):

```jsonc
{
  "name": "thesa",
  "compatibility_date": "2026-12-01",
  "assets": {
    "directory": "./build/web",
    "not_found_handling": "single-page-application"
  },
  "env": {
    "production": {
      "name": "thesa",
      "routes": [{ "pattern": "thesa.stawi.org", "custom_domain": true }]
    },
    "dev": {
      "name": "thesa-dev",
      "routes": [{ "pattern": "thesa-dev.stawi.org", "custom_domain": true }]
    }
  }
}
```

For Hugo output use `"directory": "./public"` and
`"not_found_handling": "404-page"` (`_headers` and `_redirects` in the assets
directory are still honoured). `wrangler.jsonc` paths are relative to the
config file, so either put the config at the repo root or adjust `directory`.
Copy `compatibility_date` from the Pages project being replaced.

## Migration order (safest first)

- [x] `thesa` (done 2026-12-16): Pages project deleted, `thesa.stawi.org` ->
      Worker `thesa`, HTTP 200.
- [ ] `website` (no domain): lowest risk, no cutover needed; just delete the
      unused Pages project with `make cf-retire-pages CONFIRM=1`.
- [ ] `stawi-org-staging` -> `staging.stawi.org`.
- [ ] `thesa-dev` -> `thesa-dev.stawi.org`.
- [ ] `stawi-org-production` -> `stawi.org` (production, after a quiet window).
- [ ] `opportunities-prod` -> `stawicv.com` (see blocker below).
- [ ] `antinvestor` / `antinvestor-dev` (no domain).
- [ ] `opportunities-dev`, `evmtaani`, `gof` (manual uploads, no source repo).

Run `make cf-pages-list` to refresh the inventory before each cutover.

## Procedure per project

```sh
make cf-check                     # config and assets exist
make cf-deploy                    # Worker only; Pages still serves the domain
make cf-verify                    # verify the Workers.dev URL if desired
make cf-cutover CONFIRM=1         # detach domain from Pages, deploy, verify
                                  # 200, delete the Pages project
```

`cf-cutover` refuses to run without `CONFIRM=1`. It detaches the custom domain
from the Pages project, deploys the Worker (which attaches the domain), polls
until the domain answers HTTP 200, and only then deletes the Pages project. If
deployment or verification fails, it re-attaches the domain to the Pages
project and exits non-zero.

Verify afterwards:

```sh
curl -sS -o /dev/null -w '%{http_code}\n' https://<domain>/
make cf-pages-list                # the retired project should be gone
```

## Known blockers / decisions

- `opportunities-prod` and `opportunities-dev` still rely on Pages Functions
  (server-rendered listing pages, sitemaps, redirects). A Worker port that
  keeps them is prepared in `stawi-opportunities/opportunities#454`
  (`worker/index.ts` shim); merge it before cutting those projects over.
- `stawi.org/website` uses `functions/api/contact.js`: `hugo.toml` sets the
  enquiry form endpoint to `/api/contact`. A pure assets-only Worker would
  break the form, so port the Function into the Worker entry point
  (`main` + `assets.binding`, fall back to `env.ASSETS.fetch(request)` for
  everything else) or deploy the endpoint separately.
- `website` and the manual-upload projects have no source repo in the
  workspace, so their Worker config must live next to whatever is uploaded.

## Rollback

- During `cf-cutover` (before the Pages project is deleted): automatic. A
  failed deploy or failed 200 check re-attaches the domain to the Pages
  project and exits non-zero.
- After cutover: roll the Worker back to the previous version with
  `npx wrangler deployments list` / `npx wrangler rollback [version-id]`
  (or `git revert` the config change and `make cf-deploy`). Keep the last
  Pages build artifact until the Worker has been observed for a day; the
  Pages project itself is gone once `cf-cutover` completes.
