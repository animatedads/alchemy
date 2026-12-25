#!/bin/sh
# the plugin in the real core dev38 and dev39.     Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 December 2026.
set -eu
here=$(cd "$(dirname "$0")" && pwd); W=$(mktemp -d /tmp/branches-core-XXXXXX)
for c in dev38 dev39; do CORE=$c sh "$here/run_core.sh" "$W/$c"; done
rm -rf "$W"
