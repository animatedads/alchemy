#!/bin/sh
# run_tests.sh -- oorexx_signing_desk v0.1-dev1.  Needs rexx, git, ssh-keygen; REPO_ROOT, a clone of the estate, for the logging and the real plugins.
H=$(cd "$(dirname "$0")" && pwd); cd "$H" || exit 2
SIGNING_DESK_LOGGING=${SIGNING_DESK_LOGGING:-${REPO_ROOT:?}/packages/oorexx_logging_v0.7/src}; export SIGNING_DESK_LOGGING
REXX_PATH="$H/src:$SIGNING_DESK_LOGGING:$(dirname "$(readlink -f "$(command -v rexx)")")${REXX_PATH:+:$REXX_PATH}"; export REXX_PATH
W=$(mktemp -d "${TMPDIR:-/tmp}/desk.XXXXXX"); trap 'rm -rf -- "${W:?}"' EXIT
rexx tests/test_desk.rex "$W"
