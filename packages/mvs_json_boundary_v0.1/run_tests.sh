#!/bin/sh
# Architecture: Tom Dyer. Code: Muse.
set -e
cd "$(dirname "$0")"
rexx tests/run_tests.rex
rexx tests/run_runtime_tests.rex
cat tests/run_guest_tests.rex guest/JSONFLAT.rexx > /tmp/mvs-json-guest-test.rex
rexx /tmp/mvs-json-guest-test.rex
