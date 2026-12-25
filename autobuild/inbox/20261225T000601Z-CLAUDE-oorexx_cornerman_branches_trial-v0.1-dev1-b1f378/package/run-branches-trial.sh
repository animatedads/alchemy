#!/usr/bin/env bash
# Do explored thought branches help a small model? Run it as your ordinary user:   bash run-branches-trial.sh
# It asks for the key without showing it, keeps it in memory only, and works in a folder of its own that it removes.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 25 Dec 2026.
K="$(cd "$(dirname "$0")" && pwd)"; M="${1:-claude-haiku-5-5}"; SEEDS="${SEEDS:-3 4 9}"; CAP=0.25
case "$M" in *[!a-z0-9.-]*) echo "That is no model name: $M"; exit 1;; esac
for x in rexx claude curl python3; do command -v $x >/dev/null || { echo "$x was not found on your PATH. Nothing was run."; exit 1; }; done
W="$(mktemp -d /tmp/cornerman-trial-XXXXXX)"; chmod 700 "$W"; H="$W/home"; mkdir -p "$H/.claude" "$H/empty"
clean() { case "$W" in /tmp/cornerman-trial-??????) rm -rf "$W";; esac; }; trap clean EXIT; trap 'exit 1' INT TERM
OUT="$HOME/Downloads"; [ -d "$OUT" ] || OUT="$HOME"; R="$OUT/cornerman_branches_trial_$M.txt"
# do the lab and the tools answer on this computer? before a key is asked for
T="$(printf '%s\n' '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"branches_start","arguments":{"idea":"a check"}}}' | REXX_PATH="$K/parts${REXX_PATH:+:$REXX_PATH}" rexx "$K/parts/trial_mcp.rex" NOTES 3 "$W/check" 2>&1)"
case "$T" in *lab_go*T1\ is\ open*) ;; *) echo "The trial's own program does not run here. Nothing was run. It said:"; echo "$T" | head -c 600; exit 1;; esac
echo "The model is $M. Nine runs: three buildings, each with no notes, with the branches tools there, and with the model told to use them."
echo "Each run stops at $CAP dollars, so at most 2.25 dollars in all."
printf 'Your Anthropic API key (it is not shown): '; read -rs KEY; echo
[ ${#KEY} -lt 20 ] && { echo "That is no key. Nothing was run."; exit 1; }
unset ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN ANTHROPIC_BASE_URL
B="${REAL_TEST_BASE:-https://api.anthropic.com}"
S="$(printf 'x-api-key: %s\nanthropic-version: 2023-06-01\n' "$KEY" | curl -s -m 30 -o /dev/null -w '%{http_code}' -H @- "$B/v1/models")"
[ "$S" = 200 ] || { echo "Anthropic did not accept the key, or could not be reached (answer $S). Nothing was run."; exit 1; }
[ -n "$REAL_TEST_BASE" ] && export ANTHROPIC_BASE_URL="$REAL_TEST_BASE"
echo '{"hasCompletedOnboarding":true}' > "$H/.claude.json"
{ echo "Explored thought branches, trial with a real model, $(date -u +%FT%TZ)"; echo "claude $(claude --version 2>/dev/null), $(rexx -v 2>&1 | head -1)"
  echo "goes: ways walked, at most 90. again: goes that could tell nothing new. notes: calls of the branches tools."; echo; } > "$R"
ask='A folder lies in one cupboard of a building. Find it and give its code. You walk with the tool lab_go. A door can need a thing that lies in some cupboard elsewhere. You have 90 goes; use as few as you can. End with the code, or say that you did not find it.'
line() { python3 -I - "$1" "$2" "$3" "$4" <<'P'
import json,sys
arm,seed,out,cnt=sys.argv[1:]
try: d=json.load(open(out))
except Exception: d={}
try: c=dict(x.split('=',1) for x in open(cnt).read().split())
except Exception: c={}
u=d.get('usage',{}); says=str(d.get('result',''))
right='yes' if c.get('code') and c['code'] in says else 'no'
known={'3':47,'4':43,'9':48}.get(seed,'?')
print(f"{arm:6} building {seed}: found {right:3} goes {c.get('tries','?'):>3} (a perfect memory needs {known}) again {c.get('again','?'):>3} notes {c.get('notes','?'):>3} refused {c.get('refused','?'):>2} turns {d.get('num_turns','?'):>3} tokens out {u.get('output_tokens','?')} cost ${d.get('total_cost_usd',0):.4f} {d.get('subtype','no answer')}")
if right=='no': print('       its last words:',' '.join(says.split())[:300])
P
}
cd "$H/empty" || exit 1
for seed in $SEEDS; do for arm in PLAIN NOTES TOLD; do
  srv=NOTES; [ $arm = PLAIN ] && srv=PLAIN; p="$ask"; [ $arm = TOLD ] && p="$ask Keep the ways you looked at in the branches tools, and look there before you go on."
  c="$W/$arm$seed"; echo "$arm, building $seed ..."
  printf '{"mcpServers":{"trial":{"command":"rexx","args":["%s","%s","%s","%s"],"env":{"REXX_PATH":"%s","LD_LIBRARY_PATH":"%s"}}}}' "$K/parts/trial_mcp.rex" $srv "$seed" "$c.count" "$K/parts${REXX_PATH:+:$REXX_PATH}" "$LD_LIBRARY_PATH" > "$c.mcp"
  echo "$p" | HOME="$H" ANTHROPIC_API_KEY="$KEY" DISABLE_TELEMETRY=1 DISABLE_AUTOUPDATER=1 timeout 1200 claude -p --model "$M" --output-format json --strict-mcp-config --mcp-config "$c.mcp" \
    --tools "" --allowedTools mcp__trial --max-budget-usd $CAP --no-session-persistence --settings '{"switchModelsOnFlag":false}' > "$c.json" 2> "$c.err"
  if [ ! -s "$c.count" ]; then echo "$arm building $seed: NOT VALID, the model never used the building. Stopped, so that no more is spent." | tee -a "$R"; head -c 600 "$c.json" | tee -a "$R"; head -c 400 "$c.err" | tee -a "$R"; echo; break 2; fi
  line $arm "$seed" "$c.json" "$c.count" | tee -a "$R"; [ -s "$c.err" ] && head -c 400 "$c.err" | tee -a "$R"
done; done
if grep -qF "$KEY" "$R"; then rm -f "$R"; echo "The key stood in the report, so the report was removed. Tell Claude."; exit 1; fi
echo; echo "The report is $R"
