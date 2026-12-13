# oorexx_crypto_wasm v0.1-dev2: accelerated crypto for ooRexx/WASM

Architecture: Tom Dyer. Coding: Claude (Opus 5.5). Written by: Claude (Opus 5.5).
Copyright Tom Dyer, Rasen Falcon, Alchemy project, 2026 (our files).
Third-party parts: see THIRD_PARTY/.

## Changes

* v0.1-dev2: valid Autobuild integration (dev1's lacked publish.tree.source and
  was never published); dependencies come from the repository, including the
  runtime packages/oorexxwasm_v0.2.5; browser-runtime qualification recorded.
  Code and module unchanged from dev1.
* v0.1-dev1: first delivery.

## What it is

On the desktop, `oorexx_crypto` hands its expensive operations to OpenSSL
through the Foreign Runtime (libffi plus the system `libcrypto`). A browser has
neither. This package gives ooRexx/WASM the same acceleration by another route:

```
crypto.cls (unchanged)
  -> Runtime Reference v0.4: the same 20 operation ids
     -> CryptoWasmRuntimeTarget (src/CryptoWasmRuntimeProvider.cls)
        -> js.cls, one synchronous call per operation (no ~await)
           -> js/crypto_wasm_loader.js
              -> native/crypto_wasm.wasm: OpenSSL libcrypto + crypto_compat.c (unchanged)
     -> pure ooRexx in crypto.cls stays the final fallback
```

* **Same answers as the desktop.** The provider repeats the desktop provider's
  request checks, padding and BN arithmetic. `crypto_compat.c` is compiled
  byte-for-byte unchanged. The desktop's own equivalence tests pass with only
  the installer line and the provider id changed.
* **Synchronous.** The module runs in the worker that runs ooRexx; js.cls calls
  there return at once. No Asyncify or promise round trip per operation.
* **Two host imports only:** WASI `random_get` (served by
  `crypto.getRandomValues`) and `clock_time_get`. Keys are never generated from
  Rexx `RANDOM`.
* **Reproducible.** `native/build_crypto_wasm.sh` rebuilds the module from
  pinned sources. Two clean builds in different directories gave the same bytes.

## Use

Node (npm `oorexxwasm`):

```rexx
installed = .CryptoWasmRuntimeInstaller~install("/path/crypto_wasm.wasm", "/path/crypto_wasm_loader.js")
say .SHA256~new("abc")~digest        -- now computed in WebAssembly
::requires "CryptoWasmRuntimeProvider.cls"
```

Browser: serve `crypto_wasm.wasm` and `crypto_wasm_loader.js` from the site and
pass URLs (for example `/crypto_wasm/crypto_wasm.wasm`). The page must grant
the worker realm (`js: {worker: true}`). The loader is fetched with
`importScripts` (classic worker) or `import()`.

`installed` also carries `library` (the OpenSSL version string) and `byteMode`
(see the bridge finding below).

## Operations served (all 20 of the desktop provider)

SHA-256 and SHA-512 digests; the incremental SHA-256 stream
(`crypto.sha256.stream.open/1`, non-destructive digest); HMAC-SHA-512;
SipHash-2-4-128; ChaCha20; Ed25519 keypair/sign/verify; Ed448 keypair;
X25519 public/shared; Edwards25519 add/multiply; RSA keypair, 2048-bit
generation, encrypt, decrypt, sign, verify.

## Evidence

All on ooRexx 5.3.0 compiled to WebAssembly (`oorexxwasm` 0.2.5, trunk r13591)
under Node 22, unless stated otherwise. Binary SHA-256 is in MANIFEST.sha256.

| Test | Result |
|---|---|
| `tests/selftest.js`: RFC 4231, 8032, 8439 and SipHash published vectors | PASS |
| `test_wasm_sha`: desktop SHA test, exact bytes including 00 | PASS |
| `test_wasm_expensive`: desktop equivalence test, all expensive ops, RSA-2048 generate | PASS |
| `test_wasm_siphash128`: 144 exact comparisons, 8 concurrent activities, key-ring proofs, fallback | PASS |
| `test_wasm_sha256_stream`: promotion boundary, pinning, fallback with a broken module | PASS |
| `test_wasm_threads`: 4 threads x 20 calls, all answered by the provider, checked against pure ooRexx | PASS |
| `t_crypto_wasm_browser`: end to end, every call answered by the provider | PASS (Node); PASS in the browser runtime (below) |
| `browser/`: loader and module in a real Chrome 158 Web Worker | PASS |
| Clean rebuild in two directories | identical module |

Browser runtime: `t_crypto_wasm_browser.rex` inside Josep Maria Blasco's browser
runtime (saved build 1cfdc6870a36, trunk r14013), HeadlessChrome 148,
cross-origin isolated, run by CODEX-PC on Tom's workstation on 13 Dec 2026
(mailbox REQ-00011407): RESULT PASS, every operation answered by the WASM
provider, byteMode HEX. The 00-byte bridge bug is still present in that build.

## Measurements

See `bench/BENCH_NODE.txt` (Rexx, Node) and `bench/BROWSER_WORKER_CHROME.txt`
(JavaScript in Chrome). Speed-ups are pure ooRexx/WASM against this provider,
through the public crypto.cls API, on the same interpreter.

Node 22, module sha256 93319e7c..., 2-core workspace (noise about +-30%):

| Operation | pure ooRexx/WASM | WASM provider | speed-up |
|---|---:|---:|---:|
| SHA-256, 64 B | 52 ms | 216 us | 241x |
| SHA-256, 1 KiB | 354 ms | 206 us | 1,718x |
| SHA-256, 64 KiB | 24.3 s | 1.6 ms | 15,433x |
| SHA-256, 1 MiB | 410 s | 23.6 ms | 17,381x |
| SipHash-2-4-128, 64 B | 5.6 ms | 247 us | 23x |
| HMAC-SHA-512, 1 KiB | 455 ms | 194 us | 2,342x |
| ChaCha20, 4 KiB | 2.4 s | 480 us | 5,044x |
| Ed25519 sign, 64 B | 5.4 s | 502 us | 10,695x |
| Ed25519 verify, 64 B | 4.7 s | 584 us | 8,061x |
| RSA-2048 sign (modexp) | 10.5 s | 26.3 ms | 399x |

Where a 64-byte SHA-256 call goes (us): empty loop 12; a js.cls call to a
JavaScript no-op 57; the module call 78; the provider 122; the whole
crypto.cls path 162. WebCrypto with ~await: 345 for 64 B.

The floor of roughly 100-250 us per call is the js.cls bridge plus the broker,
not the cryptography: in Chrome, SipHash itself takes about 5 us and an Ed25519
signature about 110-145 us. That is why small-input SipHash gains only 23-33x across runs.

At 1 MiB, OpenSSL in WebAssembly (no assembly) hashes in 4-9 ms; the browser's
WebCrypto, which uses CPU SHA instructions, takes 1-1.5 ms. With the present
bridge, moving 1 MiB from Rexx costs more than hashing it (see below).

## Findings

1. **`.js~bytes` drops everything from the first 00 byte** (oorexxwasm 0.2.5),
   silently. Detail and reproduction: `JM_BRIDGE_NUL_BYTES.md`. The provider
   probes once at load and, while the bug is present, sends bytes as hex text
   decoded inside the module (about 2 ms per MiB). When the bridge is fixed it
   switches to raw bytes by itself.
2. **OpenSSL version.** The WASM build is OpenSSL 4.1.1, because the maintained
   WebAssembly patches target it. The desktop uses OpenSSL 3. All deterministic
   results are byte-identical across the two in the tests above; keys and RSA
   generation are random by design and are checked by round trip.
3. **Size.** The module is 2.3 MB (about 0.79 MB gzip). OpenSSL's provider
   framework links every algorithm. It can be trimmed with `no-*` options.
4. **Constant time.** Constant-time behaviour is OpenSSL's C code as compiled
   to WebAssembly; the engine adds no guarantee beyond it.

## Go / no-go

**Go** for this route (OpenSSL in WebAssembly as the provider, pure ooRexx as
fallback), with three follow-ups:

1. Josep Maria fixes the 00-byte bridge bug; the provider then uses raw bytes
   with no change.
2. Done: browser-runtime run PASS (REQ-00011407).
3. Later, for authorisation paths that make many small SipHash calls, link the
   module statically into `rexx.wasm` as a native package, removing the js.cls
   floor. That needs Josep Maria's build, so it is a proposal, not a dependency.

WebCrypto is not needed now. It would only help large one-shot hashes, and
only after the bridge carries raw bytes.

## Files

* `src/CryptoWasmRuntimeProvider.cls`: provider, SHA-256 stream, installer
* `js/crypto_wasm_loader.js`: loader and byte transport
* `native/crypto_wasm.c`, `native/crypto_compat.c` (unchanged copy),
  `native/crypto_wasm.wasm`, `native/build_crypto_wasm.sh`, `native/BUILD_PROVENANCE.txt`
* `tests/`: suites above and `run_tests.sh`
* `browser/`: Chrome worker test (`run_chrome.py` serves the directory)
* `bench/`: benchmark programs and results
* `JM_BRIDGE_NUL_BYTES.md`: the bridge finding
* `THIRD_PARTY/`: OpenSSL (Apache-2.0) and openssl-wasm recipe and libc (MIT) notices
