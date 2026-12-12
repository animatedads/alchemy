#!/usr/bin/env bash
set -euo pipefail
: "${REXX:?set REXX to ooRexx interpreter}"
D="$(cd "$(dirname "$0")" && pwd)"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
export WEBDAV_TEST_STAGE_ROOT="$STAGE"
bash "$D/test_dev6_https_streaming_static.sh"
"$REXX" "$D/test_core.rex"
"$REXX" "$D/test_sequential_media.rex"
"$REXX" "$D/test_https_adapter.rex"
"$REXX" "$D/test_dev3_core_features.rex"
"$REXX" "$D/test_dev3_https_semantics.rex"
"$REXX" "$D/test_dev3_lock_journal.rex"
"$REXX" "$D/test_dev3_queue_objects.rex"
"$REXX" "$D/test_dev4_if_shared_locks.rex"
"$REXX" "$D/test_dev4_sync_report.rex"
"$REXX" "$D/test_dev4_sync_journal.rex"
"$REXX" "$D/test_dev4_streaming.rex"
"$REXX" "$D/test_dev5_staged_streaming.rex"
"$REXX" "$D/test_dev5_durable_properties.rex"
"$REXX" "$D/test_dev5_awstape.rex"
"$REXX" "$D/test_dev7_streaming_http.rex"
echo 'WEBDAV DEV7 RUNTIME SUITE: 15/15 PASS + STATIC PASS'
