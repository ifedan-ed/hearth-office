#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Hearth contributors
# SPDX-License-Identifier: AGPL-3.0-only
#
# static-cache.sh
#
# A new engine image must reach every browser without anyone clearing a
# cache (Hearth, 2026-12-07: after an engine update a browser's cache had
# to be emptied before Office loaded again). The editor's static files
# are served under a versioned address, /<version>-<tag>/..., whose tag
# changes with every image (hearth-cache-tag), and only those addresses
# may be kept long. Upstream's nginx locations accept the prefix as
# optional and any tag, and send "immutable for a year" for all of them,
# so a file asked for without the prefix (sdkjs, fonts, the plugins, the
# service worker, the formats list) or under an old tag was kept for a
# year with whatever the engine had then.
#
# Here those locations name the prefix (hearth_tag) and take their
# Cache-Control from $hearth_static_cache (hearth-nginx.conf's map):
#   the current tag   public, max-age=31536000, immutable
#   no prefix         no-cache   (kept, but asked again every time)
#   any other tag     no-store   (the current file, never kept under
#                                 a name it does not belong to)
# and the redirect of an unversioned web-apps address to the current tag
# is never kept (no-store), so it always names today's tag.
#
# Run at image build, before frame-ancestors.sh (which adds the frame
# policy after every Cache-Control line). Each edit is counted, so the
# build stops when upstream moves the lines.
set -euo pipefail
fail() { echo "static-cache.sh: $*" >&2; exit 1; }
ds=/etc/euro-office/documentserver/nginx/includes/ds-docservice.conf

prefix='location ~ ^(\/[\d]+\.[\d]+\.[\d]+[\.|-][\w]+)?\/'
named='location ~ ^(?<hearth_tag>\/[\d]+\.[\d]+\.[\d]+[\.|-][\w]+)?\/'
immutable='  add_header Cache-Control "public, max-age=31536000, immutable" always;'
chosen='  add_header Cache-Control $hearth_static_cache always;'
redirect='location ~ ^(?<cache>\/web-apps\/apps\/(?!api\/documents\/api\.js$).*)$ {'
nostore='  add_header Cache-Control "no-store" always;'

# Upstream's state: six versioned locations, each with the immutable line
# right after its first line; nothing else sends that line; one redirect.
n=$(grep -cxF "$immutable" "$ds" || true)
[ "$n" = 6 ] || fail "ds-docservice.conf has $n immutable locations, not upstream's 6"
[ "$(grep -cxF "$redirect" "$ds")" = 1 ] || fail "the unversioned web-apps redirect moved"

# Written through the file, not replaced: /etc/nginx/includes links to it.
edited=$(P=$prefix N=$named I=$immutable C=$chosen R=$redirect S=$nostore awk '
  prev != "" && $0 == ENVIRON["I"] {
    if (index(prev, ENVIRON["P"]) != 1) { print "unexpected: " prev > "/dev/stderr"; exit 3 }
    print ENVIRON["N"] substr(prev, length(ENVIRON["P"]) + 1); print ENVIRON["C"]; prev = ""; next
  }
  prev != "" { print prev; prev = "" }
  index($0, "location ~ ") == 1 && $0 != ENVIRON["R"] { prev = $0; next }
  { print }
  $0 == ENVIRON["R"] { print ENVIRON["S"] }
  END { if (prev != "") print prev }
' "$ds") || fail "a versioned location does not start as upstream's"
printf '%s\n' "$edited" > "$ds"

[ "$(grep -cxF "$chosen" "$ds")" = 6 ] || fail "the Cache-Control lines were not replaced"
if grep -qxF "$immutable" "$ds"; then fail "an immutable line is left"; fi
[ "$(grep -cF "$named" "$ds")" = 6 ] || fail "the prefixes were not named"
[ "$(grep -A1 -xF "$redirect" "$ds" | tail -1)" = "$nostore" ] || fail "the redirect was not marked no-store"
