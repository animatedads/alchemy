#!/bin/bash
# lab.sh -- one command for everything that is tested live: a Cornerman of your own on this machine, the desktop's live tests, its window.
# bash tests/live/lab.sh              prints what it can do
# It takes the newest version of each package on main by itself. It writes only under $LAB and in the test user's home.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026.
here=$(cd "$(dirname "$0")" && pwd); DESK=$(cd "$here/../.." && pwd); export DESK
[ -f "${LABENV:=/home/claude/work/lab.env}" ] && . "$LABENV"      # the places of this machine
: "${LAB:=/home/claude/work/lab}" "${ALCHEMY_REPO_ROOT:=/home/claude/alchemy}" "${PORT:=18443}" "${WHO:=cmtest}"
export ALCHEMY_REPO_ROOT; P="$ALCHEMY_REPO_ROOT/packages"; N="$LAB/node"; H="$LAB/person"; mkdir -p "$LAB"; chmod a+rx "$LAB"
export CORNERMAN_TEACH CORNERMAN_URL="https://localhost:$PORT" CORNERMAN_CA="$LAB/ca.crt" DISPLAY=:7
for v in JAVA_TOOL_OPTIONS _JAVA_OPTIONS $(env | sed -n 's/^\(CLAUDE[A-Z_]*\)=.*/\1/p'); do unset "$v"; done
HELLO='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"lab","version":"1"}}}
{"jsonrpc":"2.0","method":"notifications/initialized"}'

say() { echo "lab: $*"; }
die() { echo "lab: FAIL $*"; exit 1; }
newest() { if [ -f "$LAB/pinned" ]; then k=$(grep -E "^$1_v[0-9]" "$LAB/pinned"); [ -n "$k" ] && { echo "$P/$k"; return; }; fi; ls -d "$P/$1"_v[0-9]* 2>/dev/null | sort -V | tail -1; }                    # newest oorexx_cornerman_cases -> its folder
manifest() { for f in "$1/cornerman.plugin.json" "$1"/plugin/*/cornerman.plugin.json; do [ -f "$f" ] && { echo "$f"; return; }; done; }
as() { su "$WHO" -s /bin/bash -c "unset JAVA_TOOL_OPTIONS _JAVA_OPTIONS; $1"; }
inenv() { cat <<X
export PATH="$PATH" LD_LIBRARY_PATH="$LD_LIBRARY_PATH" REXXSQL_LIB="$REXXSQL_LIB" ALCHEMY_REPO_ROOT="$ALCHEMY_REPO_ROOT" DESK="$DESK" NODE="$N" CORNERMAN_TEACH="$CORNERMAN_TEACH" CORNERMAN_URL="$CORNERMAN_URL" CORNERMAN_CA="$CORNERMAN_CA"; cd "$DESK"; . bin/env.sh
X
}

paths() {      # the folders that a plugin's integration.json names, without what the node brings itself
python3 -I - "$P" "$@" <<'PY'
import json,sys,re,os
P=sys.argv[1]; out=[]
own=re.compile(r'/oorexx_cornerman_[a-z]+_v|/oorexx_(crypto|logging|foreign_runtime|business_rules)_v|/wire_ui_server|/runtime_reference|/tests$')
def walk(x,pkg):
    if isinstance(x,dict):
        for k,v in x.items():
            if k=='rexx_path' and isinstance(v,dict):
                for e in v.get('entries',[]):
                    e=e.replace('${PACKAGE_ROOT}',pkg).replace('${REPO_ROOT}',os.path.dirname(P))
                    if e==pkg or not own.search(e):
                        if e not in out: out.append(e)
            else: walk(v,pkg)
    elif isinstance(x,list):
        for y in x: walk(y,pkg)
for p in sys.argv[2:]:
    walk(json.load(open(p+'/integration.json')),p)
    if os.path.isdir(p+'/src') and p+'/src' not in out: out.append(p+'/src')
print(':'.join(out))
PY
}

stop_node() {
  touch "$N/stop" "$N/spool/stop" "$LAB/cagerun/keeper.stop" 2>/dev/null; sleep 2
  for f in "$N"/*.pid "$N/pid"; do [ -s "$f" ] && kill "$(cat "$f")" 2>/dev/null; done; sleep 1
  left=$(pgrep -f -- "$N/" | wc -l); [ "$left" = 0 ] || say "WARNING: $left programs of the old node still run: pgrep -af $N/"; return 0
}

signin() {     # the test user's Teach signs in; the test person says Allow at Cornerman's page
  rm -f "$LAB/signin.out"; (as "'$CORNERMAN_TEACH' signin $CORNERMAN_URL --ca $CORNERMAN_CA --no-browser" > "$LAB/signin.out" 2>/dev/null &)
  for i in $(seq 80); do grep -q OPEN "$LAB/signin.out" && break; sleep .25; done
  A=$(python3 -I -c "import json,sys;print(json.loads(open(sys.argv[1]).readline())['address'])" "$LAB/signin.out") || die "sign-in: no address, see $LAB/signin.out"
  sh "$here/person.sh" "$A" "$N" allow > /dev/null 2>&1; for i in $(seq 40); do grep -q since "$LAB/signin.out" && return 0; sleep .25; done; die "sign-in, see $LAB/signin.out"
}

bridge() { chmod a+r "$1"; as "'$CORNERMAN_TEACH' bridge < '$1' 2>/dev/null"; }       # a file of MCP lines -> the answers
call() {       # call TOOL JSON
  args=${2:-}; [ -n "$args" ] || args='{}'
  printf '%s\n' "$HELLO" "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"tools/call\",\"params\":{\"name\":\"$1\",\"arguments\":$args}}" > "$LAB/ask.in"
  bridge "$LAB/ask.in" | tail -1 | python3 -I -c "import json,sys; r=json.loads(sys.stdin.read()); print(json.dumps(r.get('result',{}).get('structuredContent') or r, indent=1, ensure_ascii=False))"
}
tools() {
  printf '%s\n' "$HELLO" '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' > "$LAB/ask.in"
  bridge "$LAB/ask.in" | tail -1 | python3 -I -c "
import json,sys
for t in json.loads(sys.stdin.read())['result']['tools']:
    if t['name'].startswith(sys.argv[1]): print(t['name'],'|',t['description'][:200],'|',json.dumps(t['inputSchema'].get('properties',{}))[:600])" "$1"
}

seed() {       # two decisions, mayRefund and SourceControlLocation: the tests of the agents ask them
  python3 -I - "$LAB/seed.txt" "$HELLO" <<'PY'
import json,sys
J=json.dumps; r=lambda g,**k:("rules.rule_put",{"group":g,"rule":J(k)}); e=lambda **k:("rules.endpoint_put",{"definition":J(k)})
c=[r("refunds",id="small",title="Small refunds need nobody",source="Refund policy, part 2",rule="if amount <= 50 then permitted -> yes"),
r("refunds",id="large",title="Large refunds are not for the desk",source="Refund policy, part 3",rule="if amount > 500 then permitted -> no"),
e(endpoint="mayRefund",title="May the desk pay this refund?",parameters=[{"name":"amount","title":"Amount in pounds","type":"NUMBER","min":0,"max":5000,"required":True},{"name":"receipt","title":"Is there a receipt?","type":"BOOLEAN"}],groups=["refunds"],returns=[{"name":"permitted","type":"STRING","values":["yes","no","ask a manager"]}]),
("rules.release",{"endpoint":"mayRefund"}),r("source",id="git",title="New work goes to Git",rule='location -> "git.example.org"'),
e(endpoint="SourceControlLocation",title="Where does the source go?",parameters=[],groups=["source"],returns=[{"name":"location","type":"STRING"}]),
("rules.release",{"endpoint":"SourceControlLocation"}),("rules.promote",{"endpoint":"SourceControlLocation","to":"live"}),("rules.promote",{"endpoint":"SourceControlLocation","to":"prod"})]
l=[sys.argv[2]]+[J({"jsonrpc":"2.0","id":i+2,"method":"tools/call","params":{"name":t,"arguments":a}}) for i,(t,a) in enumerate(c)]
open(sys.argv[1],'w').write('\n'.join(l)+'\n')
PY
  bad=$(bridge "$LAB/seed.txt" | grep -c '"isError":true'); [ "$bad" = 0 ] || say "WARNING: $bad seed calls were refused"
}

node() {       # node [PLUGIN...]
  [ $# -gt 0 ] || set -- rules effects vat cases
  rules=$(newest oorexx_cornerman_rules); more=; hosted=; hp=; what=rules
  export CORE=$(basename "$(newest oorexx_cornerman)") CAGERUN="$LAB/cagerun"; unset BRANCHESPKG TASKPKG BENCHPKG BROWSERPKG
  for x in "$@"; do case $x in
    rules) continue;; none) rules=;;
    branches) export BRANCHESPKG=$(newest oorexx_cornerman_branches);;
    task) export TASKPKG=$(newest oorexx_cornerman_task) BENCHPKG=$(newest oorexx_cornerman_bench);;
    browser) WEB=$(newest oorexx_browser); export BROWSERPKG=$(ls -d "$WEB"/oorexx_cornerman_browser_v*/plugin_own_mi 2>/dev/null | sort -V | tail -1); [ -n "$BROWSERPKG" ] || die "no plugin_own_mi in $WEB";;
    *) p=$(newest "oorexx_cornerman_$x"); [ -n "$p" ] || die "there is no package oorexx_cornerman_$x"; m=$(manifest "$p"); [ -n "$m" ] || die "$p has no cornerman.plugin.json"
       if grep -q '"placement": *"OWN_MI"' "$m"; then hosted="$hosted $(dirname "$m")"; hp="$hp $p"; else more="$more $p"; fi;; esac; what="$what $x"; done
  export MOREPKG="${more# }" HOSTPLUGINS="${hosted# }"; export PLUGINPATH=$(paths $more $hp)
  case " $* " in *" brand "*) PLUGINPATH="$PLUGINPATH:$P/brand_interaction_effect_v0.6/src";; esac
  say "core $CORE"; for p in $rules $more $hp $BRANCHESPKG $TASKPKG $BENCHPKG $BROWSERPKG; do say "  ${p#$P/}"; done
  stop_node; rm -rf "$N"      # only now: a wrong name leaves the running node alone
  case " $* " in *" cage "*) rm -rf "$CAGERUN"; mkdir -p "$CAGERUN"; (setsid sh "$here/node/start_cage.sh" "$(newest oorexx_cornerman_cage)" "$CAGERUN" > "$LAB/keeper.log" 2>&1 &);; esac
  sh "$here/node/start_node.sh" "$N" "$rules" "$PORT" "$([ -n "$rules" ] && echo RULES || echo NORULES)" 2000 || die "the node did not start; read $N/node.out"
  cp "$N/tls.crt" "$LAB/ca.crt"; chmod a+r "$LAB/ca.crt" "$N/session" "$N/tls.crt"; chmod a+rx "$N"; chmod -R a+rwX "$N/live" 2>/dev/null
  case " $* " in *" browser "*) (setsid sh "$here/node/start_browser.sh" "$N" "$WEB" 18811 > "$LAB/browser.log" 2>&1 &); sleep 4; chmod a+r "$N/site.log" 2>/dev/null;; esac
  for f in $HOSTPLUGINS; do i=$(basename "$f"); grep -q "host R" "$N/${i}host.out" || say "WARNING: the host of $i did not start; read $N/${i}host.out"; done
  signin; [ -z "$rules" ] || seed; echo "$what" > "$LAB/plugins"; say "NODE READY with: $what"
}

has() { for x in "$@"; do grep -qw "$x" "$LAB/plugins" 2>/dev/null || die "this test needs a node with: $*    first run: bash tests/live/lab.sh node $*"; done; }
summary() {    # keeps the whole output, shows what counts
  tee "$LAB/$1.log" | grep -E "^FAIL|checks,|^== |Error [0-9]+|\*-\*|port 9911"; f=$(grep -c "^FAIL" "$LAB/$1.log"); c=$(grep -c "^PASS\|^ok " "$LAB/$1.log")
  [ "$c" = 0 ] && c=$(sed -n 's/^\([0-9]*\) checks, 0 failed.*/\1/p' "$LAB/$1.log" | tail -1); c=${c:-0}
  want=$(grep -c "^== " "$LAB/$1.log"); [ "$want" = 0 ] && want=1      # each program that was started has to come to its last line
  if [ "$(grep -cE "^[0-9]+ checks, [0-9]+ failed" "$LAB/$1.log")" -lt "$want" ] || grep -qE "^Error [0-9]+ running" "$LAB/$1.log"; then f=$((f + 1)); echo "FAIL $1 stopped before its end, or an error was written"; fi
  say "$1: $c PASS, $f FAIL. All of it: $LAB/$1.log"; [ "$f" = 0 ] && [ "$c" -gt 0 ]
}
person() { chmod -R a+rX "$DESK"; as "$(inenv); timeout 560 rexx tests/live/$1.rex '$CORNERMAN_TEACH' $PORT $2" 2>&1 | summary "$1"; }
model_off() { [ -s "$LAB/model.pid" ] && kill "$(cat "$LAB/model.pid")" 2>/dev/null; rm -f "$LAB/model.pid"; sleep .3; }      # the window's stand-in model; the agent tests start their own on the same port
agents() {     # agents TEST.rex "PROGRAMS": the real programs Claude Code, Codex and Gemini CLI; the model behind them is a stand-in
  model_off; chmod -R a+rX "$DESK"; mkdir -p "$H"; chown "$WHO" "$H"; D="$N $PORT $P/oorexx_slam_sleeperhold_v0.3"; [ "$1" = live_agents.rex ] && D=YES
  as "$(inenv); export RPG=1 MATTERS='$(grep -qw sheet "$LAB/plugins" && grep -qw grounds "$LAB/plugins" && echo YES)' BRAND='$(grep -qw brand "$LAB/plugins" && echo YES)' WITHOUT='$WITHOUT' CONFIRM='$CONFIRM' TEST=$1 ONLY='${ONLY:-$2}'; timeout 560 sh tests/live/live_agents.sh '$CORNERMAN_TEACH' '$H' '$AGENTS' '$D'" 2>&1 | summary "${1%.rex}"
}
run_test() { case $1 in
  rules) has rules effects vat; person live_rules;;            cases) has cases; person live_cases;;           cages) has cage; person live_cages;;
  without) [ "$(cat "$LAB/plugins")" = rules ] || die "this test needs a node with the rules plugin alone    first run: bash tests/live/lab.sh node rules"
     person "live_rules" WITHOUT; r1=$?; person live_cages WITHOUT && [ $r1 = 0 ];;
                         suggest) has rules effects vat cases; agents live_suggest.rex "claude-code codex";;
  cageagent) has cage; agents live_cageagent.rex "claude-code codex";;  agents) has rules; agents live_agents.rex "claude-code codex gemini";;
  brand) has brand; person live_brand;;
  matters) has sheet grounds; person live_matters;;
  opinion) agents live_opinion.rex "claude-code codex";;       branches) has branches; agents live_branches.rex "claude-code codex";;
  tasks) has task branches; agents live_tasks.rex "claude-code codex";; browser) has browser; agents live_browser.rex "claude-code codex";;
  searches) has browser; agents live_searches.rex "claude-code codex";;
  *) [ -f "$here/live_$1.rex" ] || die "there is no tests/live/live_$1.rex"; person "live_$1";; esac; }

window() {     # window [NAME]: the app in a window on display :7, with a home of its own
  pkill -9 -f 'cornerman[.]rex'; pgrep -f 'Xvfb :7' > /dev/null || { rm -f /tmp/.X7-lock; (setsid Xvfb :7 -screen 0 1440x960x24 -ac > /dev/null 2>&1 &); sleep 1; }
  W="$LAB/home-${1:-one}"; [ -d "$W" ] || { [ -d "$LAB/deskhome" ] && cp -r "$LAB/deskhome" "$W" || mkdir -p "$W"; }; mkdir -p "$H/work"; chown -R "$WHO" "$W" "$H"; chmod -R a+rX "$DESK"
  model_off; echo '[]' > "$LAB/script.json"; setsid python3 "$here/standin_model.py" 9911 "$LAB/script.json" "$LAB/model.log" > /dev/null 2>&1 & echo $! > "$LAB/model.pid"
  (as "$(inenv); export REXX_PATH=\$REXX_PATH:$OODIALOG_QT6/src:$OODIALOG_WASM/dist LD_LIBRARY_PATH=\$LD_LIBRARY_PATH:$OODQT DISPLAY=:7 QT_QPA_PLATFORM=xcb CORNERMAN_HOME='$W' ANTHROPIC_BASE_URL=http://127.0.0.1:9911 ANTHROPIC_API_KEY=stand-in; PATH=$DESK/tests/standin:\$PATH; exec rexx cornerman.rex '$H/work'" > "$LAB/window.log" 2>&1 &)
  sleep 7; grep -v XDG "$LAB/window.log" | head -20; say "open. Now: look NAME, click X Y, type TEXT, key KEY, wheel N"
}

case "$1" in
  check) bad=0; for v in CORNERMAN_TEACH OODIALOG_QT6 OODIALOG_WASM OODQT REXXSQL_LIB; do [ -e "${!v}" ] || { echo "missing $v=${!v}"; bad=1; }; done; id "$WHO" > /dev/null || bad=1
     for c in rexx java python3 curl openssl xdotool import convert Xvfb zip; do command -v $c > /dev/null || { echo "missing program $c"; bad=1; }; done
     for a in claude codex gemini; do PATH="$AGENTS:$PATH" command -v $a > /dev/null || { echo "missing agent program $a"; bad=1; }; done; df -h "$LAB" | tail -1; [ $bad = 0 ] && say "everything is here"; exit $bad;;
  update) cd "$ALCHEMY_REPO_ROOT" && git fetch -q origin main && git checkout -q --detach origin/main && git log -1 --format='%h %ci'
     for x in "" _rules _effects _vat _cases _cage _brand _grounds _sheet _ringside _branches _task _bench _desktop; do n=$(newest "oorexx_cornerman$x"); echo "  ${n#$P/}"; done; echo "  $(basename "$(newest oorexx_browser)")";;
  pin) cp "$here/known_good.txt" "$LAB/pinned"; say "from now on the versions that passed on 31 December 2026 are used:"; cat "$LAB/pinned";;
  unpin) rm -f "$LAB/pinned"; say "from now on the newest versions are used";;
  approve) sh "$here/approve.sh" "$N" "$PORT" "$2" "$3" "${4:-yes}";;
  next) old=$(python3 -I -c "import json,sys;print(json.load(open(sys.argv[1]))['package']['version'])" "$DESK/integration.json"); n=$((${old##*dev} + 1)); to="$(dirname "$DESK")/desk$n"; [ -e "$to" ] && die "$to is there already"
     cp -r "$DESK" "$to"; rm -rf "$to/args.txt" "$to/stdin.txt" "$to/build"; cd "$to" && sed -i "s/0\.1-dev${old##*dev}/0.1-dev$n/g" src/*.cls integration.json README.md TEST-ME.txt; say "$to is version 0.1-dev$n. Now: cd $to    and add a part for it to CHANGELOG.md and QUALIFICATION.md";;
  node) shift; node "$@";;
  stop) stop_node; pkill -9 -f 'cornerman[.]rex'; model_off; say stopped;;
  call) call "$2" "$3";;
  tools) tools "$2";;
  test) shift; r=0; for t in "$@"; do run_test "$t" || r=1; done; exit $r;;
  all) bad=0; : > "$LAB/all.log"      # each test with the plugins that it needs
     step() { bash "$here/lab.sh" "$@" 2>&1 | grep -E "^lab:.*(PASS|FAIL|READY|WARNING)|^FAIL" | cut -c1-300 | tee -a "$LAB/all.log"; }
     step node rules effects vat cases; step test rules cases suggest agents; step node rules effects vat cases brand sheet grounds; step test brand matters suggest; step node rules cage; step test cages cageagent
     step node rules branches task; step test branches tasks opinion; step node rules browser; step test browser searches; step node rules; step test without; step unit; step stop
     if grep -q "FAIL" <(grep -v ", 0 FAIL" "$LAB/all.log"); then say "ALL: FAIL ($LAB/all.log)"; exit 1; fi; say "ALL: PASS, $(grep -c ' PASS, 0 FAIL' "$LAB/all.log") live runs ($LAB/all.log)";;
  unit) cd "$DESK"; . bin/env.sh
     if [ -n "$2" ]; then rexx "tests/unit_$2.rex" 2>&1 | grep -v "handled in" | summary "unit_$2"
     else bash tests/run_tests.sh > "$LAB/unit.log" 2>&1; r=$?; grep -E "^FAIL|checks,|Error [0-9]+" "$LAB/unit.log"; say "all unit tests: $([ $r = 0 ] && echo PASS || echo FAIL)  ($LAB/unit.log)"; exit $r; fi;;
  window) window "$2";;
  look) import -window root "$LAB/$2.png"; convert "$LAB/$2.png" -crop 1246x756+96+112 +repage "$LAB/$2.png"; say "$LAB/$2.png   (a point X Y of it: click X+96 Y+112)";;
  click) xdotool mousemove "$2" "$3" sleep .15 click 1; sleep 1;;
  type) xdotool type --delay 8 "$2";;
  key) xdotool key "$2"; sleep .3;;
  wheel) xdotool mousemove 700 500; for i in $(seq "${2:-10}"); do xdotool click 5; done;;
  submit) dir=${2:-$DESK}; [ -f "$dir/integration.json" ] || die "$dir is no package folder"; dir=$(cd "$dir" && pwd)
     if [ "$dir" = "$DESK" ]; then rm -rf "$DESK/args.txt" "$DESK/stdin.txt" "$DESK/build"; bash "$here/lab.sh" unit || die "not submitted: a unit test fails"; rm -rf "$DESK/args.txt" "$DESK/stdin.txt" "$DESK/build"; fi
     free=$(df -Pk /tmp | awk 'NR==2 {print int($4 / 1048576)}'); [ "$free" -ge 20 ] || die "only $free GB are free in /tmp, and a submission checks the whole estate out: 20 are needed. Look for your own old /tmp/alchemy-submit-* folders and /tmp/kt*"
     cd "$ALCHEMY_REPO_ROOT" && git fetch -q origin main && git checkout -q --detach origin/main && python3 tools/alchemy_submit.py --repo . --package "$dir" --submitted-by CLAUDE --json | tee "$LAB/submit.log" | grep -o '"submission_id[^,]*' || die "the submission tool gave no id: $LAB/submit.log";;
  receipt) cd "$ALCHEMY_REPO_ROOT" && git fetch -q origin main; f=$(git ls-tree -r --name-only origin/main autobuild/receipts | grep -- "${2:?an id is needed}"); [ -n "$f" ] && git show "origin/main:$f" | grep -E '"(status|run_id)"' || say "no receipt yet for $2";;
  kit) v=$(python3 -I -c "import json,sys;print(json.load(open(sys.argv[1]))['package']['version'])" "$DESK/integration.json"); n=cornerman_desktop_v$v; K="$LAB/kit"; rm -rf "$K"; mkdir -p "$K"; bash "$DESK/bin/mkkit.sh" "$K/$n" "$OODIALOG_WASM" "$OODIALOG_QT6" "$OODQT/liboodqt.so" | tail -2
     (cd "$K" && rm -f "$LAB/$n.zip" && zip -qr "$LAB/$n.zip" "$n"); ls -la "$LAB/$n.zip";;
  *) cat <<'X'
check                 is everything here that the tests need?
update                take the newest packages from main, and say which they are
node [PLUGINS]        start a new Cornerman with the newest plugins (default: rules effects vat cases). Others: cage brand grounds sheet branches task browser
tools PREFIX          the tools of the node, such as: tools cases.
call TOOL 'JSON'      one call and its answer
test NAMES            rules cases cages without suggest cageagent agents opinion branches tasks browser searches, or NAME for your own tests/live/live_NAME.rex
all                   every test there is, each with the node that it needs; about 12 minutes, so run it in the background
unit [NAME]           all unit tests, or one
window [NAME]         the app itself; then: look NAME, click X Y, type TEXT, key KEY, wheel N
next                  copy this folder to the next version, with the version changed everywhere
approve PLUGIN ID [no] the test person says yes (or no) at /approvals, such as: approve brand b1-c1
pin, unpin            use the versions that are known to pass; use the newest again
submit [FOLDER]       to Autobuild; the desktop only when its unit tests pass
receipt ID            the last part of a submission id is enough
kit                   the zip that Tom can start
stop                  stop everything
X
esac
