#!/bin/sh
# Cornerman Teach preview kit: screenshots of every page and state, from the mock, with headless Chrome.
# Development only. Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 21 Dec 2026.
# Usage: sh tools/preview/shoot.sh OUTDIR [WEB-PATH-UNDER-PACKAGE] [WIDTHxHEIGHT]
set -eu
root=$(cd "$(dirname "$0")/../.." && pwd)
out=$1; web=${2:-/src/main/resources/web}; size=${3:-1440,900}
scheme=${SCHEME:-light}
chrome=${CHROME:-$(command -v google-chrome || command -v chromium || command -v chrome)}
mkdir -p "$out"
port=$(( 20000 + $$ % 20000 ))
jwebserver -b 127.0.0.1 -p $port -d "$root" -o none >/dev/null 2>&1 &
srv=$!
trap 'kill $srv 2>/dev/null' EXIT
sleep 1.5
sed "s#WEBPATH#$web#" "$root/tools/preview/shop.html" > "$root/tools/preview/shop-run.html"
shot() { "$chrome" --headless=new --no-sandbox --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --blink-settings=preferredColorScheme=$([ "$scheme" = dark ] && echo 0 || echo 1) --window-size=$size \
  --virtual-time-budget=2500 --screenshot="$out/$1.png" "$2" >/dev/null 2>&1; echo "$out/$1.png"; }
b="http://127.0.0.1:$port/tools/preview/show.html?web=$web"
for s in term-idle term-teaching term-saved term-drawer term-off; do shot "$s" "$b&page=index.html&s=$s"; done
for s in lib-empty lib-list lib-detail lib-conflict; do shot "$s" "$b&page=library.html&s=$s"; done
shot panel-off "http://127.0.0.1:$port/tools/preview/shop-run.html"
shot panel-on "http://127.0.0.1:$port/tools/preview/shop-run.html#on-heard"
shot panel-edit "http://127.0.0.1:$port/tools/preview/shop-run.html#on-heard-edit"
rm -f "$root/tools/preview/shop-run.html"
