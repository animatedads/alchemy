#!/bin/sh
# run_page.sh [PORT] [FOLDER] - Brand in your browser, on your own computer.  Architecture: Tom Dyer.  Claude (Fable 5.2)
# Needs ooRexx and ALCHEMY_REPO_ROOT, the clone of the estate.  Open the address that it prints.  Ctrl-C ends it.
BRAND_HOME=$(cd "$(dirname "$0")" && pwd); export BRAND_HOME; . "$BRAND_HOME/bin/env.sh" || exit 2
exec rexx "$BRAND_HOME/tools/brand_page.rex" "${1:-7491}" "${2:-$HOME/.cornerman-brand}"
