// umicrypto: native crypto for a job in a µMI, as an injected library (UmiProvision~library).
// Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 24 Dec 2026.  The cryptography is OpenSSL 3.5.4's own source, unchanged
// (vendor/openssl: SHA-2 and Ed25519); this file is the ooRexx side and the few services OpenSSL's Ed25519 asks of its library.
// Closed: no import, no operating system call, no entropy, no clock.  The same file runs in the native guest and on Linux.
#include "oorexxapi.h"
#include <stddef.h>
#include <stdint.h>
extern "C" {
#include <openssl/sha.h>
struct umi_mdctx;
int ossl_ed25519_sign(uint8_t *sig, const uint8_t *tbs, size_t n, const uint8_t pub[32], const uint8_t priv[32], uint8_t, uint8_t, uint8_t, const uint8_t *, size_t, void *, const char *);
int ossl_ed25519_verify(const uint8_t *tbs, size_t n, const uint8_t sig[64], const uint8_t pub[32], uint8_t, uint8_t, uint8_t, const uint8_t *, size_t, void *, const char *);
int ossl_ed25519_public_from_private(void *, uint8_t pub[32], const uint8_t priv[32], const char *);
void OPENSSL_cleanse(void *, size_t);
int CRYPTO_memcmp(const void *, const void *, size_t);
}
namespace {
struct Bytes { const uint8_t *p; size_t n; };
inline Bytes bytes(RexxCallContext *c, RexxStringObject s) { return { reinterpret_cast<const uint8_t *>(c->StringData(s)), c->StringLength(s) }; }
inline RexxObjectPtr raw(RexxCallContext *c, const uint8_t *p, size_t n) { return c->String(reinterpret_cast<const char *>(p), n); }
RexxObjectPtr hex(RexxCallContext *c, const uint8_t *p, size_t n) {
    char b[128]; const char *h = "0123456789abcdef";
    for (size_t i = 0; i < n; i++) { b[2*i] = h[p[i] >> 4]; b[2*i+1] = h[p[i] & 15]; }
    return c->String(b, 2*n);
}
RexxObjectPtr bad(RexxCallContext *c, const char *why) { c->RaiseException1(Rexx_Error_Incorrect_call_user_defined, c->String(why)); return NULLOBJECT; }
}
// UmiSha256(bytes) and UmiSha512(bytes): lower-case hexadecimal
RexxRoutine1(RexxObjectPtr, UmiSha256, RexxStringObject, data) { Bytes d = bytes(context, data); uint8_t o[32]; SHA256_CTX x; SHA256_Init(&x); SHA256_Update(&x, d.p, d.n); SHA256_Final(o, &x); return hex(context, o, 32); }
RexxRoutine1(RexxObjectPtr, UmiSha512, RexxStringObject, data) { Bytes d = bytes(context, data); uint8_t o[64]; SHA512_CTX x; SHA512_Init(&x); SHA512_Update(&x, d.p, d.n); SHA512_Final(o, &x); return hex(context, o, 64); }
// UmiHmacSha256(key, bytes): lower-case hexadecimal (RFC 2104 over OpenSSL's SHA-256)
RexxRoutine2(RexxObjectPtr, UmiHmacSha256, RexxStringObject, key, RexxStringObject, data) {
    Bytes k = bytes(context, key), d = bytes(context, data); uint8_t b[64], o[32]; SHA256_CTX x;
    for (int i = 0; i < 64; i++) b[i] = 0;
    if (k.n > 64) { SHA256_Init(&x); SHA256_Update(&x, k.p, k.n); SHA256_Final(b, &x); } else for (size_t i = 0; i < k.n; i++) b[i] = k.p[i];
    for (int i = 0; i < 64; i++) b[i] ^= 0x36;
    SHA256_Init(&x); SHA256_Update(&x, b, 64); SHA256_Update(&x, d.p, d.n); SHA256_Final(o, &x);
    for (int i = 0; i < 64; i++) b[i] ^= 0x36 ^ 0x5c;
    SHA256_Init(&x); SHA256_Update(&x, b, 64); SHA256_Update(&x, o, 32); SHA256_Final(o, &x);
    OPENSSL_cleanse(b, 64); OPENSSL_cleanse(&x, sizeof x);
    return hex(context, o, 32);
}
// UmiSame(a, b): 1 or 0; the time does not depend on where they differ
RexxRoutine2(RexxObjectPtr, UmiSame, RexxStringObject, a, RexxStringObject, b) { Bytes x = bytes(context, a), y = bytes(context, b); return context->Int32(x.n == y.n && CRYPTO_memcmp(x.p, y.p, x.n) == 0); }
// Ed25519 (RFC 8032): keys and signatures are raw bytes
RexxRoutine3(RexxObjectPtr, UmiEd25519Verify, RexxStringObject, pub, RexxStringObject, data, RexxStringObject, sig) {
    Bytes p = bytes(context, pub), d = bytes(context, data), s = bytes(context, sig);
    if (p.n != 32) return bad(context, "UmiEd25519Verify: the public key is not 32 bytes");
    if (s.n != 64) return context->Int32(0);
    return context->Int32(ossl_ed25519_verify(d.p, d.n, s.p, p.p, 0, 0, 0, nullptr, 0, nullptr, nullptr) == 1);
}
RexxRoutine1(RexxObjectPtr, UmiEd25519Public, RexxStringObject, seed) {
    Bytes k = bytes(context, seed); uint8_t o[32];
    if (k.n != 32) return bad(context, "UmiEd25519Public: the private key is not 32 bytes");
    if (ossl_ed25519_public_from_private(nullptr, o, k.p, nullptr) != 1) return bad(context, "UmiEd25519Public: failed");
    return raw(context, o, 32);
}
RexxRoutine2(RexxObjectPtr, UmiEd25519Sign, RexxStringObject, seed, RexxStringObject, data) {
    Bytes k = bytes(context, seed), d = bytes(context, data); uint8_t o[32], s[64];
    if (k.n != 32) return bad(context, "UmiEd25519Sign: the private key is not 32 bytes");
    if (ossl_ed25519_public_from_private(nullptr, o, k.p, nullptr) != 1 || ossl_ed25519_sign(s, d.p, d.n, o, k.p, 0, 0, 0, nullptr, 0, nullptr, nullptr) != 1) return bad(context, "UmiEd25519Sign: failed");
    return raw(context, s, 64);
}
RexxRoutine0(RexxObjectPtr, UmiCryptoVersion) { return context->String("umicrypto 0.1-dev1 OpenSSL 3.5.4"); }
RexxRoutineEntry umicrypto_routines[] = {
    REXX_TYPED_ROUTINE(UmiSha256, UmiSha256), REXX_TYPED_ROUTINE(UmiSha512, UmiSha512), REXX_TYPED_ROUTINE(UmiHmacSha256, UmiHmacSha256),
    REXX_TYPED_ROUTINE(UmiSame, UmiSame), REXX_TYPED_ROUTINE(UmiEd25519Verify, UmiEd25519Verify), REXX_TYPED_ROUTINE(UmiEd25519Public, UmiEd25519Public),
    REXX_TYPED_ROUTINE(UmiEd25519Sign, UmiEd25519Sign), REXX_TYPED_ROUTINE(UmiCryptoVersion, UmiCryptoVersion), REXX_LAST_ROUTINE() };
RexxPackageEntry umicrypto_package_entry = { STANDARD_PACKAGE_HEADER REXX_INTERPRETER_4_0_0, "umicrypto", "0.1", nullptr, nullptr, umicrypto_routines, nullptr };
extern "C" __attribute__((visibility("default"))) RexxPackageEntry *RexxGetPackage(void) { return &umicrypto_package_entry; }
