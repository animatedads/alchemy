#!/bin/sh
# place.sh FILE -- puts the one key line of FILE into this node's /etc/xtpd/service.keys, and removes FILE.  Started by keys.sh, for Tom.
# A node that has keys keeps them: the line is added.  A name that is there already with the same key is left alone; with another key: STOP.
# No key is printed.  xtpd is not started again: the install order does that.
# Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 28 Dec 2026.
set -eu; umask 077; F=${1:?}; D=${KEYS_ROOT:-}/etc/xtpd; K=$D/service.keys
end() { rm -f -- "$F" "$K.new"; echo "KEY RESULT $(hostname) $*"; case "$1" in PASS) exit 0 ;; *) exit 1 ;; esac; }
[ "$(id -u)" = 0 ] || end STOP "not root; nothing was changed"
[ "$(wc -l < "$F")" = 1 ] && grep -qE '^umi\.run\.[a-z0-9]+	[0-9a-f]{16}	encrypt	chacha20poly1305	[0-9a-f]{64}$' "$F" || end STOP "the file does not hold one umi.run key; nothing was changed"
N=$(cut -f1 "$F"); [ -d "$D" ] || mkdir -m 700 "$D"
if [ -f "$K" ] && awk -v n="$N" '$1 == n {f=1} END {exit !f}' "$K"; then
  awk -v n="$N" '$1 == n' "$K" | cmp -s - "$F" && end PASS "$N was there already, the same key; nothing was changed"
  end STOP "$N is there already with another key; nothing was changed"
fi
if [ -f "$K" ]; then cp -p -- "$K" "$K.new"; [ -z "$(tail -c 1 "$K.new")" ] || echo >> "$K.new"; h="added to the keys of this node"; else : > "$K.new"; h="the first key of this node"; fi
cat "$F" >> "$K.new"; chmod 600 "$K.new"; mv -f -- "$K.new" "$K"
command -v restorecon > /dev/null 2>&1 && restorecon "$K" || true
end PASS "$N, $h"
