#!/bin/sh
# vectors.sh DIR [BYTES] - fetch the start of each SingleStepTests file for the 6502 and the Z80.
# The vectors (https://github.com/SingleStepTests, MIT licence) are not copied into this package.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
D=${1:?folder}; N=${2:-40000}; mkdir -p "$D/6502" "$D/z80"
U=https://raw.githubusercontent.com/SingleStepTests
h="0 1 2 3 4 5 6 7 8 9 a b c d e f"
{ for a in $h; do for b in $h; do o=$a$b
  echo "$U/65x02/main/6502/v1/$o.json $D/6502/$o.json"
  case $o in cb|dd|ed|fd) ;; *) echo "$U/z80/main/v1/$o.json $D/z80/$o.json";; esac
  for p in cb dd ed fd; do case $p$o in dd??|fd??|ed??|cb??) echo "$U/z80/main/v1/$p%20$o.json $D/z80/$p$o.json";; esac; done
  for p in dd fd; do echo "$U/z80/main/v1/$p%20cb%20__%20$o.json $D/z80/${p}cb$o.json"; done
done; done; } | xargs -P 8 -L 1 sh -c 'curl -sf -r 0-'"$N"' "$0" -o "$1" || true'
ls "$D/6502" | wc -l; ls "$D/z80" | wc -l
