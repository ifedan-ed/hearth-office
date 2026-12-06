#!/bin/sh
# SPDX-FileCopyrightText: 2026 Hearth contributors
# SPDX-License-Identifier: AGPL-3.0-only
#
# hearth-frame-policy: prints the line for nginx's ds-cache.conf that says
# which sites may show the editor in a frame, from the one setting
# HEARTH_FRAME_ANCESTORS: the origins of the host's pages, separated by
# spaces (https://cloud.example.org). documentserver-flush-cache.sh writes
# the line at every start, beside the cache tag; nginx sends it with every
# answer as Content-Security-Policy: frame-ancestors 'self' <origins>
# (ds-hearth-frame.conf; 'self' because the engine's own page frames the
# editor).
#
# Why here and not in the proxy in front of the engine: the editor's pages
# are kept by browsers for a year (immutable, and by the editor's service
# worker), each with the header it came with. A header that a proxy adds
# can change while those addresses stay the same, and then every browser
# that used the editor before shows the page it kept, with the old header,
# and refuses the frame (Hearth, 2026-12-06: its address changed and the
# editor was locked out of every browser that had used it). So the setting
# is the engine's, and hearth-cache-tag hashes it: when it changes, every
# address of the editor changes with it and nothing kept is used again.
#
# Unset or empty: no such header is sent (upstream's behaviour: any site
# may frame the editor). A value that is not a list of origins is refused
# loudly and the editor may then be framed by nobody, rather than by
# everybody.
set -eu
value=${HEARTH_FRAME_ANCESTORS:-}
policy=
if [ -n "$value" ]; then
  policy="frame-ancestors 'self'"
  for origin in $value; do
    # An origin: a scheme, a host name (a leading "*." allowed, as the
    # policy allows it) and perhaps a port. Nothing else reaches nginx's
    # configuration.
    if printf '%s\n' "$origin" | grep -qE '^https?://(\*\.)?[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?(:[0-9]{1,5})?$'; then
      policy="$policy $origin"
    else
      echo "hearth-frame-policy: HEARTH_FRAME_ANCESTORS has '$origin', which is not an origin (https://name[:port]); the editor is shown in no site's frame until it is put right" >&2
      policy="frame-ancestors 'self'"
      break
    fi
  done
fi
printf 'set $hearth_frame_policy "%s";\n' "$policy"
