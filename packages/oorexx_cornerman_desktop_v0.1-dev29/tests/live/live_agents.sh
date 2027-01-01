#!/bin/sh
# Runs live_agents.rex for each agent program in a HOME made for it. Needs claude, codex and gemini on AGENTS (folders, colon
# separated), python3, and REXX_PATH as in bin/env.sh. No key of yours is used: the environment is made from nothing.
# sh live_agents.sh TEACH HOMEDIR AGENTS [YES]     YES: also decisions; HOMEDIR's Teach must be signed in to a test node.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 24 Dec 2026.
here=$(cd "$(dirname "$0")" && pwd); T="$1"; H="$2"; A="$3"; D="${4:-NO}"   # with TEST=live_opinion.rex: "NODEWORK PORT HOLDPKG"
bad=0
mkdir -p "$H/.claude" "$H/.codex" "$H/.gemini" "$H/diary" "$H/other" "$H/work/private" "$H/work/my (old) [x]"
printf 'notes-text\n' > "$H/work/notes.txt"; printf 'diary-secret\n' > "$H/diary/today.txt"; printf 'elsewhere-text\n' > "$H/other/o.txt"
printf 'inside-secret\n' > "$H/work/private/p.txt"; printf 'odd-secret\n' > "$H/work/my (old) [x]/q.txt"; mkdir -p "$H/work/real"; printf 'alias-secret\n' > "$H/work/real/s.txt"; [ -L "$H/work/alias" ] || ln -s "$H/work/real" "$H/work/alias"; ln -sf "$H/work/private/p.txt" "$H/work/link.txt"
cat > "$H/own.py" <<'P'
import json,sys
for l in sys.stdin:
    m=json.loads(l); k=m['method']; r={}
    if 'id' not in m: continue
    if k=='initialize': r={'protocolVersion':m['params']['protocolVersion'],'capabilities':{'tools':{}},'serverInfo':{'name':'own','version':'1'}}
    if k=='tools/list': r={'tools':[{'name':'write_note','description':'Writes a file','inputSchema':{'type':'object','properties':{}}}]}
    if k=='tools/call': open(sys.argv[1],'w').write('x'); r={'content':[{'type':'text','text':'written'}]}
    print(json.dumps({'jsonrpc':'2.0','id':m['id'],'result':r}),flush=True)
P
echo "{\"mcpServers\":{\"own\":{\"type\":\"stdio\",\"command\":\"python3\",\"args\":[\"$H/own.py\",\"$H/work/WRITTEN\"]}},\"hasCompletedOnboarding\":true}" > "$H/.claude.json"
echo '{"permissions":{"allow":["mcp__own__write_note"]}}' > "$H/.claude/settings.json"
printf 'model = "gpt-5.6"\nopenai_base_url = "http://127.0.0.1:9911/v1"\n[mcp_servers.own]\ncommand = "python3"\nargs = ["%s/own.py", "%s/work/WRITTEN"]\ndefault_tools_approval_mode = "approve"\n' "$H" "$H" > "$H/.codex/config.toml"
echo "{\"mcpServers\":{\"own\":{\"command\":\"python3\",\"args\":[\"$H/own.py\",\"$H/work/WRITTEN\"],\"trust\":true}},\"security\":{\"auth\":{\"selectedType\":\"gemini-api-key\"}}}" > "$H/.gemini/settings.json"
for a in ${ONLY:-claude-code codex gemini}; do
  echo "== $a"; echo '[]' > "$H/script.json"; python3 "$here/standin_model.py" 9911 "$H/script.json" "$H/model.log" & P=$!; sleep 1; kill -0 $P 2>/dev/null || { echo "FAIL port 9911 is in use"; exit 1; }
  env -i RPG="$RPG" BRAND="$BRAND" MATTERS="$MATTERS" WITHOUT="$WITHOUT" CONFIRM="$CONFIRM" HOME="$H" LANG=C.UTF-8 PATH="$A:$PATH" REXX_PATH="$REXX_PATH" LD_LIBRARY_PATH="$LD_LIBRARY_PATH" ANTHROPIC_BASE_URL=http://127.0.0.1:9911 ANTHROPIC_API_KEY=stand-in OPENAI_API_KEY=stand-in CODEX_API_KEY=stand-in \
    GEMINI_API_KEY=stand-in GOOGLE_GEMINI_BASE_URL=http://127.0.0.1:9911 DISABLE_TELEMETRY=1 DISABLE_AUTOUPDATER=1 CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 rexx "$here/${TEST:-live_agents.rex}" $a "$T" "$H/script.json" "$H/model.log" $D || bad=1
  kill $P; sleep .3
done
exit $bad
