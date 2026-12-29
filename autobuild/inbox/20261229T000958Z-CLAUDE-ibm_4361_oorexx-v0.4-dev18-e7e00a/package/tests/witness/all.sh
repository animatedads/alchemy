#!/bin/sh
# all.sh CASES SEED SHOW [OPCODES]: make cases, run them on both machines, compare
D=$(cd $(dirname $0); pwd); T=$(mktemp -d); rexx $D/makecases.rex $T/in $1 $2 $4 && rexx $D/runcases.rex $T/in $T/ours && sh $D/hercules.sh $T/in $T/wit; rexx $D/comparecases.rex $T/in $T/ours $T/wit $3; R=$?; rm -rf $T; exit $R
