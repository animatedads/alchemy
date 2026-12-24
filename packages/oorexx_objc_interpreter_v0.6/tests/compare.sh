#!/bin/bash
# compare.sh [-s] DIR [FILE..]: each program through clang and GNUstep, and
# through the interpreter; -s keeps the native output as FILE.expected.
# Needs arc.sh, clang with libobjc2 and gnustep-base; run.rex needs none.
H=$(cd "$(dirname "$0")" && pwd); S=; [ "$1" = -s ] && { S=1; shift; }
D=$1; shift; cd "$(dirname "$0")/$D"; T=$(mktemp -d)
for f in ${@:-*.m}; do
  m=arc; grep -qE '\b(retain|release|autorelease)\]' $f && m=mrc; case $f in mrc*) m=mrc;; esac
  if ! bash $H/arc.sh $f $T/x $m >$T/err 2>&1; then echo "$f: clang refuses"; grep error: $T/err | head -5; continue; fi
  $T/x >$T/native 2>$T/nlog; grep -oP '^\S+ \S+ x\[\d+:\d+\] \K.*' $T/nlog | grep -v '^[({]' >>$T/native
  [ $S ] && cp $T/native $f.expected
  rexx ../../bin/objc.rex $f $m > $T/ours 2>$T/all; grep '^NSLog: ' $T/all | cut -c8- | grep -v '^[({]' >> $T/ours
  if cmp -s $T/native $T/ours; then echo "$f: same ($m)"; else echo "$f: DIFFERENT ($m)"; diff $T/native $T/ours | head -${LINES_MAX:-14}; tail -2 $T/all; fi
done
