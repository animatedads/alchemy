#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
[ "$#" -eq 4 ] || { echo 'usage: run_follower.sh TOPIC_PACKAGE US_MODEL GB_MODEL PHONOM_DEV4_SRC' >&2; exit 2; }
topic=$1
printf "%s  %s\n" 085cbc05349202835d35711b486c2ead690eaf2aa4fa08f3c86812e913b323a0 "$topic/MANIFEST.sha256" | sha256sum -c --quiet
(cd "$topic" && sha256sum -c --quiet MANIFEST.sha256)
export REXX_PATH="$topic:$4${REXX_PATH:+:$REXX_PATH}"
rexx tests/follower_integration_test.rex "$topic/data" "$2"
rexx tests/follower_integration_test.rex "$topic/data" "$3"
