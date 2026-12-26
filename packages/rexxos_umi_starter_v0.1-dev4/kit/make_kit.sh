#!/bin/sh
# make_kit.sh PACKAGES OUT.tar.gz -- the starter and all it needs, as one folder for a management unit.
# rexxos_umi_starter v0.1-dev4.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 25 Dec 2026.
# PACKAGES is the packages folder of a clone of the estate.  The same inputs give the same bytes.  MANIFEST.sha256 names every file.
set -eu
P=$(cd "$1" && pwd); O=$2; H=$(cd "$(dirname "$0")/.." && pwd); V=0.1-dev4; N=umi-starter-$V
W=$(mktemp -d); trap 'rm -rf -- "${W:?}"' EXIT; K=$W/$N/packages; mkdir -p "$K" "$W/$N/bin"
take() { for f in "$@"; do mkdir -p "$K/$(dirname "$f")"; cp -RL "$P/$f" "$K/$f"; done; }
mkdir -p "$K/rexxos_umi_starter_v$V"; cp -R "$H/src" "$H/bin" "$H/README.md" "$K/rexxos_umi_starter_v$V/"
cp "$H/kit/umi-starter" "$W/$N/bin/umi-starter"
E=rexxos_grid_emulator_v0.1-dev68
for c in UmiHost UmiNativeHost UmiProfile UmiProvision; do take $E/src/$c.cls; done
# what those classes name in turn, from the emulator's own folder
more=1; while [ $more = 1 ]; do more=0
  for r in $(cat "$K/$E/src"/*.cls | sed -n "s/^::requires *[\"']\([A-Za-z0-9_]*\.cls\)[\"'].*/\1/p" | sort -u); do
    if [ -f "$P/$E/src/$r" ] && [ ! -f "$K/$E/src/$r" ]; then take $E/src/$r; more=1; fi; done; done
take $E/umimessage/umimessage.so $E/README.md
B=rexxos_umi_guest_bundles_v0.1-dev7; take $B/bank $B/bin $B/qemu-umi $B/README.md
take umi_abi2_witness_v0.1-dev5/bios/umi-bios.bin
take oorexx_crypto_v0.8.6/src oorexx_crypto_v0.8.6/native runtime_reference_v0.4/src oorexx_foreign_runtime_v0.22.6/rexx
for f in "$P"/oorexx_foreign_runtime_v0.22.6/build/*.so*; do case $f in *python*) ;; *) take "${f#"$P"/}" ;; esac; done
take oorexx_logging_v0.7/src oorexx_queue_fabric_v0.9-dev15/src alchemy_objects_v0.8/src oorexx_socket_provider/src
take oorexx_cornerman_v0.1-dev38/CornermanWire.cls oorexx_unix_socket_v0.6
cd "$W/$N"; find . -type d -exec chmod 755 {} +; find . -type f -exec chmod 644 {} +
chmod 755 bin/umi-starter "packages/$B/qemu-umi/qemu-umi"
find . -type f ! -name MANIFEST.sha256 | LC_ALL=C sort | xargs sha256sum > MANIFEST.sha256
# --format=gnu: where tar writes the pax format by itself, it puts times and its own process number into the archive
cd "$W"; tar --format=gnu --sort=name --owner=0 --group=0 --numeric-owner --mtime=2026-12-25T00:00:00Z -cf - "$N" | gzip -9n > "$O"
sha256sum "$O"
