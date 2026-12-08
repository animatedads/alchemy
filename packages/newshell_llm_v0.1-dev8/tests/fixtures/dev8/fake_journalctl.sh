#!/bin/sh
# fake journalctl for test_dev8: -u rexxos-mi@NAME.service -o cat --no-pager
unit="$2"; name="${unit#rexxos-mi@}"; name="${name%.service}"
f="$(dirname "$0")/mi-$name.log"
[ -f "$f" ] && cat "$f"
exit 0
