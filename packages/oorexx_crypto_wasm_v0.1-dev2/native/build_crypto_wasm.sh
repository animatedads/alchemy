#!/bin/sh
# build_crypto_wasm.sh: rebuild native/crypto_wasm.wasm from pinned sources.
# Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
#
# Kit: git, perl, make, python3, and Zig 0.17.1 (pip install ziglang==0.17.1).
# Sources (pinned):
#   jedisct1/openssl-wasm  73f0cf14ef37  (build recipe, WASM patches, small libc; MIT)
#   openssl/openssl        e6d19b7ea  (OpenSSL 4.1.1, the submodule; Apache-2.0)
# Output: crypto_wasm.wasm next to this script. Only the browser-safe "base"
# libcrypto is built (lime1+simd128; no wide arithmetic, which V8 and
# JavaScriptCore do not run yet).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
WORK=${CRYPTO_WASM_WORK:-"$HERE/.build"}
RECIPE_COMMIT=73f0cf14ef37ce32990453b6832d8b9aa900bf02
OPENSSL_COMMIT=e6d19b7ea82019f3b12f1dc6c291e4d7bda36e39

command -v zig >/dev/null 2>&1 || ZIGDIR=$(python3 -c 'import ziglang, os; print(os.path.dirname(ziglang.__file__))')
[ -n "${ZIGDIR:-}" ] && PATH="$ZIGDIR:$PATH"
ZIGV=$(zig version)
[ "$ZIGV" = "0.17.1" ] || echo "WARNING: Zig $ZIGV; this build was qualified with 0.17.1" >&2

mkdir -p "$WORK"
R="$WORK/openssl-wasm"
if [ ! -d "$R/.git" ]; then
  git clone -q https://github.com/jedisct1/openssl-wasm.git "$R"
fi
git -C "$R" checkout -q "$RECIPE_COMMIT"
git -C "$R" submodule update -q --init --depth 1 openssl
[ "$(git -C "$R/openssl" rev-parse HEAD)" = "$OPENSSL_COMMIT" ] || { echo "OpenSSL submodule is not $OPENSSL_COMMIT" >&2; exit 1; }
if [ ! -f "$R/.patched" ]; then (cd "$R" && sh patch.sh) && touch "$R/.patched"; fi
# Reproducible: OpenSSL's "built on" date is the OpenSSL commit's own time,
# the include path it records is relative, and our sources are compiled by
# relative name, so no build directory leaks into the module.
SOURCE_DATE_EPOCH=$(git -C "$R/openssl" log -1 --format=%ct)
export SOURCE_DATE_EPOCH

LIBC_INCLUDE="$R/libc/include"
B="$R/build/base"
if [ ! -f "$B/libcrypto.a" ]; then
  rm -rf "$B"; mkdir -p "$B"
  (cd "$B" && env CROSS_COMPILE="" AR="zig ar" RANLIB="zig ranlib" CC="zig cc --target=wasm32-freestanding" \
    CFLAGS="-Ofast -fno-PIC -mcpu=lime1+simd128 -Werror -Qunused-arguments -Wno-shift-count-overflow" \
    CPPFLAGS="-isystem ../../libc/include -D_BSD_SOURCE" \
    "$R/openssl/Configure" --banner="wasm32-freestanding port" --with-rand-seed=getrandom \
    enable-ec_nistp_64_gcc_128 no-apps no-asm no-async no-docs no-dso no-egd no-ktls no-module \
    no-posix-io no-secure-memory no-shared no-sock no-stdio no-tests no-thread-pool no-threads \
    no-ui-console no-weak-ssl-ciphers wasm32-freestanding >/dev/null
   make -s -j"$(getconf _NPROCESSORS_ONLN)" build_generated
   make -s -j"$(getconf _NPROCESSORS_ONLN)" libcrypto.a)
fi
L="$R/build/libc"
if [ ! -f "$R/build/libc-freestanding.a" ]; then
  rm -rf "$L"; mkdir -p "$L"
  (cd "$R" && zig build-lib -target wasm32-freestanding -mcpu lime1+simd128 -O ReleaseFast -fno-PIC -fcompiler-rt -fstrip \
    libc/src/libc.zig -femit-bin="$L/libc.a")
  for m in $(zig ar t "$L/libc.a"); do zig ar p "$L/libc.a" "$m" > "$L/$(basename "$m")"; done
  (cd "$L" && zig ar rcs "$R/build/libc-freestanding.a" libc_zcu.o compiler_rt.o)
fi

cd "$HERE"
zig cc --target=wasm32-freestanding -mcpu=lime1+simd128 -O2 -fno-PIC -Wall -Wextra \
  -isystem "$LIBC_INCLUDE" -I "$B/include" -I "$R/openssl/include" \
  crypto_wasm.c crypto_compat.c "$B/libcrypto.a" "$R/build/libc-freestanding.a" \
  -Wl,--no-entry \
  -Wl,--export=compat_edwards25519_add -Wl,--export=compat_edwards25519_multiply \
  -Wl,--export=compat_x25519_public -Wl,--export=compat_x25519_shared -Wl,--export=compat_ed448_keypair \
  -Wl,--strip-all -o "$HERE/crypto_wasm.wasm"
echo "BUILT $HERE/crypto_wasm.wasm"
sha256sum "$HERE/crypto_wasm.wasm" "$B/libcrypto.a" 2>/dev/null || shasum -a 256 "$HERE/crypto_wasm.wasm" "$B/libcrypto.a"
