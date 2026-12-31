#!/bin/bash
# compare.sh [-s] DIR [FILE..]: each program (a file, or in projects a folder) through clang and GNUstep, and
# through the interpreter; -s keeps the native output as FILE.expected.
# Needs arc.sh, clang with libobjc2 and gnustep-base; run.rex needs none.
H=$(cd "$(dirname "$0")" && pwd); S=; [ "$1" = -s ] && { S=1; shift; }
D=$1; shift; cd "$(dirname "$0")/$D"; T=$(mktemp -d)
L=*.m; [ "$D" = projects ] && L=$(ls -d */ | tr -d /)
for f in ${@:-$L}; do
  m=arc; grep -rqE '\b(retain|release|autorelease)\]' $f && m=mrc; case $f in mrc*) m=mrc;; esac
  if ! bash $H/arc.sh $f $T/x $m >$T/err 2>&1; then echo "$f: clang refuses"; grep error: $T/err | head -5; continue; fi
  I=/dev/null; [ -f $f.input ] && I=$f.input; $T/x <$I >$T/native 2>$T/nlog; grep -oP '^\S+ \S+ x\[\d+:\d+\] \K.*' $T/nlog | grep -v '^[({]' >>$T/native
  [ $S ] && cp $T/native $f.expected
  timeout 100 rexx ../../bin/objc.rex $f $m input=$I > $T/ours 2>$T/all; grep '^NSLog: ' $T/all | cut -c8- | grep -v '^[({]' >> $T/ours
  if ! [ -s $T/native ]; then echo "$f: NOTHING PRINTED by the native program: no test"; tail -3 $T/nlog
  elif cmp -s $T/native $T/ours; then echo "$f: same ($m)"; else echo "$f: DIFFERENT ($m)"; diff $T/native $T/ours | head -${LINES_MAX:-14}; tail -2 $T/all; fi
done
