#!/bin/sh
# soc.sh FOLDER - the ATmega chips against simavr: random instructions with their clocks, then a program that watches pins, and
# the pulses of the timers.  Needs avr-gcc, libsimavr-dev and libelf-dev.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
cd "$(dirname "$0")/../.." || exit 2
W=${1:-/tmp}; bad=0; export REXX_PATH="$PWD/src:$REXX_PATH"
gcc -O1 -o "$W/one" tests/witness/simavr_one.c -lsimavr -lelf 2>/dev/null && gcc -O1 -o "$W/run" tests/witness/simavr_run.c -lsimavr -lelf 2>/dev/null || { echo "skipped: no libsimavr here"; exit 0; }
for c in atmega328p atmega2560; do rexx tests/witness/random_avr.rex 60 7 "$W/avr" $c || bad=1; "$W/one" $c "$W/avr" || bad=1; done
E=tests/soc/bin/pins.atmega328p.elf
"$W/run" atmega328p $E stimuli tests/soc/pins.stimuli | sed '/^== pins/,$d;/^Loaded/d;/^$/d' > "$W/a"
rexx tests/witness/pins.rex atmega328p $E tests/soc/pins.stimuli | sed '/^== pins/,$d;/^$/d' > "$W/b"
if cmp -s "$W/a" "$W/b"; then echo "pin interrupts and capture: $(wc -l < "$W/b") lines, the same"; else diff "$W/a" "$W/b"; bad=1; fi
E=tests/soc/bin/pwm.atmega328p.elf
"$W/run" atmega328p $E > "$W/a"; rexx tests/witness/pins.rex atmega328p $E > "$W/b"
python3 - "$W/a" "$W/b" <<'P' || bad=1
import sys
def pulses(f,pin):                      # (high, whole round) of every pulse
    t=[(int(w[1]),w[2]) for w in (l.split() for l in open(f)) if len(w)==3 and w[0]==pin]
    return {(t[i+1][0]-t[i][0],t[i+2][0]-t[i][0]) for i in range(len(t)-2) if t[i][1]=='1'}
bad=0
for pin,want in (("PB1",(126,500)),("PB2",(376,500)),("PB3",(488,2048))):
    near=lambda s:any(abs(a-want[0])<=3 and abs(b-want[1])<=3 for a,b in s)
    a,b=near(pulses(sys.argv[1],pin)),want in pulses(sys.argv[2],pin)
    print(pin,"high",want[0],"of",want[1],"clocks: simavr",a,", here",b); bad|=not(a and b)
sys.exit(bad)
P
exit $bad
