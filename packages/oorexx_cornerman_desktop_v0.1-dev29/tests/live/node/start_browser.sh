#!/bin/sh
# The browser host (oorexx_browser, browser chat) beside a node that start_node.sh started with BROWSERPKG, and its own small test site.
# Only that site opens. Pages and their JavaScript run in the grid emulator's µMI. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026.
# sh start_browser.sh NODEWORK OOREXX_BROWSER_PACKAGE SITEPORT      It ends after four hours, or when NODEWORK/spool/stop is there.
set -eu
W="$1"; B="$2"; PORT="$3"; mkdir -p "$W/spool"; : > "$W/site.log"
( cd "$B" && . ./env.sh; me=$(ls -d "$B"/oorexx_cornerman_browser_v* | sort -V | tail -1); . "$me/tests/umi_env.sh"
  python3 "$(ls -d "$B"/oorexx_web_transport_v* | sort -V | tail -1)/tests/site.py" "$PORT" "$W/site.log" >/dev/null 2>&1 & echo $! > "$W/site.pid"
  printf 'site 127.0.0.1\nprivate 127.0.0.1:%s\n' "$PORT" > "$W/web.rules"
  exec rexx "$me/bin/host.rex" "$W/host/state/plugins_data" "$W/spool" "$W/web.rules" ${SECONDS_UP:-14400} umi > "$W/webhost.out" 2>&1 ) &
echo $! > "$W/webhost.pid"      # lab.sh stops it with the node: two hosts on one spool folder spoil each other's work
sleep 3; cat "$W/webhost.out"
