#!/bin/sh
# Alchemy Autobuild v0.5.10 service installer. Author: Claude (Fable 5.2), 2026-12-29; v0.5.7: Claude (Opus 5.6), 2026-12-30; v0.5.8: Claude (Fable 5.2), 2026-12-31; v0.5.10: Claude (Sonnet 5.6), 2026-12-31. Architecture: Tom Dyer.
#
#   sh bootstrap.sh            install: write the user unit, and point every drop-in that starts Autobuild at this version
#   sh bootstrap.sh --check    say what systemd will start and what is running now; exit 1 unless both are this version
#
# It does not start, stop, restart or reload anything, and never overwrites config.json.
# It installs the copy it lies in.
#
# Why the drop-ins: on 29 Dec 2026 the v0.5.4 installer wrote the unit, and the service went on running v0.5.2.
# A drop-in (alchemy-autobuild.service.d/50-oorexx-runtime.conf) sets ExecStart again, to start Autobuild through
# rexxenv.sh, and a drop-in wins over the unit. An installer that writes only the unit installs nothing.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
VERSION=0.5.10
ROOT="${ALCHEMY_AUTOBUILD_ROOT:-$HOME/alchemy-autobuild}"
REPO="$ROOT/repo"
ENTRY="$HERE/alchemy_autobuild.py"
UNIT="$HOME/.config/systemd/user/alchemy-autobuild.service"
DROPINS="$UNIT.d"
ANY='[^ "'"'"']*/alchemy_autobuild_v[0-9][0-9.]*/alchemy_autobuild\.py'    # the entry point of any version, as a path

if [ "${1:-}" = "--check" ]; then
  LOADED=$(systemctl --user show alchemy-autobuild -p ExecStart --no-pager)
  PID=$(systemctl --user show alchemy-autobuild -p MainPID --value --no-pager)
  RUNNING=none
  [ "$PID" = 0 ] || [ ! -r "/proc/$PID/cmdline" ] || RUNNING=$(tr '\0' ' ' < "/proc/$PID/cmdline")
  echo "wanted:  $ENTRY"
  echo "systemd: $LOADED"
  echo "running: pid $PID: $RUNNING"
  BAD=0
  case "$LOADED" in *"$ENTRY"*) ;; *) BAD=1
    echo "FAIL: systemd will not start v$VERSION. Run: systemctl --user daemon-reload"
    echo "      If it still fails, a drop-in in $DROPINS sets another ExecStart." ;; esac
  case "$RUNNING" in *"$ENTRY"*) ;; *) BAD=1
    echo "FAIL: the running service is not v$VERSION. Run: systemctl --user restart alchemy-autobuild" ;; esac
  [ "$BAD" = 0 ] && echo "PASS: Autobuild v$VERSION is installed and running"
  exit "$BAD"
fi

[ -d "$REPO/.git" ] || { echo "autobuild repo checkout not found at $REPO" >&2; exit 2; }
[ -f "$ROOT/config.json" ] || { echo "no $ROOT/config.json: install v0.5.2 first" >&2; exit 2; }
for v in 0.5.8 0.5.7 0.5.6 0.5.4 0.5.2 0.5.1 0.5 0.4.2 0.4.1 0.4 0.3; do
  [ -d "$REPO/packages/alchemy_autobuild_v$v" ] || { echo "v$v dependency missing in $REPO/packages" >&2; exit 2; }
done
/usr/bin/python3 -c 'import os, sys; sys.exit(0 if hasattr(os, "unshare") else 1)' || {
  echo "python3 is older than 3.12: the rooms cannot be built (set \"sandbox\": \"off\" to go on without them)" >&2; exit 2; }

# Prove the entry point starts before installing it.
ALCHEMY_REPO_ROOT="$REPO" /usr/bin/python3 "$ENTRY" --config "$ROOT/config.json" --print-config > /dev/null

# Say what the slots will cost and whether the rooms can be built here. Nothing is refused for it:
# a slot without room on the disk is not used, and without rooms a slot still has its own checkout and TMPDIR.
TREE=$(git -C "$REPO" ls-tree -r -l HEAD 2>/dev/null | awk '{s+=$4} END {printf "%d", s/1048576}')
FREE=$(df -Pm "$ROOT" | awk 'NR==2 {print $4}')
echo "Each slot keeps its own checkout: about $TREE MB. Free on this disk: $FREE MB."
if /usr/bin/python3 "$REPO/packages/alchemy_autobuild_v0.5.6/sandbox_exec.py" --tmp "$ROOT/slots/probe-tmp" --probe >/dev/null 2>&1; then
  echo "Rooms (own /tmp, /dev/shm, IPC, network): this machine can build them."
else
  echo "Rooms: this machine can NOT build them (user namespaces). Slots will run without them."
fi
rmdir "$ROOT/slots/probe-tmp" 2>/dev/null || true

STAMP=$(date -u +%Y%m%dT%H%M%SZ)
mkdir -p "$(dirname "$UNIT")"
[ ! -f "$UNIT" ] || cp "$UNIT" "$ROOT/alchemy-autobuild.service.before-v$VERSION"
cat > "$UNIT" <<UNITEND
[Unit]
Description=Alchemy deterministic autobuild relay (v$VERSION)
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
echo "Wrote $UNIT"
echo "  the unit it replaced: $ROOT/alchemy-autobuild.service.before-v$VERSION"

# A drop-in that sets ExecStart wins over the unit. Point each one that starts Autobuild at this version.
# Only the path of the entry point changes; what the drop-in wraps round it (rexxenv.sh) stays.
OTHER=0
ENTRY_SED=$(printf '%s' "$ENTRY" | sed 's/[&#\\]/\\&/g')
if [ -d "$DROPINS" ]; then
  for f in "$DROPINS"/*.conf; do
    [ -f "$f" ] || continue
    grep -q '^[[:space:]]*ExecStart[[:space:]]*=' "$f" || continue
    if grep "$ANY" "$f" | grep -qv -F "$ENTRY"; then
      cp "$f" "$ROOT/$(basename "$f").before-v$VERSION.$STAMP"
      sed "s#$ANY#$ENTRY_SED#g" "$f" > "$f.new"
      mv "$f.new" "$f"
      echo "Changed drop-in $f: it now starts v$VERSION"
      echo "  as it was: $ROOT/$(basename "$f").before-v$VERSION.$STAMP"
    elif grep -q -F "$ENTRY" "$f"; then
      echo "Drop-in $f already starts v$VERSION"
    elif grep '^[[:space:]]*ExecStart[[:space:]]*=' "$f" | grep -q '=[[:space:]]*[^[:space:]]'; then
      OTHER=1
      echo "WARNING: drop-in $f sets an ExecStart that this installer does not understand." >&2
      echo "         It wins over the unit. Edit it by hand so that it starts: $ENTRY" >&2
    fi
  done
fi

echo "Installed Alchemy Autobuild v$VERSION service definition (nothing started, nothing reloaded)."
echo "Now run these three, in this order. The last one must say PASS:"
echo "  systemctl --user daemon-reload"
echo "  systemctl --user restart alchemy-autobuild"
echo "  sh $HERE/bootstrap.sh --check"
[ "$OTHER" = 0 ] || exit 3
