#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REXX_BIN=${REXX_BIN:-rexx}
command -v "$REXX_BIN" >/dev/null 2>&1 || { echo 'BLOCKED: ooRexx missing' >&2; exit 77; }
REXX_EXE=$(readlink -f "$(command -v "$REXX_BIN")")
OO_REXX_INCLUDE=${OO_REXX_INCLUDE:-$(dirname "$(dirname "$REXX_EXE")")/include}
[ -r "$OO_REXX_INCLUDE/oorexxapi.h" ] || { echo 'BLOCKED: ooRexx headers missing' >&2; exit 77; }
if [ -z "${DBUS_CFLAGS+x}" ] || [ -z "${DBUS_LIBS+x}" ]; then
  command -v pkg-config >/dev/null 2>&1 && pkg-config --exists dbus-1 || { echo 'BLOCKED: dbus-1 development package missing' >&2; exit 77; }
  DBUS_CFLAGS=$(pkg-config --cflags dbus-1)
  DBUS_LIBS=$(pkg-config --libs dbus-1)
fi
cd "$ROOT"
sha256sum -c upstream/SHA256SUMS
mkdir -p .build
# Flags originate from pkg-config, or explicit local qualification overrides.
${CXX:-g++} -fPIC -DUNIX -DDBUSOOREXX_64 -I"$OO_REXX_INCLUDE" $DBUS_CFLAGS \
  -shared upstream/dbusoorexx.cc -o .build/libdbusoorexx.so $DBUS_LIBS -lpthread -lm
echo 'PASS original native dbusoorexx compilation'
