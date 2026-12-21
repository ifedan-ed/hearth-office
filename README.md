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

## What it adds to upstream

- Hearth's add-ins: AI Tools (answers through the host's model proxy,
  shown before they go into the document), Citations (browse libraries,
  search PubMed, group works and save in Zotero's Word field format),
  Thesaurus (offline), Spelling and grammar (the host's
  LanguageTool) and Speech input.
- When Office cannot identify the contents of a nonempty DOCX or XLSX,
  it refuses to import the file as plain text or comma-separated values.
- Add-ins in the phone editors, from the editor's menu, and tracked
  changes in the phone document editor.
- Hearth Office's own name and logo in the editors; no ONLYOFFICE logo in
  the image.
- An editor the host can prepare and keep ready before a document is
  chosen, and documents converted ahead of their first open.
- Pressing Save while an automatic save is in progress keeps the
  request for that document until the editor can send the latest changes.
- The host's own colour theme as the default, and loading messages that
  say when the document is drawn.
- Static files served as Brotli, cached under a tag that changes only
  when what is served changes.
- Fixes to the WOPI page, theme loading, the phone editors' keyboard,
  the menu's Paste and citation fields; each change is listed with its
  reason.

## Running

    docker run -d -p 127.0.0.1:8080:80 \
      -e JWT_SECRET=<a long secret> -e WOPI_ENABLED=true \
      ghcr.io/<owner>/hearth-office:<tag>
    curl -sf http://127.0.0.1:8080/healthcheck

Image tags are short commits. The settings are upstream's; see
`build/README.md`.

## Documentation

- hearth/README.md: how the image is built (GitHub Actions, nothing by
  hand), the add-ins, the component repositories, the current state, and
  every difference from upstream.
- docs/wopi-host.md: what a WOPI host can do beyond upstream (theme,
  loading messages, preparing the editor, an editor kept ready,
  converting ahead).
- docs/ci-cache.md, docs/dev-images.md: the build cache and development
  images.
- docs/upstream-readme.md contains upstream's README with a local Docker example.
- The Hearth suite's documentation: https://docs.hearthsuite.cloud

## Licence

AGPL-3.0, as upstream. Upstream's copyright, licence and attribution notices
are kept as they are; see LICENSE and ATTRIBUTION.
