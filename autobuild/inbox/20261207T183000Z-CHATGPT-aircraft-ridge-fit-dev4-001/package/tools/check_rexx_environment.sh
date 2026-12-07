#!/bin/sh
# Read-only capability probe. Never modifies the host interpreter or global PATH.
set -eu
command -v rexx >/dev/null 2>&1 || { echo 'BLOCKED: ooRexx executable rexx absent'; exit 2; }
command -v sh >/dev/null 2>&1 || { echo 'BLOCKED: POSIX sh absent'; exit 2; }
cd "$(dirname "$0")/.."
# Exercise actual interpreter and native stream / arrays / decimal arithmetic.
rexx tests/environment_test.rex
