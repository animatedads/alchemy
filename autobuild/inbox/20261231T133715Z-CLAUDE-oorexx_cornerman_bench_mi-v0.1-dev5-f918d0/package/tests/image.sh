#!/bin/bash
# image.sh OUT - one grid MI image with scratch keys, made by the grid kit's own builder; the authority folder stays in OUT.auth
# After the grid chat's tests/qualify/it_boot_umi.sh (Claude (Opus 5.6)).  Code: Claude (Opus 5.6), 28 Dec 2026.  Architecture: Tom Dyer.
#   BUNDLE= KIT= REXX_BIN= bash image.sh OUT
set -euo pipefail; : "${BUNDLE:?}" "${KIT:?}" "${REXX_BIN:?}"; O=$1; N=MN1-ED209A; A="$O.auth"; rm -rf "$A" "$O.nsh"; mkdir -p "$O.nsh"
GRID_XTP_UDP_PORT=39336 bash "$KIT/scripts/generate_grid_commissioning.sh" "$KIT/config/grid-minimum-8x2-xtp.txt" "$A" >/dev/null
tar -xzf "$BUNDLE/newshell/newshell-kit.tar.gz" -C "$O.nsh"
REXX_PATH="$KIT/deps:$KIT/deps/alchemy:$(dirname "$REXX_BIN")" "$REXX_BIN" "$KIT/installer/estate_decider_keys.rex" "$O.dk" "$N=$A/keys/$N.lease.key" >/dev/null; chmod 0644 "$O.dk"
source "$A/nodes/$N/node.env"; (umask 077; printf '%s\n' "$GRID_MU_KEY_HEX" > "$O.mukey")
GRID_GUEST_SERVICE_LAYER="" GRID_GUEST_NEWSHELL="$O.nsh/opt/newshell" GRID_GUEST_BUSYBOX="$(ls "$BUNDLE"/grid/busybox-static-*3.1)" GRID_GUEST_MUKEY_FILE="$O.mukey" GRID_GUEST_LEASE_KEY_FILE="$A/keys/$N.lease.key" \
GRID_GUEST_DECIDER_KEYS_FILE="$O.dk" GRID_GUEST_SITE=us-newyork bash "$KIT/scripts/build_grid_mn_initramfs.sh" "$KIT/deps/rexxos-dev5-base-initramfs.cpio" "$O" REXXOS-GRID-1 "$N" MU-ED209A t @file \
  "$GRID_ROUTE_ID" "$GRID_MU_MAC" "$A/nodes/$N/peers.manifest" "$A/nodes/$N/peers-connect" "$A/nodes/$N/xtp.routes.tsv"
