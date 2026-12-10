#!/usr/bin/env bash
# The MU's Queue Fabric receiver.  G6 (Claude (Opus 5.5), 9 Dec 2026): one rexx process over in-process XTP dev38
# sessions (host/qf-xtp-session-server.rex); was "qf-xtp-rpc server", which forked a handler for every request.
# The peer-TAP egress map of the dev18 helper is not used: libxtp sends on the bridge (see G6 notes, hazard H1).
set -euo pipefail
: "${GRID_ROOT:?GRID_ROOT required}"
: "${GRID_MU_ID:?GRID_MU_ID required}"
: "${GRID_XTP_INTERFACE:?GRID_XTP_INTERFACE required}"
: "${GRID_MU_ADMISSION_MANIFEST:?GRID_MU_ADMISSION_MANIFEST required}"
: "${XTP_ROUTE_FILE:?XTP_ROUTE_FILE required}"
PKG=${QF_XTP_PACKAGE_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
export QF_XTP_PACKAGE_ROOT=$PKG
export QF_XTP_MANAGER_NAME="GRID.MU.${GRID_MU_ID^^}"
# G6 S1: the receiver runs in Queue Fabric MI mode on a root of its own.  The G5 root qf-mu holds a traffic.log that
# MI mode will not open (it is an archive that needs an approved migration); it is left as it is and not read again.
export QF_XTP_ROOT="$GRID_ROOT/qf-mu-receiver"
export QF_XTP_PEERS="$GRID_MU_ADMISSION_MANIFEST"
export QF_XTP_GRID_ID=${GRID_ID:-REXXOS-GRID-1}
export QF_XTP_GRID_MU_ID=$GRID_MU_ID
export QF_XTP_GRID_SNAPSHOT_DIR="$GRID_ROOT/registrations"
# G6 S1 (stopgap for hazard H7, Tom Dyer 10 Dec 2026): MI mode with room for 8192 receipts, and a fresh Queue Fabric
# manager on the same root every 2048 receipts (RSS levels off near 100 MB), until Queue Fabric retires receipts.
export QF_XTP_RECEIVER_RECEIPTS=${QF_XTP_RECEIVER_RECEIPTS:-8192}
export QF_XTP_RECEIPT_RENEW=${QF_XTP_RECEIPT_RENEW:-2048}
# G5.3 (Claude (Opus 5.5)): the MU's job store; MIs lease jobs from it with JOB-POLL (grid_job.sh submits)
export QF_XTP_GRID_JOB_DIR="$GRID_ROOT/jobs"
# G5.4 (Claude (Opus 5.5)): the MU's Storage Fabric authority; MIs read its files with STORE-GET
export QF_XTP_GRID_STORAGE_DIR="$GRID_ROOT/storage"
export QF_XTP_SERVICE=${QF_XTP_SERVICE:-queue.transport}
# no XTP service keys in the grid yet: sessions unprotected at the XTP layer; every Queue Fabric frame is sealed end to end
export QF_XTP_SESSION_PROTECTION=${QF_XTP_SESSION_PROTECTION:-none}
mkdir -p "$QF_XTP_ROOT" "$QF_XTP_GRID_SNAPSHOT_DIR" "$QF_XTP_GRID_JOB_DIR" "$QF_XTP_GRID_STORAGE_DIR"
chmod 0700 "$QF_XTP_GRID_JOB_DIR" "$QF_XTP_GRID_STORAGE_DIR"
# listen on the bridge: the first L2 route through GRID_XTP_INTERFACE names it (its destination does not filter)
LISTEN=$(awk -F'\t' -v ifn="$GRID_XTP_INTERFACE" '$1!~/^#/ && $3=="l2" && $5==ifn && $7=="1" {print $1; exit}' "$XTP_ROUTE_FILE")
[[ -n $LISTEN ]] || { echo "MU L2: no enabled l2 route through $GRID_XTP_INTERFACE in $XTP_ROUTE_FILE" >&2; exit 70; }
export QF_XTP_LISTEN_PEERS=${QF_XTP_LISTEN_PEERS:-$LISTEN}
exec "${REXX:-rexx}" "$PKG/host/qf-xtp-session-server.rex"
