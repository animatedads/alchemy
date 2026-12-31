#!/bin/sh
cd "$(dirname "$0")"; P=$(cd "${ALCHEMY_REPO_ROOT:-../..}/packages" && pwd); B=$P/oorexx_slam_bostoncrab_v0.87; F=$(ls aos.rex src/*.cls overlays/*/*.cls tests/*.rex 2>/dev/null)
REXX_PATH=$B/tests:$B/src rexx $B/tests/rexx_pitfalls.rex $F && rexx "${AOS_EMULATOR:-$P/ibm_4361_oorexx_v0.4-dev19}/tests/check_plus_zero.rex" $F
