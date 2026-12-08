#!/bin/sh
# fake dnf for test_dev8: records its arguments, then installs or removes in $FAKE_PKG_STATE
echo "$*" >> "$FAKE_PKG_LOG"
case "$2" in
  install) echo "$3" >> "$FAKE_PKG_STATE" ;;
  remove) grep -vx "$3" "$FAKE_PKG_STATE" > "$FAKE_PKG_STATE.new"; mv "$FAKE_PKG_STATE.new" "$FAKE_PKG_STATE" ;;
  *) exit 2 ;;
esac
exit 0
