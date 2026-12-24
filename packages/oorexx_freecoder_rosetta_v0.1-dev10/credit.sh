#!/usr/bin/env bash
# credit.sh -- one command for Tom's API-credit Plan42 runs (dev9, 24 Dec 2026).
#   ./credit.sh           asks for an Anthropic API key, checks the kit, runs 5 tasks on Haiku as a
#                         check, then starts the four capped runs (Haiku, Sonnet x2, Opus)
#   ./credit.sh status    what each run has done and spent (no key needed)
#   ./credit.sh stop      stops the runs this script started (no key needed)
# Options (key=value) after the mode: see bin/fc_credit_run.rex.
#
# Why this part is bash: it reads the key from the terminal with echo off (read -s) and puts it
# only in the environment of the processes it starts.  The key is never written to a file, never
# on a command line and never in a log.  Everything else is ooRexx (FcCreditRun in src/FcRosetta.cls).
# Architecture: Tom Dyer.  Code: Claude (Opus 5.5), free-coder chat, 24 Dec 2026.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
source "$ROOT/bin/estate_env.sh"
if [[ $# -eq 0 || "${1:-}" == *=* ]]; then set -- start "$@"; fi
if [[ "$1" == "start" ]]; then
  KEY=''
  if [[ -t 0 ]]; then
    read -rsp 'Paste the Anthropic API key (not shown, not stored), then Enter: ' KEY
    echo
  else
    IFS= read -r KEY || true
  fi
  KEY="${KEY//[[:space:]]/}"
  if [[ -z "$KEY" ]]; then echo 'credit.sh: no key given' >&2; exit 64; fi
  export ANTHROPIC_API_KEY="$KEY"
  unset KEY
fi
exec "$REXX" "$ROOT/bin/fc_credit_run.rex" "$@"
