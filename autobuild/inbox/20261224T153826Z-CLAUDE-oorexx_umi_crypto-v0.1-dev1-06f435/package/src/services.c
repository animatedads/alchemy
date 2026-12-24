/* The few services OpenSSL's curve25519.c and SHA-2 ask of the rest of the library and of the C library.  Architecture: Tom Dyer.
   Coding: Claude (Opus 5.6), 24 Dec 2026.  EVP here is one fixed thing: SHA-512. */
#include <stddef.h>
#include <stdint.h>
#include <openssl/sha.h>
#include <openssl/evp.h>
void *memcpy(void *d, const void *s, size_t n) { uint8_t *a = d; const uint8_t *b = s; while (n--) *a++ = *b++; return d; }
void *memmove(void *d, const void *s, size_t n) { uint8_t *a = d; const uint8_t *b = s; if (a <= b) while (n--) *a++ = *b++; else while (n--) a[n] = b[n]; return d; }
void *memset(void *d, int c, size_t n) { uint8_t *a = d; while (n--) *a++ = (uint8_t)c; return d; }
int memcmp(const void *x, const void *y, size_t n) { const uint8_t *a = x, *b = y; for (; n--; a++, b++) if (*a != *b) return *a - *b; return 0; }
void OPENSSL_cleanse(void *p, size_t n) { volatile uint8_t *a = p; while (n--) *a++ = 0; }
int CRYPTO_memcmp(const void *x, const void *y, size_t n) { const volatile uint8_t *a = x, *b = y; uint8_t r = 0; while (n--) r |= *a++ ^ *b++; return r; }
/* EVP_MD_CTX_new gives one of 16 contexts, taken and given back atomically: on Linux an ooRexx native routine runs outside the
   interpreter's kernel lock, so two threads can be in here at once.  Never NULL: OpenSSL's verify would call that "not valid". */
static struct { SHA512_CTX c; unsigned char used; } pool[16];
EVP_MD *EVP_MD_fetch(OSSL_LIB_CTX *c, const char *name, const char *q) { (void)c; (void)name; (void)q; return (EVP_MD *)pool; }
void EVP_MD_free(EVP_MD *m) { (void)m; }
EVP_MD_CTX *EVP_MD_CTX_new(void) { for (;;) { for (int i = 0; i < 16; i++) if (!__atomic_test_and_set(&pool[i].used, __ATOMIC_ACQUIRE)) return (EVP_MD_CTX *)&pool[i].c; __builtin_ia32_pause(); } }
void EVP_MD_CTX_free(EVP_MD_CTX *c) { if (!c) return; OPENSSL_cleanse(c, sizeof(SHA512_CTX)); for (int i = 0; i < 16; i++) if ((void *)c == (void *)&pool[i].c) __atomic_clear(&pool[i].used, __ATOMIC_RELEASE); }
int EVP_DigestInit_ex(EVP_MD_CTX *c, const EVP_MD *m, ENGINE *e) { (void)m; (void)e; return SHA512_Init((SHA512_CTX *)c); }
int EVP_DigestUpdate(EVP_MD_CTX *c, const void *d, size_t n) { return SHA512_Update((SHA512_CTX *)c, d, n); }
int EVP_DigestFinal_ex(EVP_MD_CTX *c, unsigned char *o, unsigned int *n) { if (n) *n = 64; return SHA512_Final(o, (SHA512_CTX *)c); }
int EVP_Digest(const void *d, size_t n, unsigned char *o, unsigned int *sz, const EVP_MD *m, ENGINE *e) { SHA512_CTX x; (void)m; (void)e; SHA512_Init(&x); SHA512_Update(&x, d, n); if (sz) *sz = 64; SHA512_Final(o, &x); OPENSSL_cleanse(&x, sizeof x); return 1; }
