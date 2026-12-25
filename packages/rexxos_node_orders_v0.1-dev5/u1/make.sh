#!/bin/sh
# make.sh BUNDLE.tar.gz OUT.tar.gz -- order U1 as one file, from the published deployer bundle: its starter kit and its ooRexx.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 25 Dec 2026.  The same bundle gives the same archive.
set -eu; B=$1; O=$2; H=$(cd "$(dirname "$0")" && pwd); W=$(mktemp -d); trap 'rm -rf -- "${W:?}"' EXIT
tar -xzf "$B" -C "$W" --wildcards '*/umistarter/*' '*/runtime/oorexx/*'; D=$(echo "$W"/rexxos-node-deploy-*); mkdir -p "$W/umi-check/kit"
tar -xzf "$D/umistarter/umi-starter-kit.tar.gz" -C "$W/umi-check/kit" --strip-components=1
cp -R "$D/runtime/oorexx" "$W/umi-check/oorexx"; cp "$H/run.sh" "$W/umi-check/run.sh"
cd "$W/umi-check"; chmod -R u+rwX,go+rX,go-w .; find . -type f ! -name MANIFEST.sha256 ! -path './kit/MANIFEST.sha256' | LC_ALL=C sort | xargs sha256sum > "$W/m"; mv "$W/m" MANIFEST.sha256; chmod 644 MANIFEST.sha256
cd "$W"; tar --format=gnu --sort=name --owner=0 --group=0 --numeric-owner --mtime=2026-12-25T00:00:00Z -cf - umi-check | gzip -9n > "$O"
