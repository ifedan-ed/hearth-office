#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Hearth contributors
# SPDX-License-Identifier: AGPL-3.0-only
#
# root-page.sh SRC
#
# The engine's own address shows a plain Hearth Office page with status
# 200 (Hearth, 2026-12-07: no redirect, no link to the admin panel).
# Upstream sent / to its welcome page, which links the admin panel and the
# example and shows Euro-Office's install guides. SRC is hearth/root: the
# page goes to /var/www/euro-office/hearth-root and root.conf replaces
# upstream's one "location = /" line; the welcome page's guides are taken
# out of the image (the pages the engine shows for a switched-off admin
# panel or example stay, unlinked). Run at image build before
# frame-ancestors.sh, which checks root.conf's headers.
set -euo pipefail
src=$1
fail() { echo "root-page.sh: $*" >&2; exit 1; }
ds=/etc/euro-office/documentserver/nginx/includes/ds-docservice.conf
old='location = / { return 302 $the_scheme://$the_host$the_prefix/welcome/; }'
new='include /etc/nginx/hearth/root.conf;'

install -d -m 0755 /var/www/euro-office/hearth-root
install -m 0444 "$src/index.html" /var/www/euro-office/hearth-root/index.html
install -d /etc/nginx/hearth
install -m 0644 "$src/root.conf" /etc/nginx/hearth/root.conf

[ "$(grep -cxF "$old" "$ds")" = 1 ] || fail "upstream's welcome redirect moved"
# Written through the file, not replaced: /etc/nginx/includes links to it.
edited=$(O=$old N=$new awk '$0 == ENVIRON["O"] {print ENVIRON["N"]; next} {print}' "$ds")
printf '%s\n' "$edited" > "$ds"
[ "$(grep -cxF "$new" "$ds")" = 1 ] || fail "root.conf was not included"
if grep -q 'welcome/;' "$ds"; then fail "a redirect to the welcome page is left"; fi

welcome=/var/www/euro-office/documentserver-example/welcome
for page in docker.html k8s.html linux.html linux-rpm.html win.html; do
  [ -f "$welcome/$page" ] || fail "the welcome page $page moved"
  rm -f "$welcome/$page"
done
