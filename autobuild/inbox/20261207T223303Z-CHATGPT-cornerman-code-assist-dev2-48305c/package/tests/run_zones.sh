#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
sha256sum -c tests/zones/SEAL.sha256
exec rexx "$PWD/tests/with_zone_crypto.rex"
