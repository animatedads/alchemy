#!/usr/bin/env bash
# Start Cornerman desktop (early draft). Run it as your ordinary user:
#   bash start-cornerman.sh [FOLDER]
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
here="$(cd "$(dirname "$0")" && pwd)"
command -v rexx >/dev/null || { echo "ooRexx was not found: rexx is not on your PATH."; exit 1; }
lib="$here/parts/renderer"
if ldd "$lib/liboodqt.so" | grep -q 'not found'; then
  echo "The Qt 6 part does not fit this computer:"; ldd "$lib/liboodqt.so" | grep 'not found'
  echo "It can be built here. See 'If the window does not open' in TEST-ME.txt."; exit 1
fi
p="$here/parts"
export REXX_PATH="$here/app:$p/designer:$p/agentbox:$p/logging:$p/slam:$p/browser:$p/renderer:$p/oodialog${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
# Cornerman Teach dev15 or later: CORNERMAN_TEACH, else the newest unpacked beside this folder, in your home or in Downloads
if [ -z "$CORNERMAN_TEACH" ]; then
  CORNERMAN_TEACH="$(ls -d "$here"/../cornerman_teach_client_v0.1-dev*/build/package/cornerman-teach/bin/cornerman-teach "$HOME"/cornerman_teach_client_v0.1-dev*/build/package/cornerman-teach/bin/cornerman-teach "$HOME"/Downloads/cornerman_teach_client_v0.1-dev*/build/package/cornerman-teach/bin/cornerman-teach 2>/dev/null | sed 's/.*_v0\.1-dev\([0-9]*\)\/.*/\1 &/' | awk '$1 >= 15' | sort -n | tail -1 | cut -d' ' -f2-)"
  export CORNERMAN_TEACH
fi
[ -n "$CORNERMAN_TEACH" ] && echo "Lessons from: $CORNERMAN_TEACH" || echo "Cornerman Teach was not found (dev15 or later for lessons, dev16 for Decisions, dev18 to let an agent ask them, dev19 to sign out at Cornerman too)."
if [ -z "$CORNERMAN_FONT" ] && command -v fc-list >/dev/null; then
  for f in "Inter" "Noto Sans" "Open Sans" "DejaVu Sans"; do
    if [ -n "$(fc-list "$f" family)" ]; then export CORNERMAN_FONT="$f"; break; fi
  done
fi
exec rexx "$here/app/cornerman.rex" "$@"
