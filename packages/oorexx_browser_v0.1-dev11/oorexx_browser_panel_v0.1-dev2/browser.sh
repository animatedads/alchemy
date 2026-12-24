#!/bin/sh
# browser.sh ADDRESS [--width N] [--plain] - one page as text.
set -eu
here=$(cd "$(dirname "$0")" && pwd); WEB_HOME=$(dirname "$here"); export WEB_HOME; . "$WEB_HOME/env.sh"
exec "${REXX:-rexx}" "$here/browser.rex" "$@"
