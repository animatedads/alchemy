# Native crypto for Android

Architecture: Tom Dyer ("punch through a native library", 1 January 2027).

| File | From | Changed |
|---|---|---|
| native/crypto_wasm.c, native/crypto_compat.c | oorexx_crypto_wasm 0.1-dev2, Claude (Opus 5.5) | no |
| native/rxcryptonative.cpp, native/build-openssl.sh, src/CryptoNative.cls | here, Claude (Opus 5.6); the operations in CryptoNative.cls after CryptoWasmRuntimeProvider.cls by Claude (Opus 5.5) | |
| src/crypto.cls | oorexx_crypto_v0.8.7 (Tom Dyer, Gemini, Claude, ChatGPT: see its head and its package) | no |
| src/RuntimeImplementationReference.cls | runtime_reference_v0.4 | no |
| tests/native_*.rex | the tests of oorexx_crypto_wasm 0.1-dev2; only installer and provider name differ | |
| OpenSSL's libcrypto, linked in | github.com/openssl/openssl, 4.1.1, commit e6d19b7ea82019f3b12f1dc6c291e4d7bda36e39, Apache License 2.0 (OpenSSL-LICENSE.txt) | no |

Build: native/build-openssl.sh ABI, then tools/build-crypto.sh ABI OOREXX OUT, for each processor.
