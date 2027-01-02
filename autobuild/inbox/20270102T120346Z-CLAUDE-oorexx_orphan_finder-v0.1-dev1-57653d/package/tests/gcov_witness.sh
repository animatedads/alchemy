#!/bin/sh
# gcov_witness.sh FOLDER WORK - gcc's own count of lines against the finder's, for each .c in FOLDER.  Needs gcc, gcov and rexx.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 2 January 2027.
here=$(cd "$(dirname "$0")" && pwd); src=$1; work=$2; mkdir -p "$work"
for f in "$src"/*.c; do
  n=$(basename "$f" .c); d="$work/$n"; mkdir -p "$d"; rexx "$here/split_c.rex" "$f" "$d/p.c"
  timeout 120 rexx "$here/lines_c.rex" "$d/p.c" > "$d/finder" 2>&1 </dev/null
  ( cd "$d" && gcc -O0 -w --coverage -o p p.c -lm >/dev/null 2>&1 && timeout 10 ./p >out 2>&1 </dev/null; gcov p.c >/dev/null 2>&1 || gcov p-p.gcda >/dev/null 2>&1 )
  if [ ! -f "$d/p.c.gcov" ]; then echo "NOGCC $n"; continue; fi
  grep -q '^PLAIN RETURNED' "$d/finder" || { echo "REFUSED $n"; continue; }
  grep -q '^UNREAD' "$d/finder" && { echo "UNREAD $n"; continue; }
  grep -q '^SAME 1' "$d/finder" || echo "CHANGED $n"
  awk -v n="$n" -F: 'FNR==NR{split($0,a," "); if(a[1]=="L") h[a[2]]=a[3]; next}
    {l=$2; gsub(/ /,"",l); c=$1; gsub(/ /,"",c); if(c=="-"||!(l in h)) next; t++; ran=(c!~/^[#=]/); if(ran!=h[l]){b++; print "DIFF " n " line " l " gcov " c " finder " h[l] " |" $0}}
    END{print "AGREE " n " " t-b " of " t+0}' "$d/finder" "$d/p.c.gcov"
done
