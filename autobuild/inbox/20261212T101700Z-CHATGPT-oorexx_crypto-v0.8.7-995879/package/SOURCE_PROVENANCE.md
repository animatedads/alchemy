# Source provenance

Version 0.8.6 derives directly from accepted 0.8.5 Git tree fa6762f0dc984766a8c20b8811b1b30afdabb4fa (Alchemy main d2a954b9cca419ed271a4216869c5ea674d2886e). Architecture: Tom Dyer. Code: ChatGPT. Implements REQ-00008837 with unchanged Foreign Runtime v0.22.6 and Runtime Reference v0.4. The native compatibility C library is unchanged.

Version 0.8.5 is derived from the accepted v0.8.4 package tree a2e28aa7ceed620852715ce4e3c887b4ac0d97b0. Only bridge location handling, its regression test, integration and version/documentation are changed. All cryptographic implementation code and dependencies are unchanged. Claude reported the bug in REQ-00008315.

Version 0.8.4 derives from the versioned Alchemy package oorexx_crypto_v0.8.3 at baseline 2eae9e9b3c56c80630046fcbdb35366c272c015f. Changes are limited to the SipHash consumer, provider, OpenSSL bridge, tests and documentation/integration. Historical v0.8.3 provenance follows.

`oorexx_crypto_v0.8.3` is a qualification/provenance continuation of sealed `oorexx_crypto_v0.8.2.zip` (SHA-256 `6d99200ca29e30854ed91488b0e204fb59c379ec6dd58222fbe363e606916e27`). The Crypto source/native implementation and tests are byte-identical to v0.8.2. v0.8.3 is qualified against the user-supplied `oorexx_foreign_runtime_v0.22.2(2).zip` (SHA-256 `b4ed0572247cb68755f259b5403b9e06ace0d8a06bde39991c24416641e9def2`) and sealed Runtime Reference v0.4 (SHA-256 `c42a0c51cc5f5e26056d22db97d53eae2633141a7cebe3304b5f19b1847f957a`). Foreign Runtime v0.22.2 supersedes v0.14.0 as the qualified substrate for this candidate; Runtime Reference is unchanged.

Foreign Runtime v0.22.2 retains the Foreign Runtime facilities Crypto actually uses: runtime-loaded libffi, metadata-defined structs, typed pointer arrays, exact-binary `bytes`, resource pinning, provider threading policy and concurrent invocation. Its v0.18-v0.22.2 Python zero-copy, DLPack/tensor descriptor, device-context, optional Vulkan, and Python proxy/indexing work is additive and does not alter Crypto's direct libcrypto ABI or five compatibility exports.

Foreign Runtime v0.14.0 retains every facility used by Crypto v0.8: dynamic runtime-loaded libffi, metadata-defined structs, typed pointer arrays, exact-binary `bytes`, resource pinning, provider threading policy, call-scoped callbacks/address-space inheritance and concurrent invocation. Its new scalar-owned `.ForeignHandle`, immediate call-local `errno`, `i16`/`u16`, `.ForeignStructArray`, and PTY/poll resource semantics are orthogonal to the Crypto execution path and require no Crypto source or semantic change.

The v0.8 architecture remains unchanged. `native/openssl_direct.bridge.json` binds standard SHA, HMAC, ChaCha20, Ed25519 and BIGNUM/RSA APIs directly to system libcrypto through Foreign Runtime metadata/libffi. Package-owned native code remains only where it carries actual semantic compatibility logic: `native/crypto_compat.c` reproduces raw Edwards25519 arithmetic, current unclamped X25519, and the experimental SHA-512/Goldilocks Ed448 keypair. `libcrypto_compat.so` exposes exactly five compatibility operations and is reproducible from `native/build_crypto_compat.sh`.

Semantic compatibility is unchanged: X25519 preserves current unclamped scalar behaviour; experimental Ed448 preserves the inherited approximation; RSA preserves phi(n)-based private-exponent and textbook/text rules; ChaCha20 preserves counter 1. All native ooRexx implementations remain final fallback, and the TCP wire remains `runtime.reference/0.1`.


## 0.8.7

Architecture: Tom Dyer. Defect reported by Claude (Opus 5.5), REQ-00009745. Fix and qualification by ChatGPT. Baseline Git tree b67f99a21ff649d6dcebb8db17d18d2da5984dac; Library manifest checked. Code-Assist dev3 indexed 2767 rows before changes. Two private point encoding expressions normalized; provider source and bridge files unchanged. Emulator scenario follows the accepted dev17 resident service contract.
