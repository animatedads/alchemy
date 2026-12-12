#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
REXX_BIN=${REXX_BIN:-rexx}
"$REXX_BIN" -v
"$REXX_BIN" tests/test_job.rex estate/UsbInventoryAuditJob.cls estate/inventory.txt
