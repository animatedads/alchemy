#!/bin/sh
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 Dec 2026.
set -e
cd "$(dirname "$0")"
rexx tests/check_module_version.rex
rexx tests/check_pitfalls.rex
rexx tests/test_domain.rex
rexx tests/test_network.rex
rexx tests/test_cmdlets.rex
rexx demo_ad.rex > /dev/null
echo "PASS all"
