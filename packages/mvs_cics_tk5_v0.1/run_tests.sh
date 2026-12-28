#!/bin/sh
# Host tests need MasWire from the MAS package; in the estate that is
# mvs_alchemy_services. Locally fall back to the mvs-mq tree.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
MAS=""
for d in "$ALCHEMY_REPO_ROOT/packages/mvs_alchemy_services_v0.1-dev4-mq-queue-fabric/HOST/src" \
         "$HOME/workspace/mvs-mq/mas/HOST/src"; do
  if [ -f "$d/MasWire.cls" ]; then MAS="$d"; break; fi
done
if [ -z "$MAS" ]; then echo "MasWire.cls not found - set ALCHEMY_REPO_ROOT"; exit 1; fi
REXX=$(command -v rexx || echo "$HOME/workspace/oorexx-local/bin/rexx")
CICS_HOST_DIR="$HERE/host" CICS_REXX="$REXX" REXX_PATH="$HERE/host:$MAS:$HOME/workspace/oorexx-local/bin" "$REXX" "$HERE/host/tests/test_cics.rex"
