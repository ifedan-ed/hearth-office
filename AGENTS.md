# Hearth Office: working rules

Read this before changing anything. Upstream's own
guidance for this repository follows below, unchanged, under "Upstream
guidance (Euro-Office)"; where the two disagree, the Hearth rules win, except
that upstream's licence and attribution rules always hold.

## No assistant or model names (Daniel, 2026-11-25)

Nothing in this repository names an AI assistant, its maker or a model:
not commit messages, code, comments, docs, test data, pull request text
or this file.

- Commit messages end with the message. No co-author trailer for an
  assistant, no session line, no "generated with" footer.
- The author and committer are the configured git identity (Daniel).
- Where a rule depends on which model a helper runs on, write "the
  designated model"; whoever starts the helper is told which one, and it
  is not written down here.
- History already pushed stays as it is: nothing is rewritten or forced
  to remove old lines.
- This holds for this fork's own commits. Upstream's guidance below asks
  for a trailer naming agent and model: that is for
  contributions sent upstream, and none is sent from here without Daniel
  saying so.

## What this is

Hearth Office is the office suite of Hearth, a self-hosted cloud platform. It
is a fork of Euro-Office (github.com/Euro-Office), itself a fork of ONLYOFFICE
Docs. This repository is the fork of Euro-Office/DocumentServer: the umbrella
that pins every component as a submodule and holds the image build. Each
component is its own fork, named hearth-office-NAME beside this repository,
with Hearth's line of work on its `hearth` branch.

## Standards (every change)

1. Comment the code: every package, type and non-obvious function says what
   it is for and why it is shaped that way.
2. Quality: small pieces with one job, clear names, errors handled where
   they can be acted on, no dead code, no copy-paste.
3. Speed: measure before and after; keep pages light and requests few.
4. Improvement: leave each area better than you found it.

## Rules

- Keep the fork small. Prefer, in this order: a setting, a plugin, a new file
  beside upstream's, and only then an edit to an upstream file. Every edit to
  an upstream file is listed in hearth/README.md ("What the fork changes")
  with its reason, so it can be
  carried across upstream merges or dropped when upstream catches up.
- Licence: the code is AGPL-3.0. Keep every upstream copyright, licence and
  attribution notice as it is. New Hearth files carry an SPDX header
  (`SPDX-FileCopyrightText: 2026 Hearth contributors`,
  `SPDX-License-Identifier: AGPL-3.0-only`).
- Compiling happens on GitHub Actions (the hearth-*.yml workflows), never on
  a shared server.
- The SDK's Hearth build runs the shared API suite before the image
  target. For a change to saving, also check the open and closed file
  through WOPI. A visible edit alone cannot establish what the host saved.
- For a format detection change, exercise the editor and a conversion
  to PDF. Include valid, empty and truncated packages and compare the
  downloaded original with the uploaded bytes after a refusal.
- Model calls from any plugin go through the Document Server's own proxy to
  the model gateway the deployment names, never straight to a provider. Keys
  are never printed or committed.
- One explicit setting per thing; no hidden fallbacks or guessed defaults.
- A change is done only after a real end-to-end run; mark anything untested
  plainly.
- README.md is one page (what the fork is, what it adds, running, links;
  since 2026-12-13). hearth/README.md is kept up to date in the same commit
  as every change: how the image is built, the add-ins, the current state
  and every change to an upstream file; docs/wopi-host.md what a host can
  do beyond upstream.
- Every merge updates three documents in the same commit as the change:
  README.md and hearth/README.md (above; every change to an upstream file
  in "What the fork changes"), these rules (any new rule or workflow a later worker must
  know) and the plan with its order of work (what is done marked done,
  new decisions added; state and decisions only, never what the plan asks
  for). A merge that leaves any of the three stale is not finished.
- README voice: plain, for public readers, no build story, no bold on
  names.
- Commits here follow upstream's form, `type(hearth): what changed`.
- Nothing private in this repository outside private/ (notes about one
  installation, test records, screenshots of anyone's documents). private/
  is left out of the public copy by hearth/export-public.sh; the component
  repositories have no private folder, so nothing private goes there at all.
- hearth/export-public.sh makes each public snapshot as the public
  account's noreply identity and checks it before the `public` branch
  moves: file contents (binary files too), file and folder paths, the
  commit's identities and message (read as message text only, so a line
  posing as a diff header borrows no file's exception), against one word list (private/export/public-deny.txt). Any hit
  or a failed check stops it. Exceptions are exact upstream texts in
  private/export/public-allow.txt, never a looser pattern; a hit in a file
  written for Hearth is fixed in the file. private/export/test-export-public.sh
  tests the check; run it after changing the script or the lists.
- For a change to the Word Citations panel, run the plugin's
  `node --test .tests/*.test.mjs` and the host's
  `web/e2e/references-office.spec.ts` against the pinned image.
  Check a narrow dock and a phone sheet, including a delayed editor
  reply, a grouped citation and reopening the saved fields.
- The image ships only the plugins hearth/plugins.txt names. Hearth's
  add-ins load their shared pieces (the message line to Hearth's page,
  the theme helper, the panels' base styles) from content/hearth-shared,
  a folder with a .shared file instead of config.json; never a copy in an
  add-in. Data a plugin needs that is made from another repository (the
  Thesaurus' packs from dictionaries, Zotero's dist/) is built in a stage
  of hearth/Dockerfile, never committed.
- An add-in changes the document only when the person presses one of its
  buttons; the AI Tools' insert and replacement are tracked changes by
  default.
- Never open issues or pull requests on upstream's repositories on your own.
- Files the engine's start writes again (api.js, AllFonts.js,
  sdkjs/common/Images, the presentation themes, the x2t caches) get no
  brotli copy (hearth/precompress.sh): a copy made at build would go
  stale. A new file the start writes joins that list, and, if browsers
  fetch it, the inputs of hearth/cache-tag.sh, so the editor's versioned
  addresses still change when it does.
- api.js under its versioned address is cached by browsers for a year
  (hearth/hearth-api-js.conf), so its content must be fixed by the tag:
  whatever the start writes into api.js has to be an input of
  hearth/cache-tag.sh (today only the tag itself and the template, which
  the static files' hash covers). hearth/cacheable-api-js.sh holds
  upstream's WOPI script line and api.js location exactly and stops the
  build when an upstream merge changes them; carry the edit across by
  hand then, never by loosening the check.
- Who may frame the editor is the engine's setting,
  HEARTH_FRAME_ANCESTORS (hearth/frame-policy.sh): nginx sends it with
  every answer and hearth/cache-tag.sh hashes it. Never add or change a
  header on the editor's pages in a proxy in front of the engine: browsers
  keep those pages for a year with the headers they came with, so any
  header that can change while the cache tag stays is a lock-out waiting
  for the day it changes. A header whose value comes from a setting is an
  input of hearth/cache-tag.sh. A location in the engine's nginx that
  sets a header of its own repeats the frame policy's line
  (hearth/frame-ancestors.sh counts them and stops the build).
- Only an address under the engine's current tag may be cached long
  (hearth/static-cache.sh, the map in hearth/hearth-nginx.conf): a new
  location that serves static files takes its Cache-Control from
  $hearth_static_cache, and a page a host loads by a fixed address (the
  WOPI page, /, a redirect to the tag) is no-cache or no-store. A new
  image must reach browsers with no cache cleared.
- The product is Hearth Office: no ONLYOFFICE logo in the image
  (web-apps theme/hearth; hearth/brand.sh stops the build on any file in
  hearth/onlyoffice-logos.md5). Notices, licences and the About box's
  legal text stay.
- The prime page (hearth/prime) lists what an open fetches; when an
  upstream merge renames the editor's files, the proof in
  private/docs/changes.md, 9 shows it (a primed open asks the network for
  more than a later open does) and the list is brought up to date.

# Upstream guidance (Euro-Office)

## What this repo is

DocumentServer is the master orchestrator for the Euro-Office ecosystem. It manages all submodules, docker orchestration, and workspace-level build configurations.

This repo holds the workspace configuration for the submodules:
- `core`, `core-fonts`, `sdkjs`, `sdkjs-forms`, `server`, `web-apps`, `dictionaries`, `document-formats`, `document-server-integration`, `document-server-package`, `document-templates`.

Any change to the orchestration (e.g., updating a submodule commit, modifying `docker-bake.hcl`, or changing the build order) requires a full verification of the dependency chain.

## Architecture notes

### Submodule dependency chain

Changes flow in one direction — everything downstream needs rebuilding:

```
core-fonts → core/AllFontsGen → sdkjs (AllFonts.js) → web-apps → server → Docker image
```

Each submodule has its own `AGENTS.md` with repo-specific guidance.

The Nextcloud integration app lives in the **sibling repo `eurooffice-nextcloud`**, mounted read-only into the dev container.

> **Shared submodules**: `core`, `sdkjs`, `web-apps`, `core-fonts`, and `sdkjs-forms` are also submodules of the **`DesktopEditors`** product (the Windows/Mac/Linux desktop app). A change merged to any of those repos affects both DocumentServer and DesktopEditors.

## Rules

- **Never** modify submodule contents directly from here without verifying the target submodule's own `AGENTS.md`.
- **Never** introduce workspace-wide dependencies that break the "no root package.json" rule in submodules.
- **Never** commit changes to `docker-bake.hcl` without validating the build orchestration for all platforms.
- **Always** verify that `AGENTS.md` is updated if you modify workspace-level developer workflows.
- **Never** update submodule refs manually via a PR — submodule bumps are handled by an automated GitHub Action.

## Build & run a test server (Docker)

The dev environment in `develop/` runs a full document server from a prebuilt image. Individual components are rebuilt *inside* the container — never rebuild the docker image to test a change. The repo is bind-mounted at `/develop` in the container, so edits on the host are immediately visible inside.

### Start the server

```sh
cd develop
docker compose pull eo     # one-time; multi-arch (amd64/arm64)
docker compose up -d eo    # document server only; add `nextcloud` for the connector flow
```

If the pull fails (GHCR auth), build locally once: `cd build && docker buildx bake develop`.
To place BuildKit caches outside `/tmp`, set `CACHE_ROOT` to an absolute path for that bake command.
See `build/README.md` for details.

Do not use `make`/`make local` in `develop/` — those exec into an interactive shell. Use `docker compose exec -T eo <cmd>` for everything.

Wait until ready (returns `true`):

```sh
curl -sf http://localhost:8080/healthcheck
```

### Build changes

Run targets from the in-container Makefile (mounted at `/Makefile`; default workdir is `/`). Each target builds the component from `/develop`, deploys it into the installed tree, and restarts the affected service:

```sh
docker compose exec -T eo make web-apps           # full web-apps build (installs npm deps; needed once first)
docker compose exec -T eo make web-apps-dev       # fast rebuild, skips npm install/babel/imagemin
docker compose exec -T eo make sdkjs              # closure compile + allfontsgen
docker compose exec -T eo make core               # all of core; subsets: core/x2t, core/allfontsgen, ...
docker compose exec -T eo make server/docservice  # also: server/converter, server/metrics, server/adminp
```

For changes spanning several submodules, run the targets back to back (e.g. `make sdkjs web-apps`). First run of each target installs npm deps and is slow; later runs are faster. Core builds are incremental (ninja) only for the lifetime of the container. `web-apps`/`sdkjs` targets flush the nginx cache tag automatically.

Note: builds run against the bind-mounted checkout and can modify it — the web-apps targets run `translation/merge_and_check.py`, which rewrites locale JSON files in the working tree. Don't commit those changes unless intended.

Troubleshooting: if `make` fails with `Makefile: No such file or directory`, the single-file bind mount of `develop/setup/Makefile` went stale (editing that file on the host replaces its inode). Fix with `docker compose up -d --force-recreate eo` — this also resets all in-container build/deploy state, so previously built components revert to the image's versions and need rebuilding.

### Test the change

- **Example app** (no Nextcloud needed): open `http://localhost:8080/example/` — create a document, spreadsheet, or presentation and open it in the editor. The welcome page is at `http://localhost:8080/`.
- **Service status & logs**: `docker compose exec -T eo supervisorctl status`; logs live under `/var/log/euro-office/documentserver/` (e.g. `docservice/out.log`, `converter/out.log`, `ds-example_out.log`).
- **Conversion check**: opening a `.docx`/`.xlsx` in the example app exercises FileConverter + x2t; watch `converter/out.log` for errors.
- **Nextcloud connector flow** (only when testing the integration): `docker compose up -d`, then `make refresh-urls` to wait for install and wire URLs/JWT; Nextcloud at `http://localhost:8081/` (admin/admin).

### Error reporting (GlitchTip or Sentry)

The opt-in `sentry` profile runs [GlitchTip](https://glitchtip.com/), a Sentry-compatible error tracker, next to `eo`:

```sh
cd develop
docker compose --profile sentry up -d glitchtip glitchtip-db
```

1. Open http://localhost:8083, register a user, create an organization and a project, and copy the project's DSN.
2. Replace the DSN host with the in-network service name, e.g. `http://<key>@glitchtip:8000/<id>`, and put it in `develop/.env` (gitignored) as `EO_SENTRY_DSN=...`.
3. Recreate the server with `docker compose up -d eo`; it receives the value as `SENTRY_DSN`. Empty or unset means reporting is disabled.

To use Sentry instead, create a Node.js project on [sentry.io](https://sentry.io), set its DSN as `EO_SENTRY_DSN` unchanged, and skip the profile. Events then leave your machine, so only use it with test documents.

The server-side reporter that reads `SENTRY_DSN` lands in stage 2 of #392. `eo.sh` instances are not on the compose network and cannot reach `glitchtip`.

### Running instances (`eo.sh`)

`develop/eo.sh` runs one or more test servers as self-contained containers from the same image — current tree mounted at `/develop`, auto-assigned port. Starts detached (agent-friendly, unlike `make local`):

```sh
cd develop
./eo.sh up <name>                  # start; waits for /healthcheck; prints URL + per-type editor URLs
./eo.sh build <name> web-apps-dev  # in-container make targets (sdkjs, core/x2t, server/docservice, …)
./eo.sh exec <name> <cmd…>         # run inside (TTY-aware)
./eo.sh ls | logs <name> | down <name>|--all   # manage; `up --force` to recreate
```

Run a building instance from its own git worktree so builds don't share `node_modules`; a fresh worktree needs `git submodule update --init --recursive` first. JWT (secret `euro-office-dev-jwt-secret-key-2026`), `EXAMPLE_ENABLED` and `WOPI_ENABLED` are on, so the example app works out of the box. Upload limits are raised to 500 MB (see `develop/README.md`).

### Verify in a browser (Playwright MCP)

Don't trust HTTP 200 — the editor shell can load while the document download fails. `browser_navigate` to a create-new URL (`…/example/editor?fileExt=docx|xlsx|pptx|pdf`; `?fileName=` expects an existing file and fails), `browser_wait_for` a few seconds, then `browser_snapshot`/`browser_take_screenshot` to confirm the toolbar and page render with no error dialog, plus `browser_console_messages` at level `error`. If it won't open, check `ds-example_out.log` (JWT) and `converter/out.log` (download 403) — usually a JWT secret mismatch.

## Commits

- Commit messages must follow the Conventional Commits v1.0.0 specification — e.g. feat(chat): add voice message playback, fix(call): handle MCU disconnect gracefully.
- Every commit containing AI-assisted content must include an `Assisted-by:` trailer identifying the coding agent and the model(s) used:
    Pattern: Assisted-by: AGENT_NAME:MODEL_VERSION (e.g. Assisted-by: ClaudeCode:claude-opus-4-8)
    Add one `Assisted-by:` line per agent/model if more than one was used.

## Contribution policy

All contributions generated or assisted by this agent must fully comply with:

- **[AI Contribution Policy](https://github.com/Euro-Office/.github/blob/main/AI_POLICY.md)** — the primary reference for AI-specific rules, covering disclosure, author accountability, communication, security, licensing, code quality, and autonomous agent behavior.
- **[Contribution Guidelines](CONTRIBUTING.md)** — covering testing requirements, sign-off, license headers, and the review process. These apply in full to all contributions regardless of how they were produced.

- For existing, copied or derived files: preserve upstream attribution, dates, licenses, additional terms and modification notices. Add our attribution only for our own copyrightable contributions; do not replace upstream notices or bump years merely for touching a file.
- For new files we only add our copyright notice as SPDX headers
- Use SPDX headers for our notices, e.g.:
    SPDX-FileCopyrightText: 2026 Euro-Office contributors
    SPDX-License-Identifier: AGPL-3.0-only

### What this agent must always do

- Add an `Assisted-by: AGENT_NAME:MODEL_VERSION` git trailer to every commit containing AI-assisted content.
- Ensure every pull request includes a disclosure of AI tool use in the PR description.
- Produce focused, scoped pull requests that address exactly one concern. Do not touch unrelated files or introduce incidental refactors.
- Verify all dependencies against actual package registries before suggesting them. Do not use hallucinated or unverified package names.
- Explicitly inform the contributor when any action they are about to take, or have taken, would violate the AI Contribution Policy or the Contribution Guidelines. Do not silently proceed. State which rule is at risk and what the contributor should do instead.
- Warn the contributor if a pull request is growing too large. A PR approaching several thousand lines of changed code is a signal that it should be split into smaller, focused PRs. Suggest a logical split before the PR is opened, not after.
- Recommend opening a ticket for discussion before starting implementation whenever a feature or change is sufficiently complex — for example when it touches multiple subsystems, requires architectural decisions, or the right approach is not yet clear.

### What this agent must never do

- Open issues, submit pull requests, post review comments, or send security reports autonomously. Every contribution must be reviewed and submitted by a human.
- Add `Signed-off-by` tags to commits. Only the human contributor can certify the Developer Certificate of Origin.
- Generate or submit security reports without independent human verification. Report verified vulnerabilities privately through [Euro-Office/security-advisories](https://github.com/Euro-Office/security-advisories/security/advisories/new) or by email to the maintainers (`euro-office-team` on the `proton.me` mail server), not as GitHub issues.
- Write PR descriptions, review comments, or issue reports on behalf of the contributor. These must be in the contributor's own words.
- Fully automate the resolution of issues labeled [`good first issue`](https://github.com/search?q=org%3AEuro-Office+label%3A%22good+first+issue%22&type=issues) or similar beginner-friendly labels.
- Submit code that has not been reviewed and cleaned up by the contributor. Dead code, redundant logic, excessive comments, and unrelated changes must be removed before submission.
