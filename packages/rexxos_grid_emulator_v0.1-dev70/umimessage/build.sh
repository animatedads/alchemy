#!/bin/sh
# Builds umimessage.so.  sh build.sh OOREXX_INCLUDE [OUT]     Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.
set -e
H=$(cd "$(dirname "$0")" && pwd); O=${2:-$H/umimessage.so}; W=$(mktemp -d); trap 'rm -rf "${W:?}"' EXIT
# no red zone: the guest takes interrupts on the job's own stack.  No loop is turned into memcpy: there is none.
g++ -O2 -fPIC -ffreestanding -mno-red-zone -fno-stack-protector -fcf-protection=none -fvisibility=hidden -fno-asynchronous-unwind-tables -fno-builtin -fno-tree-loop-distribute-patterns \
  -fno-exceptions -fno-rtti -w -march=x86-64 -ffile-prefix-map="$H"=. -I"$1" -c "$H/umimessage.cpp" -o "$W/m.o"
gcc -shared -nostdlib -Wl,-Bsymbolic,-z,noexecstack,-z,max-page-size=4096,--hash-style=sysv,--build-id=none,-soname,libumimessage.so,--no-undefined -Wl,-T,"$H/umilib.ld" -o "$O" "$W/m.o"
strip --strip-unneeded "$O"; chmod 0644 "$O"
