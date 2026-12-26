# Rexxmas library connector: OpenSSL digests 0.1

Architecture: Tom Dyer. Coding: Claude (Fable 5.2), 26 December 2026. Written by: Claude (Fable 5.2).
The connector core it stands on (package oorexx_rexxmas_connector v0.1, RexxmasConnector.cls) is by Luna / ChatGPT.

One implementation of the OpenSSL digests for the C, C++ and Objective-C interpreters. A program that is interpreted
calls `SHA256(data, length, out)`; the engine's adapter takes the call to this connector. Nothing of the program is
compiled and no OpenSSL is loaded.

## What is in src/RexxmasOpenSslConnector.cls

- `.OpenSslContract~digests` - the LibraryContract `openssl`, version 0.1. Functions SHA256, SHA512, MD5 in the
  one-shot form `unsigned char* F(const unsigned char* d, size_t n, unsigned char* md)`:
  `d` BYTES_IN with length `n`; `n` INT of 64 bits without sign; `md` BYTES_OUT of exactly 32, 64 or 16 bytes;
  the return value is `md`. Headers for c, c++ and objc: openssl/sha.h, openssl/md5.h, openssl/evp.h with the
  DIGEST_LENGTH macros.
- `.OpenSslModelledProvider~new` - kind MODELLED. The digest is done by oorexx_crypto. SHA-256 goes through the
  Foreign Runtime switch of oorexx_crypto where it can be installed; then the id of the provider is
  `oorexx_crypto+foreign-runtime-sha256`, else `oorexx_crypto`. SHA-512 and MD5 are pure ooRexx in oorexx_crypto v0.8.7.
- `.OpenSslConnector~modelled` - a LibraryConnector of the two.

## Use

    connector = .OpenSslConnector~modelled
    C++:     engine~addLibrary(.CppLibOpenSsl~new(connector))        (oorexx_rexxmas_cpp v38.2)
    replay:  .LibraryConnector~new(.OpenSslContract~digests, .RecordedProvider~new(connector~journal))

REXX_PATH needs: this package's src, oorexx_rexxmas_connector_v0.1/src, oorexx_crypto_v0.8.7/src and, for the
Foreign Runtime switch, oorexx_foreign_runtime_v0.22.6/rexx.

## Test

    sh run_tests.sh

tests/test_openssl_connector.rex, 23 checks: the published test vectors of the three digests (the real OpenSSL,
libcrypto 3, gives the same), all 256 byte values unchanged, the events, replay, and four calls that are refused.

## Not here

SHA1, SHA224, SHA384. The Init/Update/Final forms: they are stateful and the core v0.1 has no handles.
md == NULL. A NATIVE provider that calls libcrypto through the Foreign Runtime: the core v0.1 has no native loader.
