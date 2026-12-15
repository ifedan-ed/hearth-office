<!--
SPDX-FileCopyrightText: 2026 Euro-Office contributors
SPDX-License-Identifier: AGPL
-->

# Hearth Office

Hearth Office is the office suite of Hearth, a self-hosted cloud platform. It
is a fork of [Euro-Office](https://github.com/Euro-Office), which is a fork of
ONLYOFFICE Docs. It edits Word, Excel and PowerPoint files in the browser,
with co-editing, and is hosted by Hearth through WOPI.

This repository is the fork of Euro-Office/DocumentServer. It pins every
component as a submodule and builds the Document Server image.

## Current state

As of 2026-11-30 (every add-in is in the image; their panels close with
their ✕ and Escape):

- The fork holds upstream's code at the commits between release v9.3.8 and
  upstream's main of 2026-11-23, with the changes listed under "What the
  fork changes": two fixes to the WOPI page and one to theme loading,
  one to the server's view-mode warning, two to add-in fields in sdkjs,
  Hearth's add-ins (AI Tools, Citations, Thesaurus, Spelling and grammar,
  Speech input), and a plugin SDK served by the server itself.
- GitHub Actions builds all of it: the core (1 h 19 min for the native code,
  8 minutes for the WebAssembly modules), sdkjs, web-apps, the server and
  the image, published as `ghcr.io/ifedan-ed/hearth-office:<tag>`.
- The image is tested through WOPI with a small test host and generated
  test documents: open, edit, save, co-editing with two browsers, versions
  kept by the host, conversion to PDF; a colour theme named by the host; a
  plugin that adds a toolbar tab and a side panel and inserts text at the
  cursor; the AI add-in answering through the server's own proxy.
- An editor kept ready (2026-11-29): a host can have the editor's
  application load before a document is chosen and hand it the open
  (hearth-standby.html, "For a WOPI host"); a warm open of a small
  document about 1.4 s instead of 2.2 s in the test setup.
- Fewer round trips in an open (2026-11-29): the WOPI page can come
  from the host in the editor kept ready's open message, and an editor
  that asks gets Editor.bin with its documentOpen message instead of
  fetching it; the font loader and the plugins' start no longer hold up
  the first drawing.

- Add-ins on phones (2026-12-14): the phone editors show an add-in's
  toolbar tab in their menu and its panel over the document, so
  Citations works on a phone. Since 2026-12-15 the spreadsheet and
  presentation phone editors list them too (AI Tools), and an add-in's
  button on one of the editor's own tabs (Spelling and grammar,
  Thesaurus, Speech input) is an entry of the menu by its own name. The
  phone menu has no Help entry when the theme names no help site, and the
  phone document editor has tracked changes as the desktop one does.

- Hearth Office branding (2026-12-07): the editors, the About box and the
  engine's own address show Hearth Office; the image carries no ONLYOFFICE
  logo. A new image reaches browsers without a cache to clear: only
  addresses under the current tag are kept long.

## The add-ins

Plugins in plain JavaScript that Hearth owns, in hearth-office-plugins under
`sdkjs-plugins/content`, built into the image (`hearth/plugins.txt` names
which).

Built:

- AI Tools (`hearth-ai`): an AI Tools tab and side panel in the
  document, spreadsheet and presentation editors: a chat beside the
  document, and quick actions (summarise, rewrite, simplify, expand,
  proofread, translate, suggest a title, key points, contents, draft,
  explain a formula, notes to slides), with a model picker. Every answer
  is shown first and goes into the document only when accepted, in a
  text document as a tracked change. Its requests go to the host page
  (option `hearthOrigin`), which answers through its own model proxy; the
  browser holds no key. Only the tab loads with the document; the rest on
  the first click.
- Thesaurus (`hearth-thesaurus`): synonyms from the Collaboration tab and
  the right-click menu, from the OpenOffice and LibreOffice thesauruses
  in the image (`hearth/thesaurus.txt` lists the data packs; English
  first). Offline.
- Spelling and grammar (`hearth-proofing`): a Collaboration tab button and
  a side panel listing what the host's LanguageTool server finds, each
  fix put in at its place; asked through the host page.
- Speech input (`hearth-speech`): a Home tab button; the host page records
  and recognises, the add-in types the words at the cursor.
- `hearth-shared`: not a plugin, the message line to the host page, the
  side panel (opened by an add-in, closed by its ✕, Escape in it or the
  add-in), the theme helper and the panels' base styles the add-ins share.
- Every add-in panel closes with its ✕ and with Escape; closing Speech
  input's lets go of the microphone at once.
- References (`hearth-references`): a References tab in the document
  editor that cites from the host's reference libraries and PubMed (its
  Cite tab browses every library the person can read, with collections,
  Unfiled and the document's own works, a page at a time; PubMed papers
  can be saved and their abstracts read), keeps
  the bibliography in the document's citation style (Edit citation,
  Bibliography, Refresh, Style, Citations), and stores every citation in
  Zotero's own Word field format (`ADDIN ZOTERO_ITEM CSL_CITATION`,
  `ADDIN ZOTERO_BIBL`, the `ZOTERO_PREF_n` document properties), so a
  paper stays live for co-authors who use Zotero. Searching and formatting
  are the host's: the add-in posts its requests to the host page at the
  origin given as the plugin option `hearthOrigin`, and shows no tab
  without it.

Upstream's, shipped: the Zotero tab (changes.md, change 8) and the Photo
Editor (crop, rotate and adjust a picture in the document, in the browser;
its usage report to Google Analytics switched off). None of
upstream's other plugins is in the image.

Planned:

- Hearth's name and mark on the editor's loading screen and About box.

## For a WOPI host

Five things differ from upstream:

- Theme. A host can make a colour theme of its own the default: put the
  theme's JSON file in the themes folder
  (`web-apps/apps/common/main/resources/themes`) and send its id as
  `editorConfig.customization.uiTheme` in the `docs_api_config` form field.
  Upstream's page discarded that value, and the editor did not load such a
  theme's colours at start. A theme a person picks in View, Interface theme
  is remembered by their browser and comes first. The address parameters
  `thm=1` and `thm=2` still pick the stock light and dark themes.
- Loading. `App_LoadingStatus` is posted twice: with `Status: "Frame_Ready"`
  when the editor's shell is up, and with `Status: "Document_Loaded"` and
  `DocumentLoadedTime` when the document is drawn. Upstream posted
  `Document_Loaded` at the first moment.
- Preparing the editor. A host can frame
  `/web-apps/apps/api/documents/hearth-prime.html?kinds=word,cell,slide&ui=main&lang=en&host=<its origin>`
  hidden (`ui=mobile` for the phone editor), before anyone opens a
  document. The page lets the editor's service worker fetch the editor for
  those kinds, pauses while the tab is hidden, and posts
  `{"hearthPrime":"done","version":...,"cached":n,"fetched":n,"failed":n}`
  (as a JSON string) to `host` when it is finished. Deciding whether to
  prime at all (the person's connection, data saver) is the host's job.
- An editor kept ready. A host can frame
  `/web-apps/apps/api/documents/hearth-standby.html?host=<its origin>`
  hidden while the person is among their files. The page posts
  `{"hearthStandby":"loaded"}`; the host answers
  `{"hearthStandby":"prepare","action":...,"config":...,"fileType":"docx"}`
  with the WOPI edit action for that type and the `docs_api_config` its
  opens post, and the page loads the editor's application and posts
  `waiting` (then `ready`). To open a document of that type for editing,
  the host posts `{"hearthStandby":"open","action":...,"fields":{...}}`
  (the same form it would post into a frame) and shows the frame: the page
  posts the form to the engine, runs the WOPI page it gets back, and from
  then on is that page, with every WOPI message as there. It posts
  `failed` when it cannot (the engine was updated since it loaded, or did
  not answer with its page); the host then opens the document in a frame
  of its own. A page is used for one open. The open message may carry
  `"page"`: the WOPI page itself, which the host fetched by posting the
  same form to the engine from its own server (with the engine's public
  address as `X-Forwarded-Host` and `X-Forwarded-Proto`); the page then
  runs that copy, with the same checks, and posts nothing to the engine.
- Converting ahead. A host can `POST /hearth/prepare` (JSON `wopisrc`,
  `access_token`, `access_token_ttl`, signed as a ConvertService request
  is) when a document is uploaded or changed. The server converts it for
  the editor at low priority, as the first open would, and the next open
  of that version starts without waiting for the converter. The answer is
  `{"result":..., "ms":...}`: `prepared`, `kept` (already converted for
  this version), `busy` (open now, or a save pending: nothing done),
  `queued` (still converting after 90 s), `skipped` (not a document,
  workbook or presentation, or empty) or `failed`. If the file changes
  before it is opened, the open converts the new version as usual.

## Repositories

| Repository | Upstream | What it is |
| --- | --- | --- |
| hearth-office | DocumentServer | This one: the submodule pins and the image build |
| hearth-office-core | core | C++: the file converter, fonts, rendering, WebAssembly modules |
| hearth-office-core-fonts | core-fonts | Fonts shipped with the server |
| hearth-office-sdkjs | sdkjs | The editors' engine in JavaScript |
| hearth-office-sdkjs-forms | sdkjs-forms | Fillable forms |
| hearth-office-web-apps | web-apps | The editors' interface |
| hearth-office-server | server | Co-editing, conversion and WOPI services |
| hearth-office-dictionaries | dictionaries | Spelling dictionaries |
| hearth-office-document-templates | document-templates | Blank files for "new document" |
| hearth-office-document-formats | document-formats | The list of file types |
| hearth-office-document-server-package | document-server-package | Packaging scripts |
| hearth-office-document-server-integration | document-server-integration | The example host used in tests |
| hearth-office-plugins | plugins | The plugin collection and the plugin SDK; Hearth's add-ins |

Hearth's work is on the `hearth` branch of each repository. Upstream's
history is kept whole underneath it.

## Building

Nothing is compiled by hand. Two workflows do the work:

1. `Hearth core` in hearth-office-core compiles the C++ core and its
   WebAssembly modules and publishes the output as
   `ghcr.io/<owner>/hearth-office-core:<tree>` and
   `ghcr.io/<owner>/hearth-office-core-wasm:<tree>`, where `<tree>` is the git
   tree of the core sources. A tree that is published is not built again. A
   first build can outlast the six hours a hosted runner allows; the compiler
   cache is saved when it does, and running the workflow again finishes it.
2. `Hearth Office image` here builds sdkjs, web-apps, the server, the example
   host and the Document Server image with upstream's own bake file
   (`build/docker-bake.hcl`, target `standalone`), takes the core output from
   step 1, adds Hearth's layer (`hearth/docker-bake.hcl`, target `hearth`)
   and pushes `ghcr.io/<owner>/hearth-office:<tag>`.

The layer (`hearth/Dockerfile`) puts the plugins named in
`hearth/plugins.txt` and the plugin SDK into the server's `sdkjs-plugins`
folder. `hearth/install-plugins.sh` does the copying and points every plugin
page at the SDK the server itself serves (`sdkjs-plugins/v1`) instead of
https://onlyoffice.github.io, where upstream's pages load it from; it stops
the build if a page would still load a script or stylesheet from another
site. To ship another plugin, add its folder name to `hearth/plugins.txt`.

sdkjs, web-apps and server each have a `Hearth build` workflow that checks
the repository still builds inside the image.

## Running

    docker run -d -p 127.0.0.1:8080:80 \
      -e JWT_SECRET=<a long secret> -e WOPI_ENABLED=true \
      ghcr.io/<owner>/hearth-office:latest
    curl -sf http://127.0.0.1:8080/healthcheck

The settings are upstream's; see `build/README.md`.

## What the fork changes

Every difference from upstream, so each can be carried across merges, or
dropped if upstream changes the same thing. Nothing is sent upstream: the
fixes are kept in this fork.

| Where | Change | Why |
| --- | --- | --- |
| hearth-office: `.gitmodules` | Submodule addresses are relative (`../hearth-office-NAME.git`) | Build from the forks |
| hearth-office: `AGENTS.md` | Hearth's rules above upstream's text | Working rules for the fork |
| hearth-office: `hearth/` (new folder) | The public-copy script, which checks each snapshot for private words before it is published; the image layer that installs plugins (`Dockerfile`, `docker-bake.hcl`, `install-plugins.sh`, `plugins.txt`) | Hearth's own additions; upstream's image ships no plugins |
| hearth-office: `.github/workflows/hearth-image.yml` (new file) | The image workflow | Builds on hosted runners |
| hearth-office: `.gitmodules`, `.dockerignore` | The plugins repository is a submodule at `plugins`, left out of the main build context | The image layer needs it pinned like every other component |
| core: `.github/workflows/hearth-core.yml` (new file) | Builds and publishes core | Builds on hosted runners |
| sdkjs, web-apps, server: `.github/workflows/hearth-build.yml` (new file) | Build check | The same |
| web-apps: `apps/api/wopi/editor-wopi.ejs` | The host's `customization.uiTheme` is kept; `thm=1`/`thm=2` are applied after the merge and only when present | A host could not make its own theme the default: the page overwrote it with undefined. A plain bug in upstream's page |
| web-apps: `apps/common/main/lib/controller/Themes.js` | A theme from `themes.json` that the editor starts with is applied in full | It was given its name but not its colours, which were written only when it was picked from the menu |
| web-apps: the same file | `App_LoadingStatus` says `Frame_Ready` at onAppReady and `Document_Loaded` at onDocumentReady | `Document_Loaded` was sent when the shell was up, seconds before the document was drawn |
| web-apps: `apps/common/mobile/utils/keysAfterModals.js` (new file), the document, spreadsheet and presentation editors' `mobile/src/controller/Main.jsx` | The phone editors turn key events back on when the last sheet, popover, popup or dialog closes | They were turned off when one opened and never on again: after the formatting sheet, the caret came back but every key was dropped |
| web-apps: `apps/common/mobile/lib/controller/pluginPanels.js` and `apps/common/mobile/lib/view/PluginTabItems.jsx` (new files), `apps/common/mobile/lib/controller/Plugins.jsx`, the document, spreadsheet and presentation editors' `mobile/src/view/settings/SettingsPage.jsx` | The phone editors start the add-ins the configuration names to autostart, list an add-in's toolbar tab in their menu (its buttons in an action sheet), list a button an add-in puts on one of the editor's own tabs as an entry by its own name (pressed at once, its label updated), and show its windows and panels as a popup over the document | The phone editors have no tabbed toolbar and ignored add-in windows, so an add-in such as Citations could not be reached from a phone; Spelling and grammar, Thesaurus and Speech input sit on the desktop's Review and Home tabs, and the spreadsheet and presentation phone editors listed no add-in at all |
| web-apps: the document editor's `mobile/src/controller/Main.jsx` | The phone document editor takes review from edit when the host names none, as the desktop editor does | A WOPI host that sends no UserCanReview left phones with no Track Changes, Accept All or Reject All |
| web-apps: the four editors' `mobile/src/view/settings/SettingsPage.jsx` | The phone menu shows Help only when the theme names a help site (`help_url`) | Help opened `/mobile-applications/...` on the engine's own address, a page that does not exist, with Hearth's theme (no help site) |
| server: `DocService/sources/hearthPrepare.js` (new file), `server.js` (the route), `wopiClient.js` and `DocsCoServer.js` (exports) | `POST /hearth/prepare` converts a document for the editor ahead of its open, with upstream's own open steps (CheckFileInfo, the edit session's key, the cache check, the task row and an unlock marker, the open task at low priority) | The first open of each version of a file waited for the converter: 0.2 to 0.9 s on a busy server, more for big workbooks |
| server: `DocService/sources/wopiClient.js` | The "opened in view mode" warning is raised only when the edit action was asked for and refused (the file's rights, or a lock), not when the host opens a file through the view action | Every reader of a read-only share or link was shown a warning about something the host had chosen |
| hearth-office: `hearth/prime/` (new folder), `hearth/Dockerfile` | `hearth-prime.html` and its script, installed beside `api.js`: a host frames the page hidden, and the editor's own service worker fetches the editor's code and base fonts for the kinds named, plus what this browser used under the previous version | The first open of a document downloaded the whole editor (about 23 MB) before showing it; primed, it is as fast as a later open |
| web-apps: `apps/api/documents/api.js` | `DocsAPI.DocEditor.standby(placeholderId, config)` loads the editor's application ahead, for a configuration without a document; a `DocEditor` made later on that placeholder takes the frame when its own address would be the same, and says "application ready" for it | Loading the application was most of a later open's time on a person's computer (0.5 to 0.9 s) |
| hearth-office: `hearth/standby/` (new folder), `hearth/Dockerfile` | `hearth-standby.html` and its script, installed beside `api.js`: a host frames the page hidden, it keeps an editor ready for one file type, and when the host hands it an open request it posts it to the engine and runs the WOPI page it gets back in place, so the editor kept ready opens the document | A later open of a small document on a computer took about 2 s; with the editor kept ready, about 1 s |
| hearth-office: `hearth/standby/hearth-standby.js` | The open message may carry the WOPI page the host fetched from its own server, run as the page's own fetch would be | One round trip less on an open in the editor kept ready |
| server: `DocService/sources/hearthBin.js` (new file), `canvasservice.js` (the documentOpen reply), `DocsCoServer.js` (auth) | An editor whose auth carries `hearthBin: "gzip"` gets Editor.bin gzipped as a binary attachment of its documentOpen message (up to 4 MB raw, 1 MB compressed; the addresses are still sent) | The editor fetched Editor.bin after documentOpen: one more round trip before the document could be laid out |
| sdkjs: `common/docscoapi.js`, `common/apiBase.js`, `common/editorscommon.js` | The auth asks for `hearthBin` where the browser has DecompressionStream, and the open uses the attached copy (on a failure to read it, the address, logged) | The same |
| sdkjs: `common/GlobalLoaders.js`, `common/Drawings/Externals.js` | The font loader checks its list as soon as a font file arrives, not only every 50 ms | A document's open waited up to one 50 ms tick for fonts the service worker returns in a few milliseconds |
| web-apps: `apps/common/main/lib/controller/Plugins.js` | The plugins load when the page is idle after the document is ready (requestIdleCallback, at most 1.5 s later), not while it is first drawn | Their list, configurations, frames and start-up took the main thread during the first drawing and held back the "document ready" message to the host |
| hearth-office: `hearth/precompress.sh`, `hearth/hearth-nginx.conf`, `hearth/Dockerfile` | Brotli copies (quality 11) of the static files, served by nginx's `brotli_static` (Ubuntu's module for the image's nginx) | The editor's scripts and font engine a third smaller than compressed on the fly |
| hearth-office: `hearth/cache-tag.sh`, `hearth/Dockerfile` (edits the installed `documentserver-flush-cache.sh`) | The tag in the editor's versioned addresses is a hash of what is served (the image's static files, the generated font list, the themes), not of the minute the engine started | Every restart moved every address, so every browser's cached editor was thrown away |
| hearth-office: `hearth/cacheable-api-js.sh`, `hearth/hearth-api-js.conf` (new files), `hearth/Dockerfile` (edit the installed `editor-wopi.ejs` and `ds-docservice.conf`) | The WOPI page loads `api.js` without the file in its query, nginx writes the current tag into its address, and `api.js` under the current tag is cached for a year (immutable); under any other tag it is refused, and the unversioned address stays no-store | Every open fetched `api.js` again (no-store, and a different address per file): one round trip on a later open |
| hearth-office: `hearth/frame-policy.sh`, `hearth/hearth-frame.conf`, `hearth/frame-ancestors.sh` (new files), `hearth/cache-tag.sh`, `hearth/hearth-api-js.conf`, `hearth/Dockerfile` (edits the installed `documentserver-flush-cache.sh` and `ds-docservice.conf`) | The engine itself says which sites may frame the editor: `HEARTH_FRAME_ANCESTORS` (the host's origins) is sent with every answer as `Content-Security-Policy: frame-ancestors 'self' <origins>`, and the cache tag hashes it | Browsers keep the editor's pages for a year, each with the header it came with. When the header was added by a proxy and the host's address changed, every browser that had used the editor showed its kept page with the old header and refused the frame |
| web-apps: `theme/hearth` (new folder), `.docker/web-apps.bake.Dockerfile` (`THEME=hearth`) | The editors are built with the Hearth Office theme: the name in titles and the About box, the Hearth Office logo under every stock logo file name (desktop, phone, embedded and forms editors), the favicon, no outside links; the About box keeps the copyright, origin and trademark notice, the licence, the Section 7(a) warranty term and the CC BY-SA credits | The product is Hearth Office; no ONLYOFFICE logo is shown anywhere |
| web-apps: `build/scripts/deploy-theme-images.js` | A theme's embed logo also replaces `common/embed/resources/img/logo.svg`, and a theme's `assets/favicon.ico` each editor's favicon | Both kept ONLYOFFICE's pictures whatever the theme |
| web-apps: `build/about-html.mjs` | A theme's `about.json` may name `licenceUrl`; without `sourceUrl` the build commits are shown as text | The About box linked commits and the licence under a repository address that does not exist for this fork |
| hearth-office: `hearth/static-cache.sh` (new file), `hearth/hearth-nginx.conf`, `hearth/hearth-api-js.conf`, `hearth/Dockerfile` (edits the installed `ds-docservice.conf`) | The editor's static files are kept for a year only under the current tag; without the prefix they are revalidated on every use (no-cache), under any other tag never kept (no-store); the redirect from an unversioned address to the current tag and the WOPI page are no-store | A file asked for without the prefix or under an old tag was kept for a year with the content of the day, so a new image could need a browser's cache emptied |
| hearth-office: `hearth/root/`, `hearth/root-page.sh` (new), `hearth/Dockerfile` (edits the installed `ds-docservice.conf`; removes the welcome folder's install guides) | `/` is a plain Hearth Office page with status 200 and no links; `/favicon.ico` the editors' favicon | `/` redirected to upstream's welcome page, which links the admin panel and the example |
| hearth-office: `hearth/brand.sh`, `hearth/onlyoffice-logos.md5` (new files), `hearth/Dockerfile` | The switched-off admin panel's logos and favicon and the welcome folder's favicon are replaced by Hearth Office's; the build stops if any file in the image is one of ONLYOFFICE's logos | No ONLYOFFICE logo in the image |
| hearth-office: `hearth/Dockerfile` (edits the installed `nginx.conf`) | `worker_rlimit_nofile 65536` and `NGINX_WORKER_CONNECTIONS=8192` | 768 connections per worker refused editors past about 380 |
| hearth-office: `hearth/install-plugins.sh` | An add-in without translations gets `translations/langs.json` with `[]` | The plugin SDK asked for two missing files per add-in on every open |
| hearth-office: `hearth/fonts/caladea` (new folder), `hearth/Dockerfile` | The image's Caladea is replaced by the current release (fonts-crosextra-caladea 20200211, SIL OFL 1.1) | Upstream's core-fonts has Caladea's 2015 release, 5.6 % wider than the current one and than Cambria it stands in for: headings in Cambria laid out to fit in PowerPoint and LibreOffice ran out of their boxes here |
| plugins: `sdkjs-plugins/content/hearth-ai` (new folder) | AI Tools | The add-in above |
| plugins: `sdkjs-plugins/content/photoeditor/index.html`, `scripts/hearth-no-usage-report.js` (new file) | The TOAST UI libraries' usage report switched off globally | Its colour picker reported each use to Google Analytics |
| plugins: `sdkjs-plugins/content/hearth-thesaurus`, `hearth-proofing`, `hearth-speech`, `hearth-shared` (new folders) | Thesaurus, Spelling and grammar, Speech input, their shared scripts | The add-ins above |
| hearth-office: `hearth/thesaurus.txt` (new file), `hearth/Dockerfile`, `hearth/docker-bake.hcl` | The Thesaurus' data packs built in the image from the dictionaries repository | Offline synonyms |
| plugins: `sdkjs-plugins/content/hearth-references` (new folder) | References | The add-in above |
| sdkjs: `word/Editor/Paragraph/ComplexFields/AddinData.js`, `word/Editor/Document.js`, `word/api_plugins.js` | An add-in field's result can be given as formatted paragraphs (`AddinFieldData.Paragraphs`: runs with bold, italic, underline, small capitals, superscript; paragraph indents), read by `AddAddinField` and `UpdateAddinFields`; a plain update keeps the result's text properties | An update dropped a citation's superscript and italics, and a bibliography of several paragraphs pasted into a field lost the field's end mark; the result is written with the field marked as being updated, so a field of three paragraphs or more keeps its begin and separator |
| sdkjs: `word/Editor/Document.js`, `word/Editor/Paragraph/ComplexField.js` | A field's instruction is written in runs of at most 255 characters, also after it is changed | As Word writes it: a citation's instruction holds its whole JSON, often several KB, in one run otherwise |
| sdkjs: `common/text_input2.js` | The editors' hidden text input is 16px on iOS Safari | Safari zooms the page when a field under 16px takes focus; an editor in a host's frame is under the host's viewport, which keeps pinch zoom, so the page zoomed as typing began |
| sdkjs: `common/clipboard_base.js` | The editor's own Paste (right-click menu, toolbar) calls `navigator.clipboard.read()` inside the press, after giving the editor the keyboard, wherever the browser has it; the result is handed to the keyboard paste's own handler (`_private_onpaste`) as the paste event Ctrl+V gives, so the formats, their order and the single undo step are Ctrl+V's; the editor's last copy keeps its internal format when the clipboard's text is still that copy; a refused read sends `asc_onPasteRefused`. Browsers without the API keep `execCommand("paste")` | The menu's Paste used `execCommand("paste")`: refused by Chrome, skipped on desktop Safari, and in Firefox and the Hearth app's web view it showed the browser's "Paste" prompt, which could close by itself and leave the "use Ctrl+V" dialog. Upstream's async path was behind a test switch and awaited a permission query first, which ends the press Safari and Firefox need |
| web-apps: `apps/common/main/lib/view/CopyWarningDialog.js`, the document, spreadsheet, presentation, PDF and diagram editors' `controller/DocumentHolder.js`, the forms editor's `controller/ApplicationController.js` | The "Copy, cut and paste actions" dialog for a menu Paste comes on `asc_onPasteRefused` (`CopyWarningDialog.showUnlessHidden`, with each editor's own "don't show again" key) | Paste now answers before the browser does; the dialog shows only when the browser refused the read |
| web-apps: `apps/api/documents/api.js` | The editor's frame is created with `clipboard-read` in its `allow` list, beside `clipboard-write` | Chromium refused the editor's own Paste in that frame, even with the permission granted ("blocked because of a permissions policy") |

No plugin page of upstream's is edited: the SDK address is rewritten on the
copies that go into the image. core carries no source change; sdkjs and
server carry the ones above.

## Licence

AGPL-3.0, as upstream. Upstream's copyright, licence and attribution notices
are kept as they are; see LICENSE and ATTRIBUTION.

# Upstream's README (Euro-Office)

[![License](https://img.shields.io/badge/License-GNU%20AGPL%20V3-green.svg?style=flat)](https://www.gnu.org/licenses/agpl-3.0.en.html)

# Euro-Office
**Your sovereign office**

[Learn more.](https://github.com/Euro-Office/)

## Install

The Document Server is not a standalone application and needs a platform such as Nextcloud that stores the files.

* **Nextcloud Office**: signed builds for production use, with APT and DNF package repositories, available on [nextcloud-releases/Office-DocumentServer](https://github.com/nextcloud-releases/Office-DocumentServer/releases)
* **Euro-Office**: community builds for testing and contributing, available as deb/rpm on the [releases](https://github.com/Euro-Office/DocumentServer/releases/latest) page and as the `ghcr.io/euro-office/documentserver` container image

See the [installation guide](https://euro-office.github.io/documentation/installation/) in the [official documentation](https://euro-office.github.io/documentation/) for step-by-step instructions.

## Get involved
Get involved! You can file issues, propose pull requests and more. We are looking forward to make the digital sovereign office space better than ever before!

### Try out
We currently provide a docker image for testing and integration purposes. Check the [releases](https://github.com/Euro-Office/DocumentServer/releases) for deb/rpm packages.

```
docker pull ghcr.io/euro-office/documentserver:latest
docker run -i -t -d -p 8080:80 --restart=always -e EXAMPLE_ENABLED=true -e JWT_SECRET=my_long_jwt_secret_at_least_32_chars ghcr.io/euro-office/documentserver:latest
```

### Building

Our build steps and processes are documented in https://github.com/Euro-Office/DocumentServer/tree/main/build. For development there are more detailed steps to build and run individual components in https://github.com/Euro-Office/DocumentServer/tree/main/develop 
