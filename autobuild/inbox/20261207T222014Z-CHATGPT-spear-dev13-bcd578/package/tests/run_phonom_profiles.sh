#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
[ "$#" -eq 3 ] || { echo 'usage: run_phonom_profiles.sh US_MODEL GB_MODEL PHONOM_DEV2_SRC' >&2; exit 2; }
us=$1
gb=$2
src=$3
export REXX_PATH="$src${REXX_PATH:+:$REXX_PATH}"
mkdir -p work/phonom
rexx tests/phonom_joint_test.rex "$us" "$PWD/work/phonom"
rexx tests/phonom_projection_test.rex "$us" "$PWD/work/phonom"
rexx tests/phonom_api_test.rex "$us"
rexx tests/phonom_gb_test.rex "$gb" "$us"
