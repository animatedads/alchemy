#!/bin/bash
# arc.sh file.m out [mrc] : clang, libobjc2 and gnustep-base built from source
a=-fobjc-arc; [ "$3" = mrc ] && a=-fno-objc-arc
clang -g -O0 $a -fobjc-runtime=gnustep-2.0 -fblocks -fconstant-string-class=NSConstantString -fobjc-exceptions -fexceptions -DGNUSTEP -DGNUSTEP_BASE_LIBRARY=1 -DGNUSTEP_RUNTIME=1 -D_NONFRAGILE_ABI=1 -D_NATIVE_OBJC_EXCEPTIONS -I/opt/gd/include -I/opt/gs/include -I/opt/gs/Local/Library/Headers -w "$1" -o "$2" -fuse-ld=${LD_USE:-lld} -L/opt/gs/lib -L/opt/gs/Local/Library/Libraries -Wl,-rpath,/opt/gs/lib:/opt/gs/Local/Library/Libraries -lgnustep-base -lobjc -L/opt/gd/lib -Wl,-rpath,/opt/gd/lib -ldispatch -lm
