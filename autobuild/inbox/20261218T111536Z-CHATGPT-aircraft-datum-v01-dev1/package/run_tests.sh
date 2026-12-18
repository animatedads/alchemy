#!/bin/sh
set -eu
cd "$(dirname "$0")"
export REXX_PATH="$(pwd)/src:$(pwd)/examples"
sh tests/run_admission.sh
sh tests/interop.sh
rexx tests/dynamic_package.rex
