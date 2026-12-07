# SIP cryptographic execution, dev20

Architecture: Tom Dyer. Implementation and qualification: ChatGPT.
The accepted dev19 engine, SocketProvider and estate authentication boundary
remain authoritative. This increment does not change SIP Digest wire semantics.

## Choose before opening SIP endpoints

| Backend | SHA-256 | MD5 / SHA-512/256 | CSPRNG | constant-time comparison | Ed25519 detached |
|---|---|---|---|---|---|
| native (default) | C++ EVP | C++ EVP | RAND_bytes | CRYPTO_memcmp | not exposed |
| foreign | Foreign Runtime SHA256 | Foreign Runtime EVP_Q_digest | Foreign Runtime RAND_bytes | Foreign Runtime CRYPTO_memcmp | estate Crypto native target |
| crypto | shared CryptoForeignRuntimeTarget | explicit Foreign Runtime extension | Foreign Runtime RAND_bytes | Foreign Runtime CRYPTO_memcmp | estate Crypto native target |

Pin Crypto v0.8.5, Foreign Runtime v0.22.6 and Runtime Reference v0.4.
OpenSSL 3 is required for the metadata bridge. Qualified on Linux x86-64,
ooRexx 5.3.0 r13196, OpenSSL 3.5.9. Other platforms not qualified.

The default native path is the fastest for ~200-byte inputs. The alternative
paths provide estate integration and explicit provider evidence, not a claim
that an FFI round-trip beats direct compiled C++. No network, subprocess, JSON
RPC, pure-Rexx cryptographic arithmetic or fallback chain is used by these
SIP crypto variants. The shared Crypto provider receives exact binary strings
and its per-call result must say COMPLETED and identify foreign.openssl.crypto.
The direct metadata bridge covers standard operations not currently exposed by
Crypto v0.8.5, rather than implementing them in Rexx.

For an operator who has configured the estate dependencies in REXX_PATH and
LD_LIBRARY_PATH, start with, for example:

```sh
SIP_CRYPTO_BACKEND=crypto rexx examples/accelerated_start.rex \
  examples/estate_registrar.rex /trusted/bootstrap.rex 127.0.0.1 5060 local-realm
```

Use foreign instead of crypto to select direct Foreign Runtime hashing.
Alternatively, trusted startup code can specify a provider before starting
any SIP server/client:

```rexx
p = .SipCryptoAccelerator~install("crypto")
/* Now create SipServer and SipClient instances. */
::requires "sip_crypto.cls"
```

Prefer the environment setting in deployed processes: this also prevents
silent native fallback if an installed provider is lost or mismatched. Set
it once before startup; never switch providers on a live service. Stop all
users before closing the provider. Only trusted local configuration can select
or register it. It is not a wire field or an authorization mechanism.

Startup runs known-answer and secure random/comparison preflight. The native
engine calls the selected provider for the actual transaction fingerprint,
all three Digest hashes, secure nonce/branch/tag generation, constant-time
Digest comparison, and outbound Digest headers, not just a benchmark helper.
No provider condition detail or raw credential is logged by the engine.
Native credential removal continues to use OPENSSL_cleanse. Accelerated
variants pass exact credential-derived inputs through resident Rexx objects
and immutable strings; these cannot be guaranteed to be zeroized. Disable
tracing/debug dumps in credential-bearing processes. Prefer native mode where
that additional resident secret lifetime is unacceptable.

An explicitly requested backend that disappears or fails returns a sanitized
crypto-unavailable event with no successful SIP response. Client-side digest
construction returns an empty header on failure (cannot authenticate).
Registration/BYE state changes occur after response construction. A failed
comparison does not consume the challenge; a later legitimate retry may work.
Counters expose successful operations only, not data, credentials or keys.
Provider crypto methods can execute across separate ooRexx activities; this
does not add same-server multi-threaded signalling support.

## Detached signing

The accelerator provides sign(data, privateSeedHex) and
verifySignature(data, signatureHex, publicKeyHex), using the shared estate
Crypto Ed25519 target, which invokes OpenSSL through Foreign Runtime. Signing
keys are supplied by a trusted caller, never wire data. Verification returns
1 for valid and 0 for invalid; provider failures raise. No key repository,
certificate authority, trust decision or SIP Identity/STIR/SHAKEN PASSporT
implementation is claimed. The latter needs its own standards profile,
PKI/key custody and policy qualification before launch; a detached Ed25519
signature is not a SIP Identity header.

## Gates

- qualification/run_autobuild.sh: existing core/wire/role/timer tests, all
  three crypto backends (known answers, binary input, token uniqueness smoke
  test, independent hashlib REGISTER peer, actual provider counters), missing
  and failed provider, six shared activities, real estate role/lease tests
  and outbound ooRexx dialog. Broad regression ceilings: 5ms/op hashes,
  comparisons and random; 10ms/op detached Ed25519, measured as mean wall time
  over 2000 or 200 calls respectively. Not a production load/SLA claim.
- qualification/run_java_interop.sh: all three backends, normal and four
  dropped responses, independent NIST JAIN-SIP peer in BSF4ooRexx.
- Legacy MD5 exists only for interoperability, not default. SHA-256 remains
  the preferred SIP Digest algorithm. No TLS/SRTP or live LDAP/provisioning
  deployment was exercised.

See qualification/DEV20.txt for executed evidence. No modification of the
shared Crypto or Foreign Runtime release directories is necessary.
