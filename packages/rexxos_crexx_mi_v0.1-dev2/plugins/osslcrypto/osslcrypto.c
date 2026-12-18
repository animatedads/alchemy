/*
 * osslcrypto.c -- the cREXX side of the estate's crypto, over OpenSSL, for the cREXX MI runner.
 * Only what an MI needs on its Queue Fabric link (queue.transport/2 over XTP, the QFXTP seal):
 *   ossl.hmacsha512hex(keyhex, message)  HMAC-SHA-512; key as hex (even length), message as bytes; lowercase hex
 *   ossl.chacha20(data, keyhex, noncehex) ChaCha20 as the estate's ChaCha20 class: 32-byte key, 12-byte nonce,
 *                                         block counter starting at 1 (RFC 8439 encryption); same call decrypts
 *   ossl.random(n)                        n bytes from the OpenSSL CSPRNG
 *   ossl.sha512hex(data)                  SHA-512 of bytes, lowercase hex
 * dev2, for the Queue Fabric journal (QueueHmacSha512RecordProtector, QueueEd25519CheckpointAuthority) and the
 * Storage Fabric:
 *   ossl.sha256hex(data)                  SHA-256 of bytes, lowercase hex (.SHA256~new(data)~digest)
 *   ossl.ed25519public(seedhex)           Ed25519 public key of a 32-byte seed, lowercase hex
 *                                         (.Ed25519~keypair(seedHex)["public"])
 *   ossl.ed25519sign(message, seedhex)    RFC 8032 Ed25519 signature, 128 lowercase hex (.Ed25519~sign)
 *   ossl.ed25519verify(message, sighex, publichex)  1 valid, 0 not (.Ed25519~verify); malformed hex is 0
 *   ossl.secureequals(a, b)               1 if equal, 0 if not, in time independent of where they differ
 *                                         (.CryptoUtils~secureEquals)
 * Matches oorexx_crypto v0.8.6 byte for byte; tests/osslcrypto_test.crexx checks the published vectors and
 * tests/cross/crypto2_oorexx.rex against tests/cross/crypto2_crexx.crexx compares with the ooRexx classes.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 17 Dec 2026; dev2 18 Dec 2026.
 */
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include <openssl/evp.h>
#include <openssl/hmac.h>
#include <openssl/rand.h>
#include <openssl/crypto.h>

#include "crexxpa.h"

RXPA_PLUGIN_PROCESS_REENTRANT

static int ossl_bytes(rxpa_attribute_value value, const unsigned char **data, size_t *length)
{
    const void *payload;
    *length = 0u;
    payload = GETNATIVEPAYLOAD(value, length, NULL, NULL);
    if (!payload && *length != 0u) return 0;
    *data = (const unsigned char *)payload;
    return 1;
}

static int hexval(char c)
{
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

/* hex text to bytes; returns the byte count, or -1 if not even-length hex or longer than cap */
static long from_hex(const char *hex, unsigned char *out, size_t cap)
{
    size_t n = strlen(hex), i;
    if (n % 2u) return -1;
    if (n / 2u > cap) return -1;
    for (i = 0; i < n / 2u; i++) {
        int h = hexval(hex[2 * i]), l = hexval(hex[2 * i + 1]);
        if (h < 0 || l < 0) return -1;
        out[i] = (unsigned char)(h * 16 + l);
    }
    return (long)(n / 2u);
}

static void to_hex(const unsigned char *in, size_t n, char *out)
{
    static const char digits[] = "0123456789abcdef";
    size_t i;
    for (i = 0; i < n; i++) { out[2 * i] = digits[in[i] >> 4]; out[2 * i + 1] = digits[in[i] & 15]; }
    out[2 * n] = '\0';
}

PROCEDURE(hmacsha512hex)
{
    const unsigned char *msg; size_t mlen; const char *keyhex;
    unsigned char key[1024], mac[64]; unsigned int maclen = 0; long klen; char hex[129];
    if (NUM_ARGS != 2) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "2 arguments expected")
    keyhex = GETSTRING(ARG0);
    if (!keyhex || !*keyhex) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "HMAC-SHA-512 key must not be empty")
    klen = from_hex(keyhex, key, sizeof key);
    if (klen < 0) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "HMAC-SHA-512 key must be hexadecimal of even length")
    if (!ossl_bytes(ARG1, &msg, &mlen)) RETURNSIGNAL(SIGNAL_FAILURE, "message bytes unavailable")
    if (!HMAC(EVP_sha512(), key, (int)klen, mlen ? msg : (const unsigned char *)"", mlen, mac, &maclen) || maclen != 64) {
        OPENSSL_cleanse(key, sizeof key);
        RETURNSIGNAL(SIGNAL_FAILURE, "OpenSSL HMAC-SHA-512 failed")
    }
    OPENSSL_cleanse(key, sizeof key);
    to_hex(mac, 64, hex);
    RETURNSTR(hex);
    RESETSIGNAL
}

PROCEDURE(sha512hex)
{
    const unsigned char *data; size_t n; unsigned char d[64]; unsigned int dl = 0; char hex[129];
    if (NUM_ARGS != 1) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "1 argument expected")
    if (!ossl_bytes(ARG0, &data, &n)) RETURNSIGNAL(SIGNAL_FAILURE, "data bytes unavailable")
    if (!EVP_Digest(n ? data : (const unsigned char *)"", n, d, &dl, EVP_sha512(), NULL) || dl != 64)
        RETURNSIGNAL(SIGNAL_FAILURE, "OpenSSL SHA-512 failed")
    to_hex(d, 64, hex);
    RETURNSTR(hex);
    RESETSIGNAL
}

PROCEDURE(chacha20)
{
    const unsigned char *data; size_t n; const char *keyhex, *noncehex;
    unsigned char key[32], iv[16], *out; long kl, nl; int outl = 0, finl = 0; EVP_CIPHER_CTX *ctx;
    if (NUM_ARGS != 3) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "3 arguments expected")
    if (!ossl_bytes(ARG0, &data, &n)) RETURNSIGNAL(SIGNAL_FAILURE, "data bytes unavailable")
    keyhex = GETSTRING(ARG1); noncehex = GETSTRING(ARG2);
    kl = from_hex(keyhex ? keyhex : "", key, sizeof key);
    if (kl != 32) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "ChaCha20 key must be 64 hex digits")
    iv[0] = 1; iv[1] = 0; iv[2] = 0; iv[3] = 0;          /* block counter 1, little-endian, as the estate's class */
    nl = from_hex(noncehex ? noncehex : "", iv + 4, 12);
    if (nl != 12) { OPENSSL_cleanse(key, sizeof key); RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "ChaCha20 nonce must be 24 hex digits") }
    out = (unsigned char *)OPENSSL_malloc(n ? n : 1);
    ctx = EVP_CIPHER_CTX_new();
    if (!out || !ctx || EVP_EncryptInit_ex(ctx, EVP_chacha20(), NULL, key, iv) != 1 ||
        (n && EVP_EncryptUpdate(ctx, out, &outl, data, (int)n) != 1) ||
        EVP_EncryptFinal_ex(ctx, out + outl, &finl) != 1 || (size_t)(outl + finl) != n) {
        if (ctx) EVP_CIPHER_CTX_free(ctx);
        if (out) OPENSSL_free(out);
        OPENSSL_cleanse(key, sizeof key);
        RETURNSIGNAL(SIGNAL_FAILURE, "OpenSSL ChaCha20 failed")
    }
    EVP_CIPHER_CTX_free(ctx);
    OPENSSL_cleanse(key, sizeof key);
    if (SETNATIVEPAYLOAD(RETURN, out, n, NULL, 0u) != 0) { OPENSSL_free(out); RETURNSIGNAL(SIGNAL_FAILURE, "result allocation failed") }
    OPENSSL_free(out);
    RESETSIGNAL
}

PROCEDURE(randombytes)
{
    long n; unsigned char *b;
    if (NUM_ARGS != 1) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "1 argument expected")
    n = (long)GETINT(ARG0);
    if (n < 1 || n > 65536) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "random: 1 to 65536 bytes")
    b = (unsigned char *)OPENSSL_malloc((size_t)n);
    if (!b) RETURNSIGNAL(SIGNAL_FAILURE, "random: allocation failed")
    if (RAND_bytes(b, (int)n) != 1) { OPENSSL_free(b); RETURNSIGNAL(SIGNAL_FAILURE, "OpenSSL RAND_bytes failed") }
    if (SETNATIVEPAYLOAD(RETURN, b, (size_t)n, NULL, 0u) != 0) { OPENSSL_free(b); RETURNSIGNAL(SIGNAL_FAILURE, "result allocation failed") }
    OPENSSL_free(b);
    RESETSIGNAL
}

PROCEDURE(sha256hex)
{
    const unsigned char *data; size_t n; unsigned char d[32]; unsigned int dl = 0; char hex[65];
    if (NUM_ARGS != 1) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "1 argument expected")
    if (!ossl_bytes(ARG0, &data, &n)) RETURNSIGNAL(SIGNAL_FAILURE, "data bytes unavailable")
    if (!EVP_Digest(n ? data : (const unsigned char *)"", n, d, &dl, EVP_sha256(), NULL) || dl != 32)
        RETURNSIGNAL(SIGNAL_FAILURE, "OpenSSL SHA-256 failed")
    to_hex(d, 32, hex);
    RETURNSTR(hex);
    RESETSIGNAL
}

/* an Ed25519 private key from a 64-hex-digit seed, or NULL */
static EVP_PKEY *ed25519_private(const char *seedhex)
{
    unsigned char seed[32]; EVP_PKEY *k;
    if (!seedhex || from_hex(seedhex, seed, sizeof seed) != 32 || strlen(seedhex) != 64) return NULL;
    k = EVP_PKEY_new_raw_private_key(EVP_PKEY_ED25519, NULL, seed, sizeof seed);
    OPENSSL_cleanse(seed, sizeof seed);
    return k;
}

PROCEDURE(ed25519public)
{
    EVP_PKEY *k; unsigned char pub[32]; size_t pl = sizeof pub; char hex[65];
    if (NUM_ARGS != 1) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "1 argument expected")
    k = ed25519_private(GETSTRING(ARG0));
    if (!k) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "Ed25519 seed must be 32 bytes / 64 hex digits")
    if (EVP_PKEY_get_raw_public_key(k, pub, &pl) != 1 || pl != 32) { EVP_PKEY_free(k); RETURNSIGNAL(SIGNAL_FAILURE, "OpenSSL Ed25519 public key failed") }
    EVP_PKEY_free(k);
    to_hex(pub, 32, hex);
    RETURNSTR(hex);
    RESETSIGNAL
}

PROCEDURE(ed25519sign)
{
    const unsigned char *msg; size_t mlen; EVP_PKEY *k; EVP_MD_CTX *ctx; unsigned char sig[64]; size_t sl = sizeof sig;
    char hex[129]; int ok;
    if (NUM_ARGS != 2) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "2 arguments expected")
    if (!ossl_bytes(ARG0, &msg, &mlen)) RETURNSIGNAL(SIGNAL_FAILURE, "message bytes unavailable")
    k = ed25519_private(GETSTRING(ARG1));
    if (!k) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "Ed25519 seed must be 32 bytes / 64 hex digits")
    ctx = EVP_MD_CTX_new();
    ok = ctx && EVP_DigestSignInit(ctx, NULL, NULL, NULL, k) == 1 &&
         EVP_DigestSign(ctx, sig, &sl, mlen ? msg : (const unsigned char *)"", mlen) == 1 && sl == 64;
    if (ctx) EVP_MD_CTX_free(ctx);
    EVP_PKEY_free(k);
    if (!ok) RETURNSIGNAL(SIGNAL_FAILURE, "OpenSSL Ed25519 sign failed")
    to_hex(sig, 64, hex);
    RETURNSTR(hex);
    RESETSIGNAL
}

PROCEDURE(ed25519verify)
{
    const unsigned char *msg; size_t mlen; const char *sighex, *pubhex; unsigned char sig[64], pub[32];
    EVP_PKEY *k; EVP_MD_CTX *ctx; int ok;
    if (NUM_ARGS != 3) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "3 arguments expected")
    if (!ossl_bytes(ARG0, &msg, &mlen)) RETURNSIGNAL(SIGNAL_FAILURE, "message bytes unavailable")
    sighex = GETSTRING(ARG1); pubhex = GETSTRING(ARG2);
    /* as .Ed25519~verify: a signature or key that is not exactly the right hex is simply not valid */
    if (!sighex || !pubhex || strlen(sighex) != 128 || strlen(pubhex) != 64 ||
        from_hex(sighex, sig, sizeof sig) != 64 || from_hex(pubhex, pub, sizeof pub) != 32) { RETURNINT(0); RESETSIGNAL return; }
    k = EVP_PKEY_new_raw_public_key(EVP_PKEY_ED25519, NULL, pub, sizeof pub);
    if (!k) { RETURNINT(0); RESETSIGNAL return; }
    ctx = EVP_MD_CTX_new();
    ok = ctx && EVP_DigestVerifyInit(ctx, NULL, NULL, NULL, k) == 1 &&
         EVP_DigestVerify(ctx, sig, sizeof sig, mlen ? msg : (const unsigned char *)"", mlen) == 1;
    if (ctx) EVP_MD_CTX_free(ctx);
    EVP_PKEY_free(k);
    RETURNINT(ok ? 1 : 0);
    RESETSIGNAL
}

PROCEDURE(secureequals)
{
    const char *a, *b; size_t al, bl;
    if (NUM_ARGS != 2) RETURNSIGNAL(SIGNAL_INVALID_ARGUMENTS, "2 arguments expected")
    a = GETSTRING(ARG0); b = GETSTRING(ARG1);
    if (!a) a = "";
    if (!b) b = "";
    al = strlen(a); bl = strlen(b);
    /* as .CryptoUtils~secureEquals: different lengths are unequal; equal lengths compared in constant time */
    if (al != bl) { RETURNINT(0); RESETSIGNAL return; }
    RETURNINT(CRYPTO_memcmp(a, b, al) == 0 ? 1 : 0);
    RESETSIGNAL
}

LOADFUNCS
ADDPROC(hmacsha512hex, "ossl.hmacsha512hex", "b", ".string", "keyhex = .string,message = .binary");
ADDPROC(sha512hex, "ossl.sha512hex", "b", ".string", "data = .binary");
ADDPROC(chacha20, "ossl.chacha20", "b", ".binary", "data = .binary,keyhex = .string,noncehex = .string");
ADDPROC(randombytes, "ossl.random", "b", ".binary", "n = .int");
ADDPROC(sha256hex, "ossl.sha256hex", "b", ".string", "data = .binary");
ADDPROC(ed25519public, "ossl.ed25519public", "b", ".string", "seedhex = .string");
ADDPROC(ed25519sign, "ossl.ed25519sign", "b", ".string", "message = .binary,seedhex = .string");
ADDPROC(ed25519verify, "ossl.ed25519verify", "b", ".int", "message = .binary,sighex = .string,publichex = .string");
ADDPROC(secureequals, "ossl.secureequals", "b", ".int", "a = .string,b = .string");
ENDLOADFUNCS
