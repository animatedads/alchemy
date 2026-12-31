#!/bin/bash
# random.sh KIND FROM TO : random programs through clang+GNUstep and the interpreter
H=$(cd "$(dirname "$0")" && pwd); cd "$H/.."; T=${KEEP:-$(mktemp -d)}; mkdir -p $T; same=0; diff=0; ref=0; no=0
m=arc; [ $1 = mrc ] && m=mrc; export LD_USE=lld
for s in $(seq $2 $3); do
  f=$T/$1$s; python3 -I tests/${GEN:-gen.py} $1 $s > $f.m
  bash $H/arc.sh $f.m $f.x $m >$f.err 2>&1 || { no=$((no+1)); continue; }
  $f.x > $f.native 2>/dev/null; rexx bin/objc.rex $f.m $m > $f.ours 2>$f.say
  if grep -qa '^refused' $f.say; then ref=$((ref+1)); echo "$1 $s $(grep -a '^refused' $f.say)"; 
    n=$(wc -c < $f.ours); cmp -s -n $n $f.ours $f.native || { echo "$1 $s DIFFERS BEFORE THE REFUSAL"; diff=$((diff+1)); }
  elif cmp -s $f.native $f.ours; then same=$((same+1)); rm -f $f.*; else diff=$((diff+1)); echo "$1 $s DIFFERENT"; diff $f.native $f.ours | head -4; fi
done
echo "$1 $2-$3: $same the same, $diff different, $ref refused, $no not compiled"
