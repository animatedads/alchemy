#!/bin/sh
# asm_m3.sh FOLDER [N] [SEED] - the text of random Cortex-M3 instructions through the module's assembler and through GNU as, byte for byte.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
cd "$(dirname "$0")/../.." || exit 2
W=${1:-/tmp}; export REXX_PATH="$PWD/src:$REXX_PATH"
rexx tests/witness/asm_m3.rex "${2:-6}" "${3:-1}" "$W" || exit 1
command -v arm-none-eabi-as >/dev/null || { echo "skipped: no arm-none-eabi-as here"; exit 0; }
arm-none-eabi-as -mcpu=cortex-m3 -o "$W/a.o" "$W/a.s" || exit 1
arm-none-eabi-objcopy -O binary -j .text "$W/a.o" "$W/theirs"
python3 - "$W" <<'P'
import sys
w=sys.argv[1]; a=open(w+'/mine','rb').read(); b=open(w+'/theirs','rb').read(); n=bad=0
for k,t in enumerate(open(w+'/texts').read().splitlines(),1):
    o=32+8*k; x=a[o:o+4]; y=b[o:o+4].ljust(4,b'\0'); n+=1
    size=lambda z:4 if z[1]>>3 in(29,30,31) else 2
    if size(x)!=size(y) or x[:size(x)]!=y[:size(y)]: bad+=1; print(t,'here',x[:size(x)].hex(),', GNU as',y[:size(y)].hex()) if bad<40 else None
print(n,'texts,',bad,'differ from GNU as'); sys.exit(bad>0)
P
