#!/bin/sh
# A program with a page whose script waits for ever must end when it has closed the browser.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 Dec 2026, lane cornerman-browser. sh tests/test_end.sh
cd "$(dirname "$0")"
timeout -k 5 60 "${REXX:-rexx}" end_waiting.rex; rc=$?
[ $rc = 0 ] && { echo "PASS test_end"; exit 0; }
echo "FAIL test_end: exit $rc (124 and 137: it did not end)"; exit 1
