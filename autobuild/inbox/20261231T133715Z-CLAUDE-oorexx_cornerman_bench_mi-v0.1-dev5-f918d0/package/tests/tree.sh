#!/bin/bash
# tree.sh - builds the service layer of the Bench MI with the deployer's own service_layer.sh, lays it over a grid MI's image
# and runs the start check and the host inside that tree (chroot).  A file, a library or a folder that is missing shows here.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 28 Dec 2026.  Needs root and cpio; no QEMU, no network.
#   BUNDLE=<unpacked rexxos-node-deploy> IMAGE=<made by image.sh> PACKAGES="<folder> <folder>" [LIBS=<folder of libffi and librxsock>] bash tree.sh
set -u; here=$(cd "$(dirname "$0")/.." && pwd); : "${BUNDLE:?}" "${IMAGE:?}" "${PACKAGES:?}"
T=$(mktemp -d /var/tmp/benchtree.XXXXXX); H=""
trap '[ -n "$H" ] && kill "$H" 2>/dev/null; umount "$T/r/proc" "$T/r/dev" 2>/dev/null; [ -n "${KEEP:-}" ] && echo "kept $T" || rm -rf "$T"' EXIT
rc=0; pass() { echo "PASS $*"; }; fail() { echo "FAIL $*"; rc=1; }
mkdir -p "$T/alc/packages" "$T/r"
ln -s "$here" "$T/alc/packages/$(basename "$here")"
for p in $(NODEDEPLOY_STATE="$T/nd" sh "$BUNDLE/service_layer.sh" --alchemy "$T/alc" --work "$T/w" needs "$here/services/bench.service" | sed 's#packages/##'); do
  [ -e "$T/alc/packages/$p" ] && continue
  for d in $PACKAGES; do [ -d "$d/$p" ] && ln -s "$d/$p" "$T/alc/packages/$p" && break; done
  [ -e "$T/alc/packages/$p" ] || fail "package $p is not in $PACKAGES"
done
NODEDEPLOY_STATE="$T/nd" sh "$BUNDLE/service_layer.sh" --alchemy "$T/alc" --work "$T/w" --net 4 --resolver 10.209.4.1 --node newyork1 --zone US --conf to=127.0.0.1:7462 build "$here/services/bench.service" > "$T/layer.out" 2>&1
L=$(ls "$T"/w/layers/*.cpio 2>/dev/null); [ -s "$L" ] && pass "layer $(basename "$L"), $(($(stat -c %s "$L")/1048576)) MB" || { fail layer; tail -5 "$T/layer.out"; exit 1; }
(cd "$T/r" && cpio -idm --quiet < "$IMAGE"; mkdir -p proc dev tmp; [ -n "${LIBS:-}" ] && cp -a "$LIBS"/. usr/local/lib/; cpio -idmu --quiet < "$L")
mount -t proc proc "$T/r/proc"; mount --bind /dev "$T/r/dev"
sed -i 's/listen=10.209.4.2:7461/listen=127.0.0.1:7461/' "$T/r/etc/bench/bench.conf"      # there is no service NIC in a tree
grep -q 'zone=US' "$T/r/etc/bench/bench.conf" || fail zone
sv="$T/r/etc/grid/service"; V=$(sed -n 's/^setenv \([A-Z_]*\) /\1=/p' "$sv")
in_mi() { env -i PATH=/bin:/usr/bin:/usr/local/bin $V "$(command -v chroot)" "$T/r" "$@"; }
check=$(sed -n 's/^check //p' "$sv"); run=$(sed -n 's/^run //p' "$sv"); dir=$(sed -n 's/^dir //p' "$sv"); [ -d "$T/r$dir" ] && pass "folder $dir" || fail "folder $dir"
mkdir -p "$T/r/etc/bench/secrets"
in_mi $check > "$T/c0" 2>&1; [ $? = 1 ] && grep -q "FAIL key of the link" "$T/c0" && pass "without its keys the check says no" || { fail "check without keys"; tail -5 "$T/c0"; }
(umask 077; od -An -tx1 -N32 /dev/urandom | tr -d ' \n' > "$T/r/etc/bench/secrets/link.key"; printf 'umi.run.bench\t00000000000000b1\tencrypt\tchacha20poly1305\t%s\n' "$(od -An -tx1 -N32 /dev/urandom | tr -d ' \n')" > "$T/r/etc/bench/secrets/umi.keys")
sed -i 's/mac=auto/mac=02:52:53:01:00:04/' "$T/r/etc/bench/bench.conf"
in_mi $check > "$T/c1" 2>&1 && pass "the start check" || fail "the start check"; sed 's/^/  /' "$T/c1" | cut -c1-200
grep -q "$(cut -c1-20 "$T/r/etc/bench/secrets/link.key")" "$T/c0" "$T/c1" && fail "a key was written out"
in_mi $run > "$T/h" 2>&1 & H=$!
for i in $(seq 200); do grep -q "host READY\|REFUSED\|rror" "$T/h" && break; sleep 0.1; done
grep -q "host READY plugin bench" "$T/h" && pass "$(grep READY "$T/h")" || { fail "host"; tail -8 "$T/h"; }
pr=$(pgrep -f "cornerman_plugin_host.rex --config /etc/bench/bench.conf" | tail -1); [ -n "$pr" ] && echo "  memory of the host at rest: $(awk '/VmRSS/{print int($2/1024)}' /proc/$pr/status) MB"
touch "$T/r/var/lib/bench/state/host.stop"; for i in $(seq 150); do kill -0 $H 2>/dev/null || break; sleep 0.1; done
kill -0 $H 2>/dev/null && fail "it does not stop" || { wait $H; s=$?; H=""; [ $s = 0 ] && pass "it stops by its stop file, exit 0" || fail "exit $s"; }
[ $rc = 0 ] && echo PASS || echo FAIL; exit $rc
