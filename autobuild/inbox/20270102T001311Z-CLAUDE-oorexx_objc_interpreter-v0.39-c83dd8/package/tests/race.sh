#!/bin/bash
# race.sh FROM TO: random GCD programs, ThreadSanitizer against DATA_RACE.
# Needs libdispatch in /opt/gd and a ThreadSanitizer built with
# COMPILER_RT_INTERCEPT_LIBDISPATCH=ON, in the resource folder TSAN_RD.
# Architecture: Tom Dyer. Code: Claude (Opus 5.6).
cd "$(dirname "$0")/.."; T=$(mktemp -d); both=0; none=0; only_tsan=0; only_us=0; diff=0; other=0
for s in $(seq $1 $2); do python3 -I tests/gen_gcd.py $s > $T/a.m
 # the blocks linger, so that they meet; what the block library frees is not the program's
 (echo "#include <unistd.h>"; sed "s/\^{ /^{ usleep(400); /g" $T/a.m) > $T/a.c
 clang ${TSAN_RD:+-resource-dir $TSAN_RD} -fsanitize=thread -fblocks -g -w -I/opt/gd/include $T/a.c -o $T/x -L/opt/gd/lib -Wl,-rpath,/opt/gd/lib -ldispatch -lBlocksRuntime || continue
 t=0; for i in 1 2 3 4 5 6 7 8; do timeout 20 $T/x >$T/out 2>$T/err; awk 'BEGIN{RS="=================="} /data race/ && !/#0 free/ {f=1} END{exit !f}' $T/err && { t=1; break; }; done
 rexx bin/objc.rex $T/a.m >$T/ours 2>$T/say; grep -q '^refused' $T/say && { other=$((other+1)); echo "$s $(grep '^refused' $T/say)"; continue; }
 u=0; grep -q DATA_RACE $T/say && u=1
 case $t$u in 11) both=$((both+1));; 00) none=$((none+1)); cmp -s $T/out $T/ours || { diff=$((diff+1)); echo "$s output differs"; };; 10) only_tsan=$((only_tsan+1)); echo "$s ONLY TSAN";; 01) only_us=$((only_us+1)); echo "$s only here";; esac; done
echo "$1-$2: both see a race $both, neither $none (output differs $diff), only ThreadSanitizer $only_tsan, only here $only_us, refused $other"
