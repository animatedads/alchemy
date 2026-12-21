#!/bin/sh
# run_estate.sh -- v0.4.5's own suite on Foreign Runtime v0.22.6, in a scratch copy.
# Claude (Opus 5.6), 21 Dec 2026. See integration/README.md.
here=$(cd "$(dirname "$0")/.." && pwd)
root=${ALCHEMY_REPO_ROOT:-$(cd "$here/../.." && pwd)}
FR="$root/packages/oorexx_foreign_runtime_v0.22.6"
[ -d "$FR" ] || { echo "FAIL no $FR"; exit 1; }
grep -v ' \(\./\)\{0,1\}vendor/' "$here/SHA256SUMS.txt" > /tmp/sums.$$
(cd "$here" && sha256sum -c --quiet /tmp/sums.$$) || { echo "FAIL a supplied file differs"; rm -f /tmp/sums.$$; exit 1; }
echo "PASS $(wc -l < /tmp/sums.$$ | tr -d ' ') supplied files match SHA256SUMS.txt"; rm -f /tmp/sums.$$
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cp -r "$here/." "$W/"; mkdir -p "$W/vendor"; ln -s "$FR" "$W/vendor/foreign_runtime_v0.17.1"
sed -i 's/FOREIGN_RUNTIME 0\.17\.1/FOREIGN_RUNTIME 0.22.6/; s/foreign=0\.17\.1/foreign=0.22.6/' "$W/tests/run.sh"
# ooRexx's socket.cls looks up even a dotted address, through SockGetHostByName, which crashes when several
# activities call it at once (integration/README.md). The scratch copy shadows it with one changed line.
S=$(dirname "$(command -v rexx)")/socket.cls
[ -f "$S" ] || S=$(find "$(dirname "$(readlink -f "$(command -v rexx)")")/.." -name socket.cls 2>/dev/null | head -1)
sed "s/if address~upper() <> 'INADDR_ANY' then do/if address~upper() <> 'INADDR_ANY' \\& address~verify('0123456789.') <> 0 then do/" "$S" > "$W/rexx/socket.cls"
n=$(diff "$S" "$W/rexx/socket.cls" | grep -c '^>')
[ "$n" = 1 ] || { echo "FAIL socket.cls did not take the one-line change ($n)"; exit 1; }
echo "NOTE socket.cls from $S, one line changed in the scratch copy only"
unset HTTPS_PROXY https_proxy REXX_PATH
NO_PROXY='*' no_proxy='*' bash "$W/tests/run.sh"
