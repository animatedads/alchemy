#!/bin/sh
# Run a case image on the witness.  hercules.sh IN OUT      HERCULES is its program folder
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
IN=$1; OUT=$2; MORE=$3; W=$(mktemp -d); LEN=$(stat -c %s "$IN"); END=$(printf %X $((LEN-1)))
export LD_LIBRARY_PATH=$HERCULES/lib:$HERCULES/lib/hercules PATH=$HERCULES/bin:$PATH
printf 'CPUSERIAL 000611\nCPUMODEL 3033\nMAINSIZE 16\nXPNDSIZE 0\nNUMCPU 1\nARCHLVL S/370\nOSTAILOR QUIET\n0009 3215-C\n%s\n' "$MORE" > $W/w.cnf
printf '* nothing\n' > $W/rc; cp "$IN" $W/in; cd $W; mkfifo f; (exec 3>f; sleep 2; echo "loadcore in 0" >&3; sleep 1; echo restart >&3; sleep ${WAIT:-3}; echo "psw" >&3; echo "savecore out 0 $END" >&3; sleep 1; echo "quit force" >&3; sleep 2) &
HERCULES_RC=$W/rc hercules -n -f w.cnf < f > log 2>&1; cd - >/dev/null; mv $W/out "$OUT" || tail -20 $W/log; grep -E 'PSW|ERROR|0E ' $W/log | tail -3; rm -rf $W
