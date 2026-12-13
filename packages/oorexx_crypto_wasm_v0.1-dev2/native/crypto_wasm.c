/*
 * crypto_wasm.c: the ooRexx Crypto operations as one WebAssembly module.
 *
 * Copyright Tom Dyer, Rasen Falcon, Alchemy project, 2026.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
 *
 * Each exported cw_* function serves one Runtime Reference operation of
 * oorexx_crypto, with the same arithmetic and padding as the desktop
 * Foreign Runtime provider (src/CryptoForeignRuntimeProvider.cls), so that
 * every deterministic answer is byte-identical.  The five compatibility
 * operations come from native/crypto_compat.c, compiled unchanged.
 *
 * Calling convention (the JavaScript loader does the copying):
 *   inputs  are (pointer, length) pairs in this module's memory;
 *   outputs are written to a caller buffer; functions return 1 for success,
 *   0 for failure (and cw_ed25519_verify: 1 valid, 0 invalid, -1 error).
 * Text results (decimal integers) are NUL-terminated in the output buffer.
 *
 * Host imports: only WASI random_get and clock_time_get (through the small
 * freestanding libc), so in a browser randomness comes from
 * crypto.getRandomValues.
 */
#include <openssl/evp.h>
#include <openssl/bn.h>
#include <openssl/crypto.h>
#include <openssl/rand.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define EXPORT(name) __attribute__((export_name(#name)))

EXPORT(cw_alloc) void *cw_alloc(uint32_t n) { return malloc(n ? n : 1); }
EXPORT(cw_free) void cw_free(void *p) { free(p); }

/* ---- digests and MACs ------------------------------------------------- */

static int digest(const char *name, const void *in, uint32_t len, unsigned char *out, unsigned int want) {
    unsigned int got = 0;
    EVP_MD *md = EVP_MD_fetch(NULL, name, NULL);
    if (!md) return 0;
    int ok = EVP_Digest(in, len, out, &got, md, NULL) == 1 && got == want;
    EVP_MD_free(md);
    return ok;
}

EXPORT(cw_sha256) int cw_sha256(const void *in, uint32_t len, unsigned char *out32) {
    return digest("SHA256", in, len, out32, 32);
}

EXPORT(cw_sha512) int cw_sha512(const void *in, uint32_t len, unsigned char *out64) {
    return digest("SHA512", in, len, out64, 64);
}

EXPORT(cw_hmac_sha512) int cw_hmac_sha512(const void *key, uint32_t klen, const void *msg, uint32_t mlen, unsigned char *out64) {
    size_t outLen = 64;
    if (!EVP_Q_mac(NULL, "HMAC", NULL, "SHA512", NULL, key, klen, msg, mlen, out64, 64, &outLen)) return 0;
    return outLen == 64;
}

/* SIPHASH: 2 compression / 4 finalisation rounds, 16-byte tag, never truncated. */
EXPORT(cw_siphash128) int cw_siphash128(const void *key16, const void *msg, uint32_t mlen, unsigned char *out16) {
    size_t outLen = 0;
    if (!EVP_Q_mac(NULL, "SIPHASH", NULL, NULL, NULL, key16, 16, msg, mlen, out16, 16, &outLen)) return 0;
    return outLen == 16;
}

/* ChaCha20 with the desktop IV: 32-bit counter 1, then the 12-byte nonce. */
EXPORT(cw_chacha20) int cw_chacha20(const void *key32, const void *nonce12, const void *in, uint32_t len, unsigned char *out) {
    unsigned char iv[16] = {1, 0, 0, 0};
    unsigned char final[16];
    int outLen = 0, finalLen = 0, ok = 0;
    memcpy(iv + 4, nonce12, 12);
    EVP_CIPHER_CTX *ctx = EVP_CIPHER_CTX_new();
    EVP_CIPHER *cipher = EVP_CIPHER_fetch(NULL, "ChaCha20", NULL);
    if (ctx && cipher
        && EVP_EncryptInit_ex(ctx, cipher, NULL, key32, iv) == 1
        && EVP_EncryptUpdate(ctx, out, &outLen, in, (int)len) == 1
        && EVP_EncryptFinal_ex(ctx, final, &finalLen) == 1)
        ok = (uint32_t)outLen == len && finalLen == 0;
    EVP_CIPHER_free(cipher);
    EVP_CIPHER_CTX_free(ctx);
    return ok;
}

/* ---- incremental SHA-256 (crypto.sha256.stream.open/1) -------------- */

EXPORT(cw_sha256_open) EVP_MD_CTX *cw_sha256_open(void) {
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    EVP_MD *md = EVP_MD_fetch(NULL, "SHA256", NULL);
    int ok = ctx && md && EVP_DigestInit_ex(ctx, md, NULL) == 1;
    EVP_MD_free(md);
    if (!ok) { EVP_MD_CTX_free(ctx); return NULL; }
    return ctx;
}

EXPORT(cw_sha256_update) int cw_sha256_update(EVP_MD_CTX *ctx, const void *in, uint32_t len) {
    return ctx && EVP_DigestUpdate(ctx, in, len) == 1;
}

/* Non-destructive: finalises a copy, so updates may continue. */
EXPORT(cw_sha256_digest) int cw_sha256_digest(EVP_MD_CTX *ctx, unsigned char *out32) {
    unsigned int got = 0;
    EVP_MD_CTX *snap = EVP_MD_CTX_new();
    int ok = snap && ctx && EVP_MD_CTX_copy_ex(snap, ctx) == 1
             && EVP_DigestFinal_ex(snap, out32, &got) == 1 && got == 32;
    EVP_MD_CTX_free(snap);
    return ok;
}

EXPORT(cw_sha256_close) void cw_sha256_close(EVP_MD_CTX *ctx) { EVP_MD_CTX_free(ctx); }

/* ---- Ed25519 ---------------------------------------------------------- */

EXPORT(cw_ed25519_public) int cw_ed25519_public(const void *seed32, unsigned char *pub32) {
    size_t n = 32;
    EVP_PKEY *k = EVP_PKEY_new_raw_private_key_ex(NULL, "ED25519", NULL, seed32, 32);
    int ok = k && EVP_PKEY_get_raw_public_key(k, pub32, &n) == 1 && n == 32;
    EVP_PKEY_free(k);
    return ok;
}

/* crypto.ed25519.keypair/1 in one call: public key (32) then SHA-512 of the
 * seed (64), from which the Rexx side forms the clamped scalar as desktop does. */
EXPORT(cw_ed25519_keypair) int cw_ed25519_keypair(const void *seed32, unsigned char *out96) {
    return cw_ed25519_public(seed32, out96) && cw_sha512(seed32, 32, out96 + 32);
}

EXPORT(cw_ed25519_sign) int cw_ed25519_sign(const void *seed32, const void *msg, uint32_t mlen, unsigned char *sig64) {
    size_t n = 64;
    EVP_PKEY *k = EVP_PKEY_new_raw_private_key_ex(NULL, "ED25519", NULL, seed32, 32);
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    int ok = k && ctx && EVP_DigestSignInit_ex(ctx, NULL, NULL, NULL, NULL, k, NULL) == 1
             && EVP_DigestSign(ctx, sig64, &n, msg, mlen) == 1 && n == 64;
    EVP_MD_CTX_free(ctx);
    EVP_PKEY_free(k);
    return ok;
}

EXPORT(cw_ed25519_verify) int cw_ed25519_verify(const void *pub32, const void *sig64, const void *msg, uint32_t mlen) {
    EVP_PKEY *k = EVP_PKEY_new_raw_public_key_ex(NULL, "ED25519", NULL, pub32, 32);
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    int rc = -1;
    if (k && ctx && EVP_DigestVerifyInit_ex(ctx, NULL, NULL, NULL, NULL, k, NULL) == 1) {
        int v = EVP_DigestVerify(ctx, sig64, 64, msg, mlen);
        rc = v == 1 ? 1 : (v == 0 ? 0 : -1);
    }
    EVP_MD_CTX_free(ctx);
    EVP_PKEY_free(k);
    return rc;
}

/* ---- RSA arithmetic, as the desktop provider does it ------------------ */

#define TEXT_CAP 8192

static BIGNUM *dec(const char *s) {
    BIGNUM *b = NULL;
    if (!s || !*s || !BN_dec2bn(&b, s)) { BN_free(b); return NULL; }
    return b;
}

static int put_dec(char **cursor, char *end, const BIGNUM *b, int last) {
    char *t = BN_bn2dec(b);
    if (!t) return 0;
    size_t n = strlen(t);
    if (*cursor + n + 2 > end) { OPENSSL_free(t); return 0; }
    memcpy(*cursor, t, n); *cursor += n;
    *(*cursor)++ = last ? 0 : '|';
    OPENSSL_free(t);
    return 1;
}

/* out: "n|e|d|phi" in decimal. */
static int keypair_from(BIGNUM *p, BIGNUM *q, BIGNUM *e, char *out) {
    BN_CTX *ctx = BN_CTX_new();
    BIGNUM *n = BN_new(), *phi = BN_new(), *pm = BN_new(), *qm = BN_new(), *d = BN_new();
    int ok = 0;
    char *c = out, *end = out + TEXT_CAP;
    if (ctx && n && phi && pm && qm && d
        && BN_mul(n, p, q, ctx) == 1 && BN_copy(pm, p) && BN_copy(qm, q)
        && BN_sub_word(pm, 1) == 1 && BN_sub_word(qm, 1) == 1
        && BN_mul(phi, pm, qm, ctx) == 1 && BN_mod_inverse(d, e, phi, ctx))
        ok = put_dec(&c, end, n, 0) && put_dec(&c, end, e, 0) && put_dec(&c, end, d, 0) && put_dec(&c, end, phi, 1);
    BN_free(n); BN_free(phi); BN_free(pm); BN_free(qm); BN_free(d); BN_CTX_free(ctx);
    return ok;
}

EXPORT(cw_rsa_keypair) int cw_rsa_keypair(const char *p, const char *q, const char *e, char *out) {
    BIGNUM *P = dec(p), *Q = dec(q), *E = dec(e);
    int ok = P && Q && E && keypair_from(P, Q, E, out);
    BN_free(P); BN_free(Q); BN_free(E);
    return ok;
}

EXPORT(cw_rsa_generate) int cw_rsa_generate(const char *e, char *out) {
    BIGNUM *E = dec(e), *P = BN_new(), *Q = BN_new();
    int ok = 0;
    if (E && P && Q)
        for (int tries = 1; tries <= 64 && !ok; tries++) {
            if (BN_generate_prime_ex(P, 1024, 0, NULL, NULL, NULL) != 1) break;
            if (BN_generate_prime_ex(Q, 1024, 0, NULL, NULL, NULL) != 1) break;
            if (BN_cmp(P, Q) == 0) continue;
            ok = keypair_from(P, Q, E, out);
        }
    BN_free(E); BN_free(P); BN_free(Q);
    return ok;
}

static int modexp_dec(const BIGNUM *b, BIGNUM *e, const BIGNUM *m, char *out) {
    BN_CTX *ctx = BN_CTX_new();
    BIGNUM *r = BN_new();
    char *c = out;
    int ok = ctx && r;
    if (ok) { BN_set_flags(e, BN_FLG_CONSTTIME); ok = BN_mod_exp_mont_consttime(r, b, e, m, ctx, NULL) == 1; }
    if (ok) ok = put_dec(&c, out + TEXT_CAP, r, 1);
    BN_free(r); BN_CTX_free(ctx);
    return ok;
}

/* crypto.rsa.sign/1 and crypto.rsa.verify/1: base^exponent mod n. */
EXPORT(cw_rsa_modexp) int cw_rsa_modexp(const char *base, const char *exponent, const char *modulus, char *out) {
    BIGNUM *B = dec(base), *E = dec(exponent), *M = dec(modulus);
    int ok = B && E && M && modexp_dec(B, E, M, out);
    BN_free(B); BN_free(E); BN_free(M);
    return ok;
}

static int block_bytes(const BIGNUM *n) {
    int bits = BN_num_bits(n);
    if (bits <= 0) return 0;
    int hexDigits = (bits + 3) / 4;
    return (hexDigits - 1) / 2;
}

/* Desktop padding: plaintext then padLen copies of the byte padLen. */
EXPORT(cw_rsa_encrypt) int cw_rsa_encrypt(const void *plain, uint32_t plen, const char *e, const char *n, char *out) {
    BIGNUM *E = dec(e), *N = dec(n), *M = NULL;
    int ok = 0, bb;
    unsigned char *padded = NULL;
    if (E && N && (bb = block_bytes(N)) > 0 && plen < (uint32_t)bb) {
        int padLen = bb - (int)plen;
        padded = malloc((size_t)bb);
        if (padded) {
            memcpy(padded, plain, plen);
            memset(padded + plen, padLen, (size_t)padLen);
            M = BN_bin2bn(padded, bb, NULL);
            ok = M && modexp_dec(M, E, N, out);
        }
    }
    free(padded); BN_free(E); BN_free(N); BN_free(M);
    return ok;
}

/* out: the unpadded plaintext as lower-case hex, NUL-terminated. */
EXPORT(cw_rsa_decrypt) int cw_rsa_decrypt(const char *c, const char *d, const char *n, char *out) {
    BIGNUM *C = dec(c), *D = dec(d), *N = dec(n), *M = BN_new();
    BN_CTX *ctx = BN_CTX_new();
    unsigned char *raw = NULL;
    int ok = 0, bb;
    if (C && D && N && M && ctx && (bb = block_bytes(N)) > 0) {
        BN_set_flags(D, BN_FLG_CONSTTIME);
        raw = malloc((size_t)bb);
        if (raw && BN_mod_exp_mont_consttime(M, C, D, N, ctx, NULL) == 1 && BN_bn2binpad(M, raw, bb) == bb) {
            int len = bb, padLen = raw[bb - 1];
            if (padLen >= 1 && padLen <= len) len -= padLen;
            if (2 * len + 1 <= TEXT_CAP) {
                static const char hx[] = "0123456789abcdef";
                for (int i = 0; i < len; i++) { out[2 * i] = hx[raw[i] >> 4]; out[2 * i + 1] = hx[raw[i] & 15]; }
                out[2 * len] = 0;
                ok = 1;
            }
        }
    }
    free(raw); BN_free(C); BN_free(D); BN_free(N); BN_free(M); BN_CTX_free(ctx);
    return ok;
}

/* Identifies the module and the library inside it. */
EXPORT(cw_version) const char *cw_version(void) { return OpenSSL_version(OPENSSL_VERSION); }

/* Hex text (either case) decoded in place: buf[0 .. len/2).  The loader copies
 * a hex string in with TextEncoder.encodeInto, which is native, then calls
 * this; it is the transport while the runtime's .js~bytes loses 00 bytes. */
EXPORT(cw_unhex) int cw_unhex(unsigned char *buf, uint32_t len) {
    if (len & 1) return 0;
    for (uint32_t i = 0, j = 0; j < len; i++, j += 2) {
        int v[2];
        for (int k = 0; k < 2; k++) {
            unsigned c = buf[j + k];
            if (c >= '0' && c <= '9') v[k] = (int)(c - '0');
            else if (c >= 'a' && c <= 'f') v[k] = (int)(c - 'a' + 10);
            else if (c >= 'A' && c <= 'F') v[k] = (int)(c - 'A' + 10);
            else return 0;
        }
        buf[i] = (unsigned char)((v[0] << 4) | v[1]);
    }
    return 1;
}
