#!/bin/sh
# Alchemy Autobuild v0.5.4 service installer. Author: Claude (Opus 5.6), 2026-12-29. Architecture: Tom Dyer.
# Writes the user unit only. It does not start, stop or restart anything, and never overwrites config.json.
# It installs the copy it lies in, so v0.5.4 can be put to work before it has been through the queue itself.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT="${ALCHEMY_AUTOBUILD_ROOT:-$HOME/alchemy-autobuild}"
REPO="$ROOT/repo"
ENTRY="$HERE/alchemy_autobuild.py"
UNIT="$HOME/.config/systemd/user/alchemy-autobuild.service"

[ -d "$REPO/.git" ] || { echo "autobuild repo checkout not found at $REPO" >&2; exit 2; }
[ -f "$ROOT/config.json" ] || { echo "no $ROOT/config.json: install v0.5.2 first" >&2; exit 2; }
for v in 0.5.2 0.5.1 0.5 0.4.2 0.4.1 0.4 0.3; do
  [ -d "$REPO/packages/alchemy_autobuild_v$v" ] || { echo "v$v dependency missing in $REPO/packages" >&2; exit 2; }
done

# Prove the entry point starts before installing it.
ALCHEMY_REPO_ROOT="$REPO" /usr/bin/python3 "$ENTRY" --config "$ROOT/config.json" --print-config > /dev/null

mkdir -p "$(dirname "$UNIT")"
[ ! -f "$UNIT" ] || cp "$UNIT" "$ROOT/alchemy-autobuild.service.before-v0.5.4"
cat > "$UNIT" <<UNITEND
[Unit]
Description=Alchemy deterministic autobuild relay (v0.5.4)
After=network-online.target
Wants=network-online.target
StartLimitIntervalSec=0

[Service]
Type=simple
Environment="ALCHEMY_REPO_ROOT=$REPO"
ExecStart=/usr/bin/python3 "$ENTRY" --config "$ROOT/config.json"
Restart=on-failure
RestartSec=10

[Install]
WantedBy=default.target
UNITEND
echo "Installed Alchemy Autobuild v0.5.4 service definition (not started)"
echo "The unit it replaced is kept in $ROOT/alchemy-autobuild.service.before-v0.5.4"
