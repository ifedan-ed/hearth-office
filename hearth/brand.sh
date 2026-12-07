#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Hearth contributors
# SPDX-License-Identifier: AGPL-3.0-only
#
# brand.sh DS_ROOT DENYLIST
#
# Hearth Office shows no ONLYOFFICE logo anywhere (Hearth, 2026-12-07).
# The editors take Hearth Office's from web-apps' theme/hearth at their
# build; this puts the same pictures, from the editors' installed copies,
# over the logos of the two pages outside the editors that the image
# still carries (the admin panel, switched off, and the welcome folder's
# favicon), then checks every file under /var/www/euro-office against
# DENYLIST (onlyoffice-logos.md5) and stops the build on any match.
# Run at image build before precompress.sh, so the brotli copies are made
# from the new files.
set -euo pipefail
ds=$1 deny=$2
fail() { echo "brand.sh: $*" >&2; exit 1; }
img=$ds/web-apps/apps/common/main/resources/img/header
fav=$ds/web-apps/apps/documenteditor/main/resources/img/favicon.ico
admin=$ds/server/AdminPanel/client/build

# put SRC DEST: DEST must exist (a moved file stops the build).
put() { [ -f "$2" ] || fail "$2 moved"; install -m 0444 "$1" "$2"; }
put "$img/header-logo_s.svg" "$admin/static/AppLogo.svg"
put "$img/dark-logo_s.svg" "$admin/static/AppMenuLogo.svg"
put "$fav" "$admin/images/favicon.ico"
put "$fav" /var/www/euro-office/documentserver-example/welcome/css/favicon.ico

# Every file's sum first, then the search: a failing md5sum stops the
# build here instead of reading as "nothing found".
work=$(mktemp -d)
grep -v '^#' "$deny" | awk 'NF {print $1}' > "$work/deny"
[ "$(wc -l < "$work/deny")" -gt 0 ] || fail "the deny list is empty"
find /var/www/euro-office -type f ! -name '*.br' -print0 | xargs -0 md5sum > "$work/all"
found=0
grep -F -f "$work/deny" "$work/all" > "$work/found" || found=$?
case $found in
  0) fail "ONLYOFFICE logos are still in the image:
$(cat "$work/found")" ;;
  1) rm -rf "$work" ;;
  *) fail "the search for ONLYOFFICE logos failed (status $found)" ;;
esac
