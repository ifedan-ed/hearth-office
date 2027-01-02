<!--
SPDX-FileCopyrightText: 2026 Hearth contributors
SPDX-License-Identifier: AGPL-3.0-only
-->

# Hearth's layer: building, add-ins and the fork's changes

This folder holds what Hearth adds to the Document Server image (the
plugin layer, the editor kept ready, the cache and frame settings) and the
public-copy script. This page says how the image is built, which add-ins
it carries, where the component forks live, and every difference from
upstream.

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
the repository still builds inside the image. In sdkjs it first runs the
common API tests in the document, spreadsheet, presentation and diagram
editors with the forms add-on pinned by the image.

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
- Citations (`hearth-references`): a Citations tab in the document
  editor that cites from the host's reference libraries and PubMed. Its
  Cite tab browses every library the person can read, with collections,
  Unfiled and the works the document already cites, 50 records at a
  time. The search box names what it searches and has a menu for where
  (the place browsed or every library), which fields (Title, Creator,
  Year or All Fields) and whether to search PubMed. Each source shows
  results as it answers. **Save to** keeps the chosen library and
  collection when saving a paper. Inserting a paper while it is being
  saved uses the same reply and the chosen library's link. Editing
  keeps existing chapter and section labels and alternate links.
  A work's title opens its authors,
  journal, DOI and PMID links and abstract. **Insert** cites one work.
  Use **Add** on each of several works to cite them together. If the
  citation was saved and formatting failed, **Refresh** finishes it.
  The bibliography is one field in the
  document's citation style, a paragraph per work (Edit citation,
  Bibliography, Refresh, Style, Citation list). Every citation is stored
  in Zotero's own Word field format (`ADDIN ZOTERO_ITEM CSL_CITATION`,
  `ADDIN ZOTERO_BIBL`, the `ZOTERO_PREF_n` document properties), so a
  paper stays live for co-authors who use Zotero. Searching and
  formatting are the host's: the add-in posts its requests to the host
  page at the origin given as the plugin option `hearthOrigin`, and
  shows no tab without it. Its own README has the details.
- On phones: the phone editors have no tabbed toolbar, so each add-in's
  tab is an entry of the editor's menu (its buttons in an action sheet),
  in the document, spreadsheet and presentation editors. A button an
  add-in puts on one of the editor's own tabs (Spelling and grammar,
  Thesaurus, Speech input) is an entry by its own name. An add-in's
  panel opens as a popup over the document.

Upstream's, shipped: the Zotero tab ("What the fork changes", below) and the Photo
Editor (crop, rotate and adjust a picture in the document, in the browser;
its usage report to Google Analytics switched off). None of
upstream's other plugins is in the image.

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

## Current state

As of 2026-12-20:

- The fork holds upstream's code at the commits between release v9.3.8 and
  upstream's main of 2026-11-23, with the changes listed under "What the
  fork changes".
- GitHub Actions builds all of it: the core, sdkjs, web-apps, the server
  and the image, published as `ghcr.io/ifedan-ed/hearth-office:<tag>`.
- The image is tested through WOPI with a small test host and generated
  test documents: open, edit, save, co-editing with two browsers, versions
  kept by the host, conversion to PDF; a colour theme named by the host; a
  plugin that adds a toolbar tab and a side panel and inserts text at the
  cursor; the AI add-in answering through the server's own proxy.
- Every add-in is in the image; their panels close with their ✕ and
  Escape, and they run in the phone editors.
- An editor kept ready: a host can have the editor's application load
  before a document is chosen and hand it the open (hearth-standby.html;
  docs/wopi-host.md). The WOPI page can come from the host in that
  editor's open message, and an editor that asks gets Editor.bin with
  its documentOpen message instead of fetching it.
- Branding: the editors, the About box and the engine's own address show
  Hearth Office, and the image carries no ONLYOFFICE logo. Static files
  are kept by browsers only under the current cache tag, so a new image
  needs no cache emptied.
- The phone document editor has tracked changes when the host names no
  review right, as the desktop editor does. The phone menu has no Help
  entry when the theme names no help site.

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
| core: `Common/OfficeFileFormatChecker2.cpp` | Remove the text and CSV guesses for unrecognised, nonempty DOCX and XLSX files | A truncated package can otherwise appear to open or produce a PDF of compressed bytes. Empty starter documents and recognised formats keep their own paths. |
| sdkjs, web-apps, server: `.github/workflows/hearth-build.yml` (new file) | Build check | The same |
| web-apps: `apps/api/wopi/editor-wopi.ejs` | The host can wait for local edits and citation fields before closing the frame. See [For a WOPI host](../docs/wopi-host.md). | The last edit could be lost if the host removed the frame before the automatic save. |
| web-apps: `apps/api/wopi/editor-wopi.ejs` | The host's `customization.uiTheme` is kept; `thm=1`/`thm=2` are applied after the merge and only when present | A host could not make its own theme the default: the page overwrote it with undefined. A plain bug in upstream's page |
| web-apps: `apps/common/main/lib/controller/Themes.js` | A theme from `themes.json` that the editor starts with is applied in full | It was given its name but not its colours, which were written only when it was picked from the menu |
| web-apps: the same file | `App_LoadingStatus` says `Frame_Ready` at onAppReady and `Document_Loaded` at onDocumentReady | `Document_Loaded` was sent when the shell was up, seconds before the document was drawn |
| web-apps: `apps/common/mobile/utils/keysAfterModals.js` (new file), the document, spreadsheet and presentation editors' `mobile/src/controller/Main.jsx` | The phone editors turn key events back on when the last sheet, popover, popup or dialog closes | They were turned off when one opened and never on again: after the formatting sheet, the caret came back but every key was dropped |
| web-apps: `apps/common/mobile/lib/controller/pluginPanels.js` and `apps/common/mobile/lib/view/PluginTabItems.jsx` (new files), `apps/common/mobile/lib/controller/Plugins.jsx`, the document, spreadsheet and presentation editors' `mobile/src/view/settings/SettingsPage.jsx` | The phone editors start the add-ins the configuration names to autostart, list an add-in's toolbar tab in their menu (its buttons in an action sheet), list a button an add-in puts on one of the editor's own tabs as an entry by its own name (pressed at once, its label updated), and show its windows and panels as a popup over the document | The phone editors have no tabbed toolbar and ignored add-in windows, so an add-in such as Citations could not be reached from a phone; Spelling and grammar, Thesaurus and Speech input sit on the desktop's Review and Home tabs, and the spreadsheet and presentation phone editors listed no add-in at all |
| web-apps: the document editor's `mobile/src/controller/Main.jsx` | The phone document editor takes review from edit when the host names none, as the desktop editor does | A WOPI host that sends no UserCanReview left phones with no Track Changes, Accept All or Reject All |
| web-apps: the four editors' `mobile/src/view/settings/SettingsPage.jsx` | The phone menu shows Help only when the theme names a help site (`help_url`) | Help opened `/mobile-applications/...` on the engine's own address, a page that does not exist, with Hearth's theme (no help site) |
| server: `DocService/sources/hearthPrepare.js` (new file), `server.js` (the route), `wopiClient.js` and `DocsCoServer.js` (exports) | `POST /hearth/prepare` converts a document for the editor ahead of its open, with upstream's own open steps (CheckFileInfo, the edit session's key, the cache check, the task row and an unlock marker, the open task at low priority) | The first open of each version of a file waited for the converter: 0.2 to 0.9 s on a busy server, more for big workbooks |
| server: `DocService/sources/wopiClient.js` | The "opened in view mode" warning is raised only when the edit action was asked for and refused (the file's rights, or a lock), not when the host opens a file through the view action | Every reader of a read-only share or link was shown a warning about something the host had chosen |
| hearth-office: `hearth/prime/` (new folder), `hearth/Dockerfile` | `hearth-prime.html` and its script, installed beside `api.js`: a host frames the page hidden, and the editor's own service worker fetches the editor's code and base fonts for the kinds named, plus what this browser used under the previous version | The first open of a document downloaded the whole editor (about 23 MB) before showing it; primed, it comes from the browser's cache |
| web-apps: `apps/api/documents/api.js` | `DocsAPI.DocEditor.standby(placeholderId, config)` loads the editor's application ahead, for a configuration without a document; a `DocEditor` made later on that placeholder takes the frame when its own address would be the same, and says "application ready" for it | Loading the application was most of a later open's time on a person's computer (0.5 to 0.9 s) |
| hearth-office: `hearth/standby/` (new folder), `hearth/Dockerfile` | `hearth-standby.html` and its script, installed beside `api.js`: a host frames the page hidden, it keeps an editor ready for one file type, and when the host hands it an open request it posts it to the engine and runs the WOPI page it gets back in place, so the editor kept ready opens the document | A later open of a small document on a computer took about 2 s; with the editor kept ready, about 1 s |
| hearth-office: `hearth/standby/hearth-standby.js` | The open message may carry the WOPI page the host fetched from its own server, run as the page's own fetch would be | One round trip less on an open in the editor kept ready |
| server: `DocService/sources/hearthBin.js` (new file), `canvasservice.js` (the documentOpen reply), `DocsCoServer.js` (auth) | An editor whose auth carries `hearthBin: "gzip"` gets Editor.bin gzipped as a binary attachment of its documentOpen message (up to 4 MB raw, 1 MB compressed; the addresses are still sent) | The editor fetched Editor.bin after documentOpen: one more round trip before the document could be laid out |
| sdkjs: `common/docscoapi.js`, `common/apiBase.js`, `common/editorscommon.js` | The auth asks for `hearthBin` where the browser has DecompressionStream, and the open uses the attached copy (on a failure to read it, the address, logged) | The same |
| hearth-office `docs/upstream-readme.md` | Read the example's signing secret from the environment and bind the example to localhost. | Avoid suggesting a fixed value across installations. |
| sdkjs `common/apiBase.js`, `tests/common/api/api.js` and `.github/workflows/hearth-build.yml` | Keep one explicit Save for the same document while another batch is in flight. Check the behaviour in all four editors. | Pressing Save during autosave could leave the host's file unchanged until close. |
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
| web-apps: `apps/api/wopi/editor-wopi.ejs`, `apps/common/main/lib/util/SmartPicker.js`, the document, spreadsheet and presentation editors' `controller/Toolbar.js`, `view/Toolbar.js` and English texts | Several pictures in one `Action_InsertGraphic`; the hidden Smart Picker button as "Hearth file", for a link to a file of the host's with its name as the text, without the "/" menu and off where Link is; `Grab_Focus` in spreadsheets (`controller/Main.js`); the picture menus say "From Hearth" for "From storage" | A host's file picker could put in one picture at a time, a link only with its address as the text, and "storage" names nothing a person knows; `Grab_Focus` stopped the spreadsheet editor with an error |
| web-apps: `apps/api/wopi/editor-wopi.ejs`, the document editor's `view/MailMergeSettings.js` and English texts; sdkjs: `word/api.js` | The mail merge's list and the document for Compare, Combine and Text from file can come from the host (`Hearth_RequestFile`, `Hearth_SetFile`); Save in a mail merge names the result and has the server send it to the host's `PutRelativeFile`. See [For a WOPI host](../docs/wopi-host.md) | The WOPI page did not pass these requests on, and a merge's Save reached no host: the file was made and dropped |
| core: `OOXML/Binary/Sheets/Writer/CSVWriter.cpp`, `OOXML/XlsxFormat/Worksheets/SheetData.cpp` | Spreadsheets read as a list (a mail merge) or saved as CSV: a date in a custom format is written as the sheet shows it, with weekdays, quoted words, minutes and AM/PM right; text kept inside its cell counts as content | Such a date came out as its serial number ("46391 mmmm yyyy"), 9:20 as 9:19, noon as AM, and a row kept only its first cell with inline text (what openpyxl and other exporters write) |
| web-apps: the document editor's `view/MailMergeSettings.js`, `template/MailMerge.template` and English texts | A mail merge takes the whole list, up to `maxRecords`; a longer one, and From past To, are said in a dialog and nothing is made | "All records" merged the first 100 people and said nothing of the rest |
| sdkjs: `word/api.js` | Blank rows of a mail merge list are left out, wherever they are | A blank row in the middle made an empty letter and counted as a person |
| core: `UnicodeConverter/UnicodeConverter.cpp`, `OdfFile/Reader/Converter/oox_package.cpp` | Characters beyond the first 65,536 (emoji, rare Chinese and Japanese letters) are kept when text is written in an encoding, and when an OpenDocument file is converted | One emoji broke a mail merge list and every accented letter written with it; in OpenDocument files such a character became another |
| core: `OOXML/Binary/Sheets/Reader/BinaryWriterS.cpp` | The delimiter of a `.csv` mail merge list (comma, semicolon or tab) is found from its first line | A list with semicolons came in as one field, and a merge has nowhere to ask |
| sdkjs: `common/editorscommon.js`, `common/apiBase.js` | A file is sent for conversion only while the editor is connected; the cover of a copy saved at the host goes when the connection comes back | The answer goes to the live connection only, so "Downloading" stayed when it dropped around OK |
| sdkjs: `cell/view/CellEditorView.js` | A character beyond the first 65,536 (an emoji) typed into a cell is kept | It was cut to 16 bits and became another character, or nothing |
| sdkjs: `common/text_input2.js`, `common/apiBase.js`, `word/api.js`, `cell/api.js`, `slide/api.js` | Text whose font is still being fetched counts as a change | A document closed straight after an emoji or a Japanese word was "not modified", and the word was lost |
| sdkjs: `common/text_input2.js` | What is typed while a font is fetched for the text before it is kept and put in after it, in order: letters, Enter, Backspace, arrows, shortcuts, an input method | The editor is blocked during the fetch and dropped the keys: the word after the first emoji in a file was lost |
| sdkjs: `cell/view/mobileTouch.js` | Two quick taps on a cell open it for typing, on an iPhone and on Android | Safari sends no double click to a page in a frame, where a host shows the editor, so the cell stayed closed; on Android it opened without the keyboard |
| sdkjs: `common/text_input2.js` | In Safari on an iPhone the text input is emptied at a pause of half a second, not after each space, full stop and comma | Safari drops the keys that come just after the emptying: letters typed fast after a space were lost in cells and slides |
| sdkjs: `common/text_input2.js` | In a sheet or a slide in Safari on an iPhone, Enter and Backspace are done in the text input too instead of emptying it; Tab waits for the pause | The first letter after them was lost |
| sdkjs: `slide/Drawing/mobileTouchManager.js` | A tap into a slide's text keeps the keyboard, in Safari on an iPhone | The mouse press Safari sends after the tap took the focus from the text input, and the keyboard went away at once |
| sdkjs: `common/text_input2.js`, `common/clipboard_base.js`, `cell/api.js`, `word/api.js`, `slide/api.js` | What is typed or pasted while a font chosen for a cell is fetched, or a paste's own fonts and pictures, is kept and put in after it; so is a paste while a font is fetched for typed text | The editor is blocked during the fetch: the first letters after choosing a font for a cell were lost, and a paste was dropped |
| web-apps: the spreadsheet editor's `controller/Main.js` | The sheet takes keys again after a font named in the font box is fetched | The box lost the focus under the editor's cover, unnoticed, and the keys stayed off: nothing typed reached the sheet |
| sdkjs: `common/libfont/character.js`, `word/api.js`, `cell/api.js`, `slide/api.js` | The wait for a font is cleared before its callback runs | Text that needed a second font lost its callback and stayed out until the next key |
| web-apps: the document, spreadsheet and presentation editors' `controller/Main.js` | With `customization.close.hostSaves` the X does not ask whether to drop the changes | The host has the editor send them before it closes; see [For a WOPI host](../docs/wopi-host.md) |
| server: `Common/sources/storage/storage-base.js`, `DocService/sources/canvasservice.js` (taken from Euro-Office/server: e101b289, 92909a04, 2917a42e, e205fcd4) | The key of a save sent in parts is signed for its document and person, and storage paths with `..` are refused | Upstream's own corrections, newer than the version this fork is built on |
| server: `DocService/sources/canvasservice.js`, `wopiClient.js` (taken from Euro-Office/server: e9aeda2c) | The last save of a session is tried again, up to three times, when the host answers 429 or 5xx or not at all; the access token is no longer written to the log then | It was sent once; one failure put the document aside, and the host kept the version before |
| server: `DocService/sources/`, `FileConverter/sources/converter.js`, `Common/` (taken from Euro-Office/server, each commit under its author) | Addresses, file details, save addresses and the view or edit mode are taken only from signed tokens; the converter gets a short list of environment variables; the Document Builder address is off by default; a last save is tried again when the storage, Redis, the database or the queue fails; axios 1.22.0 and joi 17.13.8 | Upstream's own corrections, newer than the version this fork is built on |
| web-apps: `apps/common/mobile/resources/less/contextmenu.less` | The phone editors' selection menu is as wide as its buttons | Framework7's own width won, and a menu with Copy alone was a wide black bar |
| sdkjs: `common/apiBase.js`, `common/apiCommon.js`, `common/GlobalLoaders.js`, `tests/common/api/api.js` | The watermark a host names in the document's options is drawn over every page, sheet and slide as soon as the document is open; its fonts are loaded with the document's. A border of width 0 is no border | Upstream makes the mark and never draws it: only a mark set by an add-in was drawn |
| sdkjs: `slide/Drawing/DrawingDocument.js` | The watermark is drawn in its place on a slide on a phone | There the slide is drawn straight on the screen and left its own scale behind, so the mark fell outside the picture |
| sdkjs: `common/apiCommon.js` | The watermark is made smaller where the page is smaller than it | A phone's view of a document cut the ends of its longest line |
| sdkjs: `common/CollaborativeEditingBase.js`, `common/text_input2.js`, `word/Editor/CollaborativeEditing.js`, `slide/Editor/CollaborativeEditing.js`, `tests/common/api/api.js` | With two people in a document or presentation, what one types while the fonts of the other's text are fetched, or while the server is asked for a lock (Enter), is kept and put in after it | The editor takes no input then: letters were lost beside another person's first emoji, Chinese word or plain text in a new font, and the letter typed fast after Enter |

No plugin page of upstream's is edited: the SDK address is rewritten on the
copies that go into the image. The changes to core, sdkjs and server
are listed above.
