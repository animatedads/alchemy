#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
[ "$#" -eq 4 ] || { echo 'usage: run_follower.sh TOPIC_PACKAGE US_MODEL GB_MODEL PHONOM_DEV4_SRC' >&2; exit 2; }
topic=$1
printf "%s  %s\n" 60a8dc70f078ca858bda8c23d114e209d931da460f3b60a452efebfd31a46b7d "$topic/MANIFEST.sha256" | sha256sum -c --quiet
(cd "$topic" && sha256sum -c --quiet MANIFEST.sha256)
export REXX_PATH="$topic:$4${REXX_PATH:+:$REXX_PATH}"
rexx tests/follower_integration_test.rex "$topic/data" "$2"
rexx tests/follower_integration_test.rex "$topic/data" "$3"
