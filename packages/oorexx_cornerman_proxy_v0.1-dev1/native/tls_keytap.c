/* tls_keytap.c - keeps the key log lines of one SSL_CTX in memory until they are taken.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 31 Dec 2026, lane cornerman-proxy.
   OpenSSL gives these lines only to a callback that stays registered. The Foreign Runtime
   v0.22.6 has callbacks for the length of one call, so this holds the lines instead.
   Nothing is written to a file. keytap_take wipes what it gave; so does freeing the CTX. */
#include <openssl/ssl.h>
#include <openssl/crypto.h>
#include <pthread.h>
#include <string.h>
#define ROOM 8192
typedef struct { pthread_mutex_t lock; size_t used; char text[ROOM]; } Tap;
static int slot = -1;
static pthread_once_t once = PTHREAD_ONCE_INIT;
static void tap_free(void *parent, void *ptr, CRYPTO_EX_DATA *ad, int idx, long argl, void *argp) {
    (void)parent; (void)ad; (void)idx; (void)argl; (void)argp;
    if (ptr) { Tap *t = ptr; pthread_mutex_destroy(&t->lock); OPENSSL_clear_free(t, sizeof *t); }
}
static void make_slot(void) { slot = SSL_CTX_get_ex_new_index(0, NULL, NULL, NULL, tap_free); }
static void on_line(const SSL *ssl, const char *line) {
    Tap *t = SSL_CTX_get_ex_data(SSL_get_SSL_CTX(ssl), slot);
    size_t n = strlen(line);
    if (!t) return;
    pthread_mutex_lock(&t->lock);
    if (t->used + n + 1 <= ROOM) { memcpy(t->text + t->used, line, n); t->text[t->used + n] = '\n'; t->used += n + 1; }
    pthread_mutex_unlock(&t->lock);
}
int keytap_install(SSL_CTX *ctx) {
    Tap *t;
    pthread_once(&once, make_slot);
    if (!ctx || slot < 0) return 0;
    if (SSL_CTX_get_ex_data(ctx, slot)) return 1;
    if (!(t = OPENSSL_zalloc(sizeof *t))) return 0;
    if (pthread_mutex_init(&t->lock, NULL)) { OPENSSL_free(t); return 0; }
    if (!SSL_CTX_set_ex_data(ctx, slot, t)) { pthread_mutex_destroy(&t->lock); OPENSSL_free(t); return 0; }
    SSL_CTX_set_keylog_callback(ctx, on_line);
    return 1;
}
/* bytes copied to out, 0 when there are none, -1 when out is too small or there is no tap */
int keytap_take(SSL_CTX *ctx, unsigned char *out, int room) {
    Tap *t; int n;
    if (!ctx || slot < 0 || !(t = SSL_CTX_get_ex_data(ctx, slot))) return -1;
    pthread_mutex_lock(&t->lock);
    n = (int)t->used;
    if (n > room) n = -1;
    else { memcpy(out, t->text, (size_t)n); OPENSSL_cleanse(t->text, t->used); t->used = 0; }
    pthread_mutex_unlock(&t->lock);
    return n;
}
