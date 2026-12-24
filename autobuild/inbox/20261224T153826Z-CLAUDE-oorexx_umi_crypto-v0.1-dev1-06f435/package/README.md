# oorexx_umi_crypto v0.1-dev1: native crypto for a job in a µMI

- **Architecture:** Tom Dyer (injected, specially compiled libraries, 15 Dec 2026; no crypto written in Rexx, it comes through the library slot, 24 Dec 2026).
- **Coding:** Claude (Opus 5.6), grid chat. **Cryptography:** the OpenSSL Project, version 3.5.4, its own source files unchanged. **Native guest it runs in, and the ROM2 rules for a closed library:** ChatGPT.
- **Written by:** Claude (Opus 5.6), 24 Dec 2026.

`lib/umicrypto.so` is one ooRexx library that needs nothing: no other library, no operating system, no clock, no entropy. The same file loads in the native ooRexx µMI guest (injected by the parent) and in ooRexx on Linux.

| Routine | Gives |
|---|---|
| `UmiSha256(bytes)`, `UmiSha512(bytes)` | lower-case hexadecimal |
| `UmiHmacSha256(key, bytes)` | lower-case hexadecimal |
| `UmiSame(a, b)` | 1 or 0, in constant time |
| `UmiEd25519Verify(public, bytes, signature)` | 1 or 0 |
| `UmiEd25519Public(private)`, `UmiEd25519Sign(private, bytes)` | raw bytes: 32, 64 |
| `UmiCryptoVersion()` | text |

## Use

A job names the routines it needs (`src/umicrypto.cls` has all the lines):

    ::routine UmiSha256 external "LIBRARY umicrypto UmiSha256"

The parent injects the library (grid emulator dev66 or later, and a guest that reads UMICFG01):

    p=.UmiProvision~new
    p~library("umicrypto", "/path/lib/umicrypto.so", sha256)      -- the first word of lib/SHA256SUMS
    host~provide(p)

Without the library the job's package does not load. There is no substitute in Rexx.

## Keys

`UmiEd25519Sign` takes a private key as an argument, so the key is in the guest's memory and in whatever carried it there. Use it only for keys that belong to the job. Estate keys stay with the parent, which signs outside the guest. Nothing here makes a key: the guest has no entropy that this library would trust.

## How it is built

`sh src/build.sh OOREXX_INCLUDE`. OpenSSL's sha256.c, sha512.c and curve25519.c are compiled as C (no assembler), without a red zone (the guest takes interrupts on the job's stack), without AVX (the guest does not enable it). `src/services.c` supplies the few functions they expect from the rest of OpenSSL and from the C library; EVP there is SHA-512 only. `src/umilib.ld` lays the file out so that its only relocations are relative ones, in one writable segment. The parent refuses a library that has anything else.

The build here is reproducible with GCC 13.3. Another compiler gives other bytes, so the package ships the library and its SHA-256.

## Tested

- `tests/test_vectors.rex` on Linux: published vectors for SHA-2 (FIPS 180-4), HMAC (RFC 4231) and Ed25519 (RFC 8032), forgeries, wrong key lengths, four threads at once. The keys in it are the RFC's published test keys.
- In the native guest under QEMU: `unit_umi_profile.rex` of rexxos_grid_emulator dev66. The published guest does not take libraries yet; that test uses a test copy that does.

## Not here

AES, ChaCha20, TLS, key generation. No claim of FIPS validation.

Licence: this package's own files as the estate's; `vendor/openssl` is under the Apache License 2.0 (`vendor/openssl/LICENSE.txt`).
