#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
[ "$#" -eq 4 ] || { echo 'usage: run_follower.sh TOPIC_PACKAGE US_MODEL GB_MODEL PHONOM_DEV3_SRC' >&2; exit 2; }
topic=$1
printf "%s  %s\n" f995cf14eac3cbbe84e608e158fe79a73842a3c6e38e7f63b7516af5aa599d51 "$topic/MANIFEST.sha256" | sha256sum -c --quiet
(cd "$topic" && sha256sum -c --quiet MANIFEST.sha256)
export REXX_PATH="$topic:$4${REXX_PATH:+:$REXX_PATH}"
rexx tests/follower_integration_test.rex "$topic/data" "$2"
rexx tests/follower_integration_test.rex "$topic/data" "$3"
