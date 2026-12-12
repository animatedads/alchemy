#!/bin/sh
# fake rpm for test_dev8: rpm -q --qf FMT NAME; installed names are listed in $FAKE_PKG_STATE
name="$4"
if grep -qx "$name" "$FAKE_PKG_STATE" 2>/dev/null; then printf '1.0-1.el10\n'; exit 0; fi
echo "package $name is not installed"; exit 1
