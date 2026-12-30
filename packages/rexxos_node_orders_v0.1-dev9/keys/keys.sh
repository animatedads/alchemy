#!/bin/sh
# keys.sh NODE... -- FOR TOM, BY HAND, on his PC, in the directory that holds sshnode.sh.  No agent runs it.
# It makes the key umi.run.ed209m once, in ~/umikey (mode 600), and puts the same key on each NODE: ed209m and ed209b (ed209a when approved).
# No key is printed.  Run it again for another node: the key that is there is used.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 28 Dec 2026.
set -eu; H=$(cd "$(dirname "$0")" && pwd); S=${KEYS_SERVICE:-umi.run.ed209m}; D=${KEYS_DIR:-$HOME/umikey}; SN=./sshnode.sh
[ $# -gt 0 ] || { echo "usage: sh $0 ed209m ed209b"; exit 2; }
for n in "$@"; do case "$n" in ed209a|ed209b|ed209m) ;; *) echo "STOP $n is not ed209a, ed209b or ed209m; nothing was done"; exit 2 ;; esac; done
[ -x $SN ] || { echo "STOP no sshnode.sh in $PWD; nothing was done"; exit 2; }
if [ ! -f "$D/service.keys" ]; then
  B=$H/../../rexxos_node_deploy_v0.1-dev58; W=$(mktemp -d); trap 'rm -rf -- "${W:?}"' EXIT HUP INT TERM
  ( cd "$B" && sha256sum -c --quiet rexxos-node-deploy-0.1-dev58.tar.gz.sha256 )
  tar -xzf "$B/rexxos-node-deploy-0.1-dev58.tar.gz" -C "$W"; sh "$W/rexxos-node-deploy-0.1-dev58/umi_key.sh" "$D" "$S"
fi
[ "$(cut -f1 "$D/service.keys")" = "$S" ] || { echo "STOP $D/service.keys is not the key $S; nothing was sent"; exit 1; }
bad=0
for n in "$@"; do
  if [ "$n" = ed209m ]; then t=/root; u=''; else t=/home/opc; u='sudo -n'; fi
  $SN --transfer "$n" "$H/place.sh" "$t/umi-place.sh" && $SN --transfer "$n" "$D/service.keys" "$t/umi-place.key" && $SN "$n" $u sh "$t/umi-place.sh" "$t/umi-place.key" || { echo "FAIL $n"; bad=1; }
done
[ $bad = 0 ] && echo "KEYS DONE: $*" || { echo "KEYS NOT DONE on every node: see above"; exit 1; }
