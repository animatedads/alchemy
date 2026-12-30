#!/bin/sh
# install.sh [FOLDER] -- puts the desk and the logging it uses into one folder, ~/signing-desk if none is named.
# oorexx_signing_desk v0.1-dev1.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 31 Dec 2026.  No root.
set -eu; H=$(cd "$(dirname "$0")" && pwd); T=${1:-$HOME/signing-desk}
L=$H/../oorexx_logging_v0.7/src; [ -f "$L/LoggingCore.cls" ] || { echo "STOP oorexx_logging_v0.7 is not beside this package"; exit 1; }
mkdir -p "$T.new/lib"; cp -R "$H/src" "$H/bin" "$H/nodes" "$H/desk" "$H/apply" "$H/README.md" "$T.new/"; cp "$L"/*.cls "$T.new/lib/"
rm -rf "${T:?}.old"; [ ! -e "$T" ] || mv "$T" "$T.old"; mv "$T.new" "$T"; rm -rf "${T:?}.old"
echo "Installed.  Start it with:"; echo "$T/desk"
