#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
struct __attribute__((packed)) head { uint8_t ver : 4, kind : 4; uint16_t len; uint32_t seq; }; static uint16_t be16(uint16_t x) { return (uint16_t)(x << 8 | x >> 8); } static size_t put(uint8_t *o, const struct head *h, const char *t) { struct head n = *h; n.len = be16(h->len); n.seq = __builtin_bswap32(h->seq); memcpy(o, &n, sizeof n); memcpy(o + sizeof n, t, h->len); return sizeof n + h->len; } static uint32_t get32(const uint8_t *p) { return (uint32_t)p[0] << 24 | p[1] << 16 | p[2] << 8 | p[3]; }
int main(void) { uint8_t b[32]; struct head h = {1, 2, 5, 0xCAFE01}; size_t n = put(b, &h, "hello"); for (size_t i = 0; i < n; i++) printf("%02x", b[i]); printf(" %zu %x\n", sizeof h, get32(b + 3)); const struct head *r = (const void *)b; printf("%d %d %d %.*s\n", r->ver, r->kind, be16(r->len), be16(r->len), (const char *)(r + 1)); return 0; }
