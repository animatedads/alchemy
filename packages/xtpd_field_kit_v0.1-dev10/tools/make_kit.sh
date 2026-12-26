#!/bin/sh
# make_kit.sh PACKAGES -- makes this kit from the one before it: dev9's files unchanged, with xtpd v0.1-dev4 beside v0.1-dev3 and used in its place.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 26 Dec 2026.  The same inputs give the same bytes.
# The folder in the kit keeps its name xtpd-0.1-dev3: it unpacks in place over a node's kit, and the hooks in a node's services.txt name that folder.
set -eu
P=$(cd "$1" && pwd); H=$(cd "$(dirname "$0")/.." && pwd); N=xtpd-0.1-dev3; W=$(mktemp -d); trap 'rm -rf -- "${W:?}"' EXIT
(cd "$P/xtpd_field_kit_v0.1-dev9" && sha256sum -c --quiet xtpd-field-kit-0.1-dev9.tar.gz.sha256)
tar -C "$W" -xzf "$P/xtpd_field_kit_v0.1-dev9/xtpd-field-kit-0.1-dev9.tar.gz"; K=$W/$N
cp -RL "$P/oorexx_xtpd_v0.1-dev4" "$K/pkg/"; cp "$H/tools/xtpd_edit.rex" "$K/bin/xtpd_edit.rex"
sed -i 's#oorexx_xtpd_v0\.1-dev3#oorexx_xtpd_v0.1-dev4#g' "$K/bin/kit-rexx" "$K/bin/selftest" "$K/systemd/xtpd.service"
sed -i 's#Description=xtpd 0\.1-dev3#Description=xtpd 0.1-dev4#' "$K/systemd/xtpd.service"
find "$K/pkg/oorexx_xtpd_v0.1-dev4" -type d -exec chmod 755 {} +; find "$K/pkg/oorexx_xtpd_v0.1-dev4" -type f -exec chmod 644 {} +
cd "$K"; find . -type f ! -name SHA256SUMS | LC_ALL=C sort | xargs sha256sum > SHA256SUMS
cd "$W"; tar --format=gnu --sort=name --owner=0 --group=0 --numeric-owner --mtime=2026-12-26T00:00:00Z -cf - "$N" | gzip -9n > "$H/xtpd-field-kit-0.1-dev10.tar.gz"
cd "$H"; sha256sum xtpd-field-kit-0.1-dev10.tar.gz | tee xtpd-field-kit-0.1-dev10.tar.gz.sha256
