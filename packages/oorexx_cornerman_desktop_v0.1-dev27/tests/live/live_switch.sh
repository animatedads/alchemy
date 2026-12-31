#!/bin/sh
# sh live_switch.sh HOMEDIR CLAUDE-FOLDER     see live_switch.rex. Needs REXX_PATH as in bin/env.sh, and python3. No key of yours is used.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026.
here=$(cd "$(dirname "$0")" && pwd); H="$1"; mkdir -p "$H/.claude"; echo '[]' > "$H/none.json"
echo '{"model":"claude-opus-5-5"}' > "$H/.claude/settings.json"      # the default of this test's HOME; 2.1.358 starts on its own newer Opus all the same
REFUSE='opus-5-[56]' REFUSE_FOR=bio python3 "$here/standin_model.py" 9913 "$H/none.json" "$H/switch.log" & P=$!; sleep 1
kill -0 $P 2>/dev/null || { echo "FAIL port 9913 is in use"; exit 1; }
env -i HOME="$H" LANG=C.UTF-8 PATH="$2:$PATH" REXX_PATH="$REXX_PATH" LD_LIBRARY_PATH="$LD_LIBRARY_PATH" ANTHROPIC_BASE_URL=http://127.0.0.1:9913 ANTHROPIC_API_KEY=stand-in \
  DISABLE_AUTOUPDATER=1 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 rexx "$here/live_switch.rex" "$H/switch.log"; x=$?
kill $P; exit $x
