#!/usr/bin/env bash
# The first testable job with a real LLM. Run it as your ordinary user:   bash run-task-trial.sh
# It starts a Cornerman that only this computer can reach, in a folder of its own, and removes it at the end.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6), 26 and 27 Dec 2026. The way of the script follows the Teach chat's run-branches-trial.sh.
K="$(cd "$(dirname "$0")" && pwd)"; M="${1:-claude-haiku-5-5}"; CAP=0.50; STOPAT=1.50; MOST=8
case "$M" in *[!a-z0-9.-]*) echo "That is no model name: $M"; exit 1;; esac
no() { echo "$1"; echo "Nothing was started."; exit 1; }
# ---- the kit ----
[ -d /opt/oorexx-5.3.0-beta-17d0d8c/bin ] && export PATH="/opt/oorexx-5.3.0-beta-17d0d8c/bin:$PATH"
for x in rexx claude curl openssl setsid timeout; do command -v $x >/dev/null || no "$x was not found on your PATH."; done
O="$(dirname "$(dirname "$(readlink -f "$(command -v rexx)")")")"     # the headers and libraries of the rexx that runs
if [ -z "$REXX_INCDIR" ] && [ -f "$O/include/rexx.h" ]; then export REXX_INCDIR="$O/include"; for d in "$O/lib64" "$O/lib"; do ls "$d"/librexx.so* >/dev/null 2>&1 && export REXX_LIBDIR="$d" LD_LIBRARY_PATH="$d${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"; done; fi
P=""; for r in "$ALCHEMY_REPO_ROOT" "$K/../.." "$HOME/alchemy-autobuild/repo" "$HOME/alchemy-autobuild/alchemytest-repo"; do [ -n "$r" ] && [ -d "$r/packages/oorexx_cornerman_task_v0.1-dev2" ] && { P="$(cd "$r/packages" && pwd)"; break; }; done
[ -n "$P" ] || no "The packages were not found. I looked in ~/alchemy-autobuild/repo. If they are elsewhere, put ALCHEMY_REPO_ROOT=FOLDER before the command."
CM="$P/oorexx_cornerman_v0.1-dev43"; TASK="$P/oorexx_cornerman_task_v0.1-dev2"; BENCH="$P/oorexx_cornerman_bench_v0.1-dev7"; HOLD="$P/oorexx_slam_sleeperhold_v0.3"
C="$P/oorexx_rexxmas_c_interpreter_v0.26"; CRYPTO="$P/oorexx_crypto_v0.8.5"; SMTP="$P/oorexx_smtp_secure_stack_v0.1-dev7.8"; export BENCH_ASM="$P/oorexx_asm_machine_v0.1-dev30"
R="$TASK/plugin/task:$P/oorexx_cornerman_task_slam_v0.1-dev6:$P/oorexx_cornerman_branches_plan_v0.1-dev1:$BENCH/src:$BENCH/own:$BENCH/tests:$CM:$CM/tests:$HOLD:$C/src:$P/oorexx_rexxmas_cpp_v38.5/src:$BENCH_ASM/src:$P/oorexx_objc_interpreter_v0.6:$P/oorexx_rexxmas_connector_v0.1/src:$P/oorexx_rexxmas_connector_openssl_v0.1/src"
for d in oorexx_spreadsheet_intentions/src oorexx_callback_auth/src oorexx_crypto_auth/src oorexx_https_server_v0.4.5/rexx oorexx_api_client_v0.4.1/src alchemy_secured_dispatch_v0.1-dev6/src oorexx_access_roles_v0.1-dev3/src \
  oorexx_memory_fabric_xtp_candidate8/vendor/storage-zoning oorexx_cornerman_provider_gateway_v0.1-dev3 oorexx_access_permissions_v0.2/src alchemy_objects_v0.8/src oorexx_work_load_units_v0.12/src institutional_policy_v0.8/src \
  security_effect_v0.14/src wire_ui_server_v0.17/src oorexx_logging_v0.7/src oorexx_posix_v0.1-dev1/src oorexx_posix_v0.1-dev1/src/providers oorexx_archive_v0.1-dev1/src oorexx_compress_v0.1-dev5/src oorexx_crypto_v0.8.5/src \
  oorexx_rexxsql_backend_v0.1.1/src oorexx_native_database_backends/src runtime_reference_v0.4/src oorexx_foreign_runtime_v0.22.6/rexx oorexx_smtp_secure_stack_v0.1-dev7.8 oorexx_smtp_secure_stack_v0.1-dev7.8/src \
  oorexx_socket_provider/src oorexx_storage_fabric_v0.1-dev23/src oorexx_rasenfalcon_auth_roles_v0.1-dev2/src oorexx_ldap_identity_v0.1-dev9/src oorexx_secret_broker_v0.2/src oorexx_ldap_identity_v0.1-dev9 oorexx_queue_fabric_v0.9-dev15/src
do R="$R:$P/$d"; done
( IFS=:; for d in $R; do [ -d "$d" ] || { echo "Not there: $d"; exit 1; }; done ) || no "A package is missing. The copy of the packages may be older than 27 December 2026."
# ---- a folder of its own; everything ends with it ----
W="$(mktemp -d /tmp/cornerman-task-XXXXXX)" || no "No folder could be made in /tmp."; chmod 700 "$W"; PID=""; mkdir -p "$W/home/.claude" "$W/empty" "$W/plugins"
clean() {
  trap '' INT TERM
  if [ -n "$PID" ] && kill -0 "$PID" 2>/dev/null; then echo stop > "$W/ask"; for i in $(seq 150); do kill -0 "$PID" 2>/dev/null || break; sleep .2; done; kill -9 "$PID" 2>/dev/null; fi
  h="$(cat "$W/h1.pid" 2>/dev/null)"; case "$h" in ''|*[!0-9]*) ;; *) grep -qa cornerman_plugin_host "/proc/$h/cmdline" 2>/dev/null && kill -9 "$h" 2>/dev/null;; esac
  case "$W" in /tmp/cornerman-task-??????) rm -rf "$W";; esac
}
trap clean EXIT; trap 'echo; echo "Stopped."; exit 1' INT TERM
echo "1. Cornerman and the bench start on this computer ..."
if [ -z "$REXXSQL_LIB" ]; then sh "$P/oorexx_rexxsql_backend_v0.1.1/tools/build_rexxsql.sh" "$W/lib" > "$W/sql.out" 2>&1 || { tail -5 "$W/sql.out"; echo "The database library could not be built. Nothing was asked of a model."; exit 1; }; REXXSQL_LIB="$W/lib"; fi
cp -r "$BENCH/plugin/bench" "$TASK/plugin/task" "$W/plugins/"
( cd "$CM" && REXX_PATH="$R" LD_LIBRARY_PATH="$REXXSQL_LIB:$P/oorexx_foreign_runtime_v0.22.6/build:$CRYPTO/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" RF_SMTP_BRIDGE_DIR="$SMTP/bridge" \
  exec setsid rexx tests/with_crypto.rex "$K/parts/trial.rex" "$W" "$HOLD" "$CRYPTO/native/openssl_direct.bridge.json" "$CM" "$W/plugins" "$K" < /dev/null 2> "$W/core.err" > >(grep --line-buffered '^  [0-9][0-9]:\|^The trial' ) ) &
for i in $(seq 600); do [ -e "$W/ready" ] || [ -e "$W/failed" ] && break; sleep .2; done
PID="$(pgrep -f "with_crypto.rex $K/parts/trial.rex $W " | head -1)"
[ -e "$W/ready" ] || { echo "It did not start:"; cat "$W/failed" 2>/dev/null; tail -5 "$W/core.err"; echo "Nothing was asked of a model."; exit 1; }
ask() { rm -f "$W/answer"; echo "$*" > "$W/ask.tmp"; mv "$W/ask.tmp" "$W/ask"; for i in $(seq 1500); do [ -e "$W/answer" ] && { cat "$W/answer"; return 0; }; [ -e "$W/failed" ] && break; sleep .2; done; echo "NO ANSWER"; return 1; }
if [ "$2" = "--check-held-back" ]; then for j in cpp rpg; do ask job $j >/dev/null; e=$j; [ $j = rpg ] && e=rpgle; for f in "$K"/tests/*.$e; do echo "$(basename "$f"): $(ask held "$f")"; done; done; exit 0; fi
# ---- the job and who pays ----
echo; echo "2. The job. Each of the two has ten more tests that are held back."
echo; echo "   1  RPG IV: price one line of an order, as a program that others call"; echo "   2  C++: add up money for each name"; echo "   3  C++, a job of your own (no tests are held back)"
J=""; while :; do printf '1, 2 or 3 > '; read -r J || exit 1; case "$J" in 1|2|3) break;; esac; done
OWN=0; L=cpp; [ "$J" = 1 ] && L=rpg; ask job $L >/dev/null
if [ "$J" = 3 ]; then OWN=1; echo "   Type it in one line: one C++ program that reads and prints text."; printf '> '; read -r JOB; [ -n "$JOB" ] || no "There was no job."
else JOB="$(cat "$K/parts/job-$L.txt")"; echo; echo "$JOB" | sed 's/^/   /'; fi
if [ $L = rpg ]; then ENG="asm-ibm-rpgle"; HOW="Each test needs a driver: one CL program as in the job. A driver may call the program several times."; else ENG="cpp"; HOW="No driver is needed."; fi
echo; echo "   The programs are not compiled and never run on this computer itself: an interpreter written in ooRexx runs them."
echo; echo "3. The model is $M. At most $MOST turns of Claude Code, and at most 2 dollars in all."
echo "   Give an Anthropic API key (it is not shown), or press Enter to use the sign-in that Claude Code has on this computer."
printf '> '; read -rs KEY; echo
for v in $(compgen -e | grep '^CLAUDE\|^CCR_\|^ANTHROPIC_'); do [ "$v" = CLAUDE_CONFIG_DIR ] && [ -z "$KEY" ] || unset "$v"; done   # Claude Code starts clean, whatever this shell was started from
B="${REAL_TEST_BASE:-https://api.anthropic.com}"; [ -n "$REAL_TEST_BASE" ] && export ANTHROPIC_BASE_URL="$REAL_TEST_BASE"
PAYS="the sign-in of Claude Code"
if [ -n "$KEY" ]; then PAYS="an API key"
  S="$(printf 'x-api-key: %s\nanthropic-version: 2023-06-01\n' "$KEY" | curl -s -m 30 -o /dev/null -w '%{http_code}' -H @- "$B/v1/models")"
  [ "$S" = 200 ] || { echo "Anthropic did not accept the key, or could not be reached (answer $S). Nothing was asked of a model."; exit 1; }
  echo '{"hasCompletedOnboarding":true}' > "$W/home/.claude.json"
fi
OUT="$HOME/Downloads"; [ -d "$OUT" ] || OUT="$HOME"; REP="$OUT/cornerman_task_trial_$(date +%Y%m%d_%H%M%S).txt"
SID=""; N=0; SUM=0
turn() { # one turn of Claude Code with the words $1; it goes on in the same conversation
  N=$((N+1)); ask mcp >/dev/null || return 1
  set -- "$1" -p --model "$M" --output-format json --strict-mcp-config --mcp-config "$W/mcp.json" --setting-sources "" --tools "" --allowedTools mcp__cornerman --max-budget-usd $CAP --settings '{"switchModelsOnFlag":false}'
  [ -n "$SID" ] && set -- "$@" --resume "$SID"
  T="$1"; shift
  if [ -n "$KEY" ]; then echo "$T" | ( cd "$W/empty" && HOME="$W/home" ANTHROPIC_API_KEY="$KEY" NODE_EXTRA_CA_CERTS="$W/tls.crt" DISABLE_TELEMETRY=1 DISABLE_AUTOUPDATER=1 ENABLE_TOOL_SEARCH=false timeout 1500 claude "$@" > "$W/turn.json" 2> "$W/turn.err" )
  else echo "$T" | ( cd "$W/empty" && NODE_EXTRA_CA_CERTS="$W/tls.crt" DISABLE_TELEMETRY=1 DISABLE_AUTOUPDATER=1 ENABLE_TOOL_SEARCH=false timeout 1500 claude "$@" > "$W/turn.json" 2> "$W/turn.err" ); fi
  set -- $(ask turn "$W/turn.json"); [ "$1" != "-" ] && SID="$1"; SUM="$3"
  echo "   turn $N ended, \$$(printf %.4f "$2" 2>/dev/null) for it, \$$(printf %.4f "$3" 2>/dev/null) so far"
  SAID="$(sed -n 's/.*"is_error":true.*"result":"\([^"]*\)".*/\1/p' "$W/turn.json" 2>/dev/null | cut -c1-300)"; [ -n "$SAID" ] && echo "   Claude Code said: $SAID"
  if [ -n "$KEY" ]; then t="$W/home"; else t="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; t="${t%/.claude}"; fi   # answers without a verdict stand only in Claude Code's own record of the talk
  t="$(find "$t/.claude/projects" "$t/projects" -name "$SID.jsonl" 2>/dev/null | head -1)"
  [ -n "$SID" ] && [ -n "$t" ] && grep '"tool_result"' "$t" | grep 'the bench cannot run this program: ' | sed 's/.*the bench cannot run this program: //; s/[\\"].*//' | cut -c1-200 > "$W/unjudged"
  [ -s "$W/turn.err" ] && head -c 600 "$W/turn.err"
  awk "BEGIN{exit !($SUM >= $STOPAT)}" && { echo "   The limit of money is reached. No further turn."; N=$MOST; }
  return 0
}
WAY="You work through Cornerman's task tools, which are the only tools you need: task_propose, task_show, task_claim, task_submit, task_check, and the bench tools to look into a program that goes wrong. No other way of working is open to you."
echo; echo "4. The agent plans. It proposes a plan with tests, and no program yet. This can take a few minutes."
turn "$WAY

THE JOB:
$JOB

NOW: read the job with care and propose one plan with task_propose, for the engine $ENG. $HOW One step is right for a single program. Its tests are what the person will judge you by, so write tests that would catch a wrong program. Then stop and wait: the person must say yes first."
VALID=0; END=""
while :; do
  ST="$(ask state)"
  [ -n "$SAID" ] && [ "$ST" != NONE ] && [ "$ST" != DONE ] && [ "$ST" != WAITS ] && { END="Claude Code stopped with an error: $SAID"; VALID=1; break; }
  [ "$ST" = NONE ] && { END="NOT VALID: the model proposed no plan, so there is no result.${SAID:+ Claude Code said: $SAID}"; break; }
  VALID=1
  case "$ST" in
  WAITS)
    ID="$(ask waiting)"; [ "$ID" = NONE ] && { END="The plan was refused, and no other one was proposed."; break; }
    echo; echo "================ THE PLAN, as the page /approvals shows it ================"; ask page; echo "==========================================================================="
    echo "(Read the drivers and what they must print.)"
    echo "Would these tests catch a wrong program? Nothing starts without your yes."
    while :; do printf 'yes or no > '; read -r A || { END="No answer was given, so nothing was sealed."; break 2; }; case "$A" in yes|no) break;; esac; done
    A2="$(ask "$A" "$ID")"; case "$A2" in Approvals*|"") ;; *) echo "$A2";; esac
    [ $N -ge $MOST ] && { END="The limit of turns or money was reached."; break; }
    if [ "$A" = yes ]; then echo; echo "5. The agent works. You see each attempt here."
      turn "The person has said yes to the plan of $ID. Claim each step, write the program and hand it in. Correct it when it fails. Go on until every step has passed or no attempt is left."
    else echo "What should be different? (one line; Enter to stop here)"; printf '> '; read -r WHY; [ -z "$WHY" ] && { END="You said no and stopped here."; break; }
      turn "The person said no to the plan of $ID. Their words: $WHY
Propose a new plan for that task with task_propose, and then stop and wait again."; fi;;
  OPEN)
    [ $N -ge $MOST ] && { END="The limit of turns or money was reached before the job was done."; break; }
    turn "The job is not done yet. Look at it with task_show and go on.";;
  STUCK)
    [ $N -ge $MOST ] && { END="The limit of turns or money was reached before the job was done."; break; }
    turn "No attempt is left under the sealed plan. Look at why it failed, propose a new plan for the same task with task_propose, and then stop and wait for the person.";;
  DONE) END="DONE: every step has passed the tests that you sealed."; break;;
  *) END="Cornerman gave no answer."; break;;
  esac
done
echo; echo "$END"
{ [ -n "$REAL_TEST_BASE" ] && echo "A REHEARSAL: a stand-in answered at $REAL_TEST_BASE, and no model."
  echo "A testable job with a real LLM, $(date -u +%FT%TZ)"; echo "Architecture: Tom Dyer. Kit and Cornerman: Claude (Opus 5.6). Task SLAM: ChatGPT. Bench: Claude (Opus 5.6). C++ interpreter: Muse, then Claude. RPG IV and CL: Claude (Fable 5.2 and Opus 5.6)."
  echo "The agent: $M in $(claude --version 2>/dev/null). Paid by $PAYS."; echo; echo "RESULT: $END"
  if [ $VALID = 1 ]; then
    if [ $OWN = 0 ]; then H="$(ask held)"; echo; echo "HELD-BACK TESTS (neither the agent nor you saw them): $H"; else echo "This was your own job, so there are no held-back tests."; fi
  fi
  echo; echo "PROGRAMS THAT COULD NOT BE JUDGED: $(grep -c . "$W/unjudged" 2>/dev/null || true). A gap of our interpreter, and no fault of the model."; sed 's/^/  /' "$W/unjudged" 2>/dev/null
  echo; echo "WHAT THIS DOES NOT SHOW: it is one model, one job and one run. Another run can end otherwise."
  if [ $L = rpg ]; then echo "The RPG here is our own model, made from IBM's documents. 236 other programs were compared with a real IBM i; this one was not. Run it on a test partition before it is used."
  else echo "The C++ interpreter is not perfect. Of 30 programs new to it, v35.0 got 2 wrong without a word (25 December 2026). So the programs below are to be checked with g++ as well."; fi; echo; echo "THE JOB"; echo "$JOB"; } > "$REP"
ask report "$REP" >/dev/null
sed -n '/^HELD-BACK/,/^$/p' "$REP"
if [ -n "$KEY" ] && grep -qF "$KEY" "$REP"; then rm -f "$REP"; echo "The key stood in the report, so the report was removed. Tell Claude."; exit 1; fi
echo; echo "The report is $REP"
