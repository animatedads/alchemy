#!/bin/bash
# setup.sh -- makes the workbench of the grid chat from the repository: everything a boot test needs, in one folder.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 31 Dec 2026.
#   ALCHEMY_REPO_ROOT=/home/claude/alchemy bash setup.sh [FOLDER]        (default: /home/claude/bench)
# Needs root and Ubuntu 24.04.  It changes nothing outside FOLDER but for missing Ubuntu packages, which it installs with apt.
# Run it again at any time: it makes only what is not there.  No key of the estate is used or made: the certificate is a scratch one.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); R=${ALCHEMY_REPO_ROOT:?the alchemy checkout}; F=${1:-/home/claude/bench}; P=$R/packages
V=${NODE_DEPLOY:-$(ls -d "$P"/rexxos_node_deploy_v0.1-dev* | sort -V | tail -1 | sed 's/.*-dev//')}
say() { echo "[setup] $*"; }
[ "$(id -u)" = 0 ] || { echo "needs root" >&2; exit 77; }
miss=""; for t in qemu-system-x86_64:qemu-system-x86 cpio:cpio gcc:gcc make:make openssl:openssl curl:curl ip:iproute2 sqlite3:sqlite3 /usr/libexec/virtiofsd:virtiofsd setpriv:util-linux strings:binutils; do
  command -v "${t%%:*}" >/dev/null || miss="$miss ${t##*:}"; done
if [ -n "$miss" ]; then say "install$miss"; (apt-get update -q && DEBIAN_FRONTEND=noninteractive apt-get install -yq --no-install-recommends $miss) >/tmp/workbench-apt.log 2>&1 || { tail -5 /tmp/workbench-apt.log; exit 1; }; fi
mkdir -p "$F/layers" "$F/scratch" "$F/logs"
B=$F/deploy-dev$V
if [ ! -d "$B" ]; then say "deployer dev$V"; D=$P/rexxos_node_deploy_v0.1-dev$V; (cd "$D" && sha256sum -c --quiet ./*.tar.gz.sha256); T=$(mktemp -d); tar -xzf "$D/rexxos-node-deploy-0.1-dev$V.tar.gz" -C "$T"; mv "$T/rexxos-node-deploy-0.1-dev$V" "$B"; rmdir "$T"; fi
ln -sfn "$B" "$F/deploy"
KIT=$F/kit-dev$V
if [ ! -f "$KIT/ready" ]; then say "grid kit and its native XTP library"; rm -rf "${KIT:?}"; mkdir "$KIT"; tar -xzf "$B/grid/rexxos-machine-install-candidate3-g5.tar.gz" -C "$KIT" --strip-components=1
  OOREXX_INCLUDE=$B/runtime/oorexx/include bash "$KIT/grid/installer/rebuild_native_xtp.sh" "$KIT/grid" >"$F/logs/xtp.log" 2>&1 || { tail -5 "$F/logs/xtp.log"; exit 1; }; touch "$KIT/ready"; fi
ln -sfn "$KIT" "$F/kit"
[ -d "$F/newshell/opt/newshell" ] || { say "NewShell"; mkdir -p "$F/newshell"; tar -xzf "$B/newshell/newshell-kit.tar.gz" -C "$F/newshell"; }
say "kernel and library layers (prebuilt: see prebuilt/README.md)"; (cd "$HERE/prebuilt" && sha256sum -c --quiet SHA256SUMS); cp "$HERE"/prebuilt/rexxos-* "$F/"; cp "$HERE"/prebuilt/*.cpio* "$HERE"/prebuilt/*.manifest "$HERE"/prebuilt/*.deps "$F/layers/"
bash "$HERE/scratchcert.sh" "$F"
cat > "$F/env.sh" <<X
# . env.sh : the bundle's own ooRexx and the paths of this workbench
export BENCH=$F BENCH_KIT=$HERE ALCHEMY_REPO_ROOT=$R REPO_ROOT=$R BUNDLE=$B NODEDEPLOY_NEWSHELL=$F/newshell/opt/newshell NODEDEPLOY_STATE=$F/logs/deploy
export PATH=$B/runtime/oorexx/bin:\$PATH REXX_PATH=$B/runtime/oorexx/bin LD_LIBRARY_PATH=$B/runtime/oorexx/lib
X
say "ready: . $F/env.sh"
