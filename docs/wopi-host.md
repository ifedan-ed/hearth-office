<!--
SPDX-FileCopyrightText: 2026 Hearth contributors
SPDX-License-Identifier: AGPL-3.0-only
-->

# For a WOPI host

The host can use the following features.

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
- Closing after an edit. Set `PostMessageOrigin` to the host's origin.
  When the `Document_Loaded` message includes `HearthPrepareClose: true`,
  keep the editor in place while sending `Hearth_PrepareClose` to its
  window. Put a fresh numeric `Request` in `Values`. The reply is
  `Hearth_CloseReady` with that request number and a boolean `Ready`.
  Check the origin, source and request number. Remove the frame only
  when `Ready` is true. On false or a timeout, keep editing and offer a
  retry. Allow at least 13 seconds. The editor normally replies in one
  message round trip when there are no changes. A true reply confirms
  the local edits have reached the editor service. The host can still
  be waiting for `PutFile` until the last co-editor closes the file.
  A host that does this for the editor's own X too (`UI_Close`) sends
  `editorConfig.customization.close.hostSaves: true` in `docs_api_config`;
  the X then does not ask whether to drop the changes.
- Pictures from the host. With `EnableInsertRemoteImage` in CheckFileInfo
  the picture menus have "From Hearth". Choosing it posts
  `UI_InsertGraphic`; the host answers `Action_InsertGraphic` with
  `Values.url`, an address the engine fetches or a `data:` address with
  the bytes. When the request says `Multiple: true` (a picture being
  added, not one replaced or used as a fill), `Values.urls` may carry
  several, put in together.
- A link to a file of the host's. With `HearthFileLinkPostMessage` in
  CheckFileInfo the desktop editors have a "Hearth file" button on
  Insert. It posts `Hearth_RequestFileLink`; the host answers
  `Hearth_InsertFileLink` with `Values.url` and `Values.text`.
- Files of the host's to read. With `HearthFilePostMessage` in
  CheckFileInfo the desktop document editor has "From Hearth" in Mail
  Merge, Compare, Combine and Insert, Text from file. Choosing it posts
  `Hearth_RequestFile` with `Values.Kind` (`spreadsheet` or `document`)
  and `Values.For` (`mailmerge`, `compare`, `combine` or `insert-text`).
  The host answers `Hearth_SetFile` with `Values.url`, an address the
  server fetches, `Values.fileType`, its extension, and `Values.token`, a
  JWT with both claims signed with the server's secret.
- A mail merge's result. Save in the mail merge panel sends the merged file
  to `PutRelativeFile`, suggested as `<document> (merged).docx` or `.pdf`.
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
