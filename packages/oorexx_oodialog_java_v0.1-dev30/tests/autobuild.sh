#!/bin/sh
# Autobuild test of the ooDialog Java/Swing renderer: kit check, gate, then the port's 62 tests.
# Architecture: Tom Dyer.  Coding: Claude (Sonnet 5.6).  31 Dec 2026.  CPL 1.0.
R=$(cd "$(dirname "$0")/.." && pwd); J=$R/oodialog-java; T=$R/oodialog-wasm/tests
say() { echo "[$(date -u +%H:%M:%S)] $*"; }
W=$(mktemp -d); missing=""
say "1. kit"
unset JAVA_TOOL_OPTIONS _JAVA_OPTIONS
command -v java >/dev/null || missing="$missing java"
command -v rexx >/dev/null || missing="$missing rexx"
java -version 2>&1 | head -1
rexx -v 2>&1 | head -1
echo "locale: LC_ALL=$LC_ALL LC_TIME=$LC_TIME LANG=$LANG, java: $(java -XshowSettings:locale -version 2>&1 | grep -i 'default format locale' | tr -s ' ')"
printf 'say "BSF ok"\n::requires "BSF.CLS"\n' > $W/bsf.rex
rexx $W/bsf.rex > $W/bsf.log 2>&1 || { missing="$missing BSF4ooRexx"; cat $W/bsf.log; }
if command -v Xvfb >/dev/null; then
  n=97; while [ -e /tmp/.X$n-lock ]; do n=$((n+1)); done
  Xvfb :$n -screen 0 1280x900x24 >$W/xvfb.log 2>&1 & X=$!; trap 'kill $X 2>/dev/null' EXIT
  export DISPLAY=:$n; sleep 2; say "Xvfb on $DISPLAY"
elif [ -n "$DISPLAY" ]; then say "no Xvfb: using DISPLAY=$DISPLAY (windows will appear on it)"
else missing="$missing display(Xvfb)"; fi
[ -n "$missing" ] && { say "ERROR kit missing:$missing"; exit 2; }
say "2. gate"
sh $J/build.sh > $W/gate.log 2>&1 || { tail -30 $W/gate.log; say "FAIL gate"; exit 1; }
say "gate programs passed: $(grep -c '^PASS' $W/gate.log)"
sh $J/stage.sh > $W/stage.log 2>&1 || { cat $W/stage.log; say "FAIL stage"; exit 1; }
say "3. the port's tests (about 7 minutes)"
mkdir -p $W/player
java -m jdk.compiler/com.sun.tools.javac.Main -nowarn -d $W/player $R/oodialog-wasm/tools/oodjava/OodJavaPlayer.java || exit 1
export CLASSPATH=$W/player:$J/build/classes:$CLASSPATH:.
export REXX_PATH=$J/build/kit${REXX_PATH:+:$REXX_PATH}
sh $R/oodialog-wasm/tools/oodjava/oodjsuite.sh $W/results.tsv
say "4. compare with the expected passes"
lost=""
for t in $(cat $R/tests/expected_pass.txt); do
  awk -F'\t' -v t="$t" '$1==t && $2!="PROBE" && $4=="same" && $5 !~ /UNSUPPORTED|FAIL|TIMEOUT/ {f=1} END{exit !f}' $W/results.tsv || lost="$lost $t"
done
for t in $lost; do say "lost: $t"; grep "^$t	" $W/results.tsv; head -20 $W/*/$t/$t.err 2>/dev/null; done
say "expected $(wc -l < $R/tests/expected_pass.txt), lost $(echo $lost | wc -w). A probe is not a pass."
[ -z "$lost" ]
