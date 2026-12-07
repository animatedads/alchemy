#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
[ "$#" -eq 3 ] || { echo 'usage: run_topic.sh US_MODEL GB_MODEL PHONOM_DEV2_SRC' >&2; exit 2; }
export REXX_PATH="$3${REXX_PATH:+:$REXX_PATH}"
rexx tests/topic_objects_test.rex "$1"
rexx tests/topic_objects_test.rex "$2"
