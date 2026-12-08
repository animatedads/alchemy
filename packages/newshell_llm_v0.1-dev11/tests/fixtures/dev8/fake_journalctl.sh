#!/bin/sh
# fake journalctl for test_dev8: -u rexxos-mi@NAME.service -o cat --no-pager
# dev9: _SYSTEMD_INVOCATION_ID=ID reads inv-ID.log; FAKE_JOURNAL_BIG=1 prints more than the 1 MB output cap
case "$1" in _SYSTEMD_INVOCATION_ID=*) cat "$(dirname "$0")/inv-${1#_SYSTEMD_INVOCATION_ID=}.log"; exit 0;; esac
[ -n "${FAKE_JOURNAL_BIG:-}" ] && { yes "Dec 08 boot line of an older instance" | head -c 1200000; exit 0; }
unit="$2"; name="${unit#rexxos-mi@}"; name="${name%.service}"
f="$(dirname "$0")/mi-$name.log"
[ -f "$f" ] && cat "$f"
exit 0
