#!/bin/bash
# pack_deployer.sh BUNDLE_FOLDER PACKAGE_FOLDER -- makes the deployer's archive, the same bytes each time, and its .sha256.  Claude (Opus 5.6)
#   BUNDLE_FOLDER is .../rexxos-node-deploy-0.1-devNN (the unpacked bundle that you changed), PACKAGE_FOLDER is .../rexxos_node_deploy_v0.1-devNN.
#   DATE=2026-12-31 sets the date in the archive (default: today).  The µMI starter's kit is made before, by its own kit/make_kit.sh, into umistarter/.
set -euo pipefail; B=$(cd "$1" && pwd); D=$(cd "$2" && pwd); V=$(basename "$B"); rm -f "$D"/rexxos-node-deploy-*.tar.gz*
(cd "$(dirname "$B")" && tar --format=gnu --owner=0 --group=0 --numeric-owner --sort=name --mtime="${DATE:-$(date -u +%F)} 00:00:00Z" -cf - "$V" | gzip -9n) > "$D/$V.tar.gz"
cd "$D"; sha256sum "$V.tar.gz" | tee "$V.tar.gz.sha256"
