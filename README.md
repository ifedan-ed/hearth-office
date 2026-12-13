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
  shown before they go into the document), References (citations kept in
  Zotero's Word field format), Thesaurus (offline), Spelling and grammar
  (the host's LanguageTool) and Speech input.
- An editor the host can prepare and keep ready before a document is
  chosen, and documents converted ahead of their first open.
- The host's own colour theme as the default, and loading messages that
  say when the document is drawn.
- Static files served as Brotli, cached under a tag that changes only
  when what is served changes.
- Fixes to the WOPI page, theme loading, the phone editors' keyboard and
  citation fields; each change is listed with its reason.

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
- docs/upstream-readme.md: upstream's README.
- The Hearth suite's documentation: https://docs.hearthsuite.cloud

## Licence

AGPL-3.0, as upstream. Upstream's copyright, licence and attribution notices
are kept as they are; see LICENSE and ATTRIBUTION.
