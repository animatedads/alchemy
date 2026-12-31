#!/bin/sh
# run.sh [name ...] -- see run.py. Architecture: Tom Dyer. Code: Claude (Sonnet 5.6), 2026-12-31.
exec python3 "$(dirname "$0")/run.py" "$@"
