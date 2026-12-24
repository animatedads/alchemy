#!/bin/sh
# Builds lib/umicrypto.so.  sh build.sh OOREXX_INCLUDE [OUT]     Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.
set -e
H=$(cd "$(dirname "$0")/.." && pwd); I=$1; O=${2:-$H/lib/umicrypto.so}; V=$H/vendor/openssl; W=$(mktemp -d); trap 'rm -rf "${W:?}"' EXIT
# no red zone: the guest takes interrupts on the job's own stack.  No AVX: the guest does not enable it.
F="-O2 -fPIC -ffreestanding -mno-red-zone -fno-stack-protector -fcf-protection=none -fvisibility=hidden -fno-asynchronous-unwind-tables -fno-builtin -w -march=x86-64 -ffile-prefix-map=$H=."
D="-DOPENSSL_NO_ASM -DNDEBUG -I$V/include -I$V -I$V/crypto/ec"
for f in crypto/sha/sha256 crypto/sha/sha512 crypto/ec/curve25519; do gcc $F $D -c "$V/$f.c" -o "$W/$(basename $f).o"; done
gcc $F $D -c "$H/src/services.c" -o "$W/services.o"
g++ $F $D -fno-exceptions -fno-rtti -I"$I" -c "$H/src/umicrypto.cpp" -o "$W/umicrypto.o"
gcc -shared -nostdlib -Wl,-Bsymbolic,-z,noexecstack,-z,max-page-size=4096,--hash-style=sysv,--build-id=none,-soname,libumicrypto.so,--no-undefined -Wl,-T,"$H/src/umilib.ld" -o "$O" "$W/umicrypto.o" "$W/services.o" "$W/sha256.o" "$W/sha512.o" "$W/curve25519.o"
strip --strip-unneeded "$O"; chmod 0644 "$O"
