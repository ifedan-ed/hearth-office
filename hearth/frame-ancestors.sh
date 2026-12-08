#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Hearth contributors
# SPDX-License-Identifier: AGPL-3.0-only
#
# frame-ancestors.sh CONF
#
# Makes the engine itself say who may frame the editor, from
# HEARTH_FRAME_ANCESTORS (frame-policy.sh says why); CONF is
# hearth-frame.conf. Run at image build after cacheable-api-js.sh, with
# hearth-frame-policy and hearth-cache-tag installed. Each edit to an
# installed upstream file is checked, so the build stops when upstream
# moves the lines instead of shipping an image that sends the header with
# some answers and not with others:
#
# 1. documentserver-flush-cache.sh writes the policy's line into
#    ds-cache.conf after the cache tag's, at every start.
# 2. CONF is installed among the server block's includes: the header for
#    every location without headers of its own (the document service's
#    answers, redirects, nginx's own error pages).
# 3. Every location of ds-docservice.conf that sets a header gets the line
#    too (nginx would otherwise drop the server's there).
# 4. The cache tag differs when the setting does.
# 5. nginx reads the server block's line (nginx -T).
set -euo pipefail
conf=$1
fail() { echo "frame-ancestors.sh: $*" >&2; exit 1; }
line='add_header Content-Security-Policy $hearth_frame_policy always;'
includes=/etc/euro-office/documentserver/nginx/includes
cache=/etc/nginx/includes/ds-cache.conf

flush=/usr/bin/documentserver-flush-cache.sh
tagline='echo "set \$cache_tag \"$HASH\";" > /etc/nginx/includes/ds-cache.conf'
[ "$(grep -cxF "$tagline" "$flush")" = 1 ] || fail "the flush script's cache tag line moved"
edited=$(L=$tagline awk '{print} $0==ENVIRON["L"]{print "hearth-frame-policy >> /etc/nginx/includes/ds-cache.conf"}' "$flush")
printf '%s\n' "$edited" > "$flush"
[ "$(grep -cxF 'hearth-frame-policy >> /etc/nginx/includes/ds-cache.conf' "$flush")" = 1 ] || fail "the flush script was not edited"

# The server block includes /etc/nginx/includes/ds-*.conf, where each of
# upstream's files is a link to its copy under $includes: a file put only
# under $includes is never read (the first images of this change sent no
# header with the document service's answers). The file goes where nginx
# reads it, and step 5 below checks that nginx does.
install -m 0644 "$conf" /etc/nginx/includes/ds-hearth-frame.conf

# The locations with headers of their own: each sets Cache-Control or (the
# converted documents) Content-Disposition exactly once, and the editor's
# page a script policy besides. Anything else there and the build stops.
ds=$includes/ds-docservice.conf
own=$(grep -cE '^[[:space:]]*add_header (Cache-Control|Content-Disposition) ' "$ds")
[ "$own" -ge 7 ] || fail "ds-docservice.conf sets headers in $own locations, fewer than known"
[ "$(grep -cE '^[[:space:]]*add_header ' "$ds")" = $((own + 1)) ] || fail "ds-docservice.conf sets a header this script does not know"
# Written through the file, not replaced: /etc/nginx/includes links to it.
edited=$(L=$line awk '{print} /^[ \t]*add_header (Cache-Control|Content-Disposition) /{print "  " ENVIRON["L"]}' "$ds")
printf '%s\n' "$edited" > "$ds"
[ "$(grep -cF "$line" "$ds")" = "$own" ] || fail "ds-docservice.conf was not edited"
# No other file of the server block may set a header in a location
# without the line (hearth-api-js.conf carries its own).
for f in "$includes"/*.conf /etc/nginx/hearth/*.conf; do
  case $f in "$ds") continue ;; esac
  n=$(grep -cE '^[[:space:]]*add_header (Cache-Control|Content-Disposition) ' "$f" || true)
  [ "$(grep -cE '^[[:space:]]*add_header ' "$f" || true)" = $((n * 2)) ] && [ "$(grep -cF "$line" "$f" || true)" = "$n" ] \
    || fail "$f sets headers without the frame policy's line"
done

# The build's own ds-cache.conf gets the line (no setting: no header), so
# nginx -t knows the variable; every start writes the file again.
[ -f "$cache" ] || fail "no ds-cache.conf from the base image"
hearth-frame-policy >> "$cache"

a=$(HEARTH_FRAME_ANCESTORS=https://a.example hearth-cache-tag)
b=$(HEARTH_FRAME_ANCESTORS=https://b.example hearth-cache-tag)
[ -n "$a" ] && [ "$a" != "$b" ] && [ "$a" != "$(hearth-cache-tag)" ] || fail "the cache tag does not follow HEARTH_FRAME_ANCESTORS"
[ "$(HEARTH_FRAME_ANCESTORS='https://a.example http://b.example:8080' hearth-frame-policy)" = \
  "set \$hearth_frame_policy \"frame-ancestors 'self' https://a.example http://b.example:8080\";" ] || fail "hearth-frame-policy's line is not as expected"
[ "$(HEARTH_FRAME_ANCESTORS='https://a.example";evil' hearth-frame-policy 2>/dev/null)" = \
  "set \$hearth_frame_policy \"frame-ancestors 'self'\";" ] || fail "hearth-frame-policy let a value through that is not an origin"
[ "$(hearth-frame-policy)" = 'set $hearth_frame_policy "";' ] || fail "hearth-frame-policy without the setting"

# nginx reads the server block's line: the file is in the configuration it
# loads, not only on disk.
# (Read whole first: grep -q stopping early would fail nginx -T under
# pipefail.)
loaded=$(nginx -T 2>/dev/null) || fail "nginx -T failed"
grep -qxF '# configuration file /etc/nginx/includes/ds-hearth-frame.conf:' <<<"$loaded" || fail "nginx does not read ds-hearth-frame.conf"
