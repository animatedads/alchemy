/* pase_vector.c - loops that a compiler turns into vector instructions when the vector unit is on, and the C library's own
 * use of them (its start, memcpy, strlen, printf).  Built by "CPU=ppc64 O=-O2 sh tests/witness/pase_libc.sh pase_vector";
 * the bytes stand at the end of tests/test_vector.rex.  The same source built for x86-64 prints the same text.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
#include <stdio.h>
#include <string.h>
#include <stdint.h>
static uint8_t a[64], b[64], c[64];
static uint16_t h[32], g[32];
static uint32_t w[32], v[32], u[32];
static int32_t s[32];
int main(int argc, char **argv)
{
  int i; uint32_t sum = 0, x = 12345;
  for (i = 0; i < 64; i++) { x = x * 1103515245u + 12345u; a[i] = x >> 16; b[i] = (x >> 8) ^ i; }
  for (i = 0; i < 64; i++) c[i] = (uint8_t)(a[i] + b[i]);
  for (i = 0; i < 64; i++) sum += c[i];
  printf("bytes added %u\n", sum);
  for (i = 0; i < 64; i++) c[i] = a[i] > b[i] ? a[i] : b[i];
  sum = 0; for (i = 0; i < 64; i++) sum += c[i]; printf("maximum %u\n", sum);
  for (i = 0; i < 64; i++) c[i] = (a[i] & 0xf0) | (b[i] >> 4);
  sum = 0; for (i = 0; i < 64; i++) sum = sum * 31 + c[i]; printf("nibbles %u\n", sum);
  for (i = 0; i < 32; i++) { h[i] = a[i] * 257 + i; g[i] = b[i] + 1000 * i; }
  for (i = 0; i < 32; i++) h[i] = (uint16_t)(h[i] * g[i] + 7);
  sum = 0; for (i = 0; i < 32; i++) sum += h[i]; printf("halfwords multiplied %u\n", sum);
  for (i = 0; i < 32; i++) { w[i] = a[i] * 65537u + b[i]; v[i] = b[i] * 4099u + a[i] + i; s[i] = (int32_t)(w[i] - v[i]); }
  for (i = 0; i < 32; i++) u[i] = (w[i] << 3) ^ (v[i] >> 5) ^ (w[i] + v[i]);
  sum = 0; for (i = 0; i < 32; i++) sum ^= u[i] + i; printf("words %08x\n", sum);
  for (i = 0; i < 32; i++) s[i] = s[i] < 0 ? -s[i] : s[i] >> 2;
  sum = 0; for (i = 0; i < 32; i++) sum += (uint32_t)s[i]; printf("signed %u\n", sum);
  for (i = 0; i < 32; i++) u[i] = w[i] == v[(i * 7) % 32] ? 1 : w[i] > v[i] ? 2 : 3;
  sum = 0; for (i = 0; i < 32; i++) sum = sum * 4 + u[i]; printf("compared %08x\n", sum);
  memcpy(c + 3, a + 5, 50); memmove(c + 1, c, 60); memset(b + 7, 0x5a, 40);
  sum = 0; for (i = 0; i < 64; i++) sum = sum * 33 + c[i] + b[i]; printf("moved %08x\n", sum);
  printf("%d %s %5.2f %zu\n", argc, argc > 1 ? argv[1] : "-", 2.5 * argc, strlen(argc > 1 ? argv[1] : "seventeen letters."));
  return 0;
}
