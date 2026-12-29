#!/bin/sh
# Alchemy Autobuild v0.5.5 service installer. Author: Claude (Fable 5.2), 2026-12-29. Architecture: Tom Dyer.
# Writes the user unit only. It does not start, stop or restart anything, and never overwrites config.json.
# It installs the copy it lies in.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT="${ALCHEMY_AUTOBUILD_ROOT:-$HOME/alchemy-autobuild}"
REPO="$ROOT/repo"
ENTRY="$HERE/alchemy_autobuild.py"
UNIT="$HOME/.config/systemd/user/alchemy-autobuild.service"

[ -d "$REPO/.git" ] || { echo "autobuild repo checkout not found at $REPO" >&2; exit 2; }
[ -f "$ROOT/config.json" ] || { echo "no $ROOT/config.json: install v0.5.2 first" >&2; exit 2; }
for v in 0.5.4 0.5.2 0.5.1 0.5 0.4.2 0.4.1 0.4 0.3; do
  [ -d "$REPO/packages/alchemy_autobuild_v$v" ] || { echo "v$v dependency missing in $REPO/packages" >&2; exit 2; }
done
/usr/bin/python3 -c 'import os, sys; sys.exit(0 if hasattr(os, "unshare") else 1)' || {
  echo "python3 is older than 3.12: the rooms cannot be built (set \"sandbox\": \"off\" to go on without them)" >&2; exit 2; }

# Prove the entry point starts before installing it.
ALCHEMY_REPO_ROOT="$REPO" /usr/bin/python3 "$ENTRY" --config "$ROOT/config.json" --print-config > /dev/null

# Say what the slots will cost and whether the rooms can be built here. Nothing is refused for it:
# a slot without room on the disk is not used, and without rooms a slot still has its own checkout and TMPDIR.
TREE=$(git -C "$REPO" ls-tree -r -l HEAD | awk '{s+=$4} END {printf "%d", s/1048576}')
FREE=$(df -Pm "$ROOT" | awk 'NR==2 {print $4}')
echo "Each slot keeps its own checkout: about $TREE MB. Free on this disk: $FREE MB."
if /usr/bin/python3 "$HERE/sandbox_exec.py" --tmp "$ROOT/slots/probe-tmp" --probe >/dev/null 2>&1; then
  echo "Rooms (own /tmp, /dev/shm, IPC, network): this machine can build them."
else
  echo "Rooms: this machine can NOT build them (user namespaces). Slots will run without them."
fi
rmdir "$ROOT/slots/probe-tmp" 2>/dev/null || true

mkdir -p "$(dirname "$UNIT")"
[ ! -f "$UNIT" ] || cp "$UNIT" "$ROOT/alchemy-autobuild.service.before-v0.5.5"
cat > "$UNIT" <<UNITEND
[Unit]
Description=Alchemy deterministic autobuild relay (v0.5.5)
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
echo "Installed Alchemy Autobuild v0.5.5 service definition (not started)"
echo "The unit it replaced is kept in $ROOT/alchemy-autobuild.service.before-v0.5.5"
