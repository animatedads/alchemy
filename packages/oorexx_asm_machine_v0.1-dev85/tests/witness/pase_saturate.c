/* pase_saturate.c - the vector instructions that saturate, asked for by name (altivec.h), for tests/test_vector.rex (dev72).
 * Build: CPU=ppc64 O=-O2 sh tests/witness/pase_libc.sh pase_saturate     The text to compare with is in the test; it was made on
 * x86-64 by a program that does the same with plain C (clamps), so it does not come from this chip.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
#include <stdio.h>
#include <stdint.h>
#include <altivec.h>
#define AL __attribute__((aligned(16)))
static uint8_t a[64] AL, b[64] AL, r[64] AL; static int16_t p[64] AL, q[64] AL, s[64] AL; static int32_t w[32] AL, x[32] AL, y[32] AL;
int main(int argc, char **argv) {
  unsigned seed = 12345 + argc; int i;
  for (i = 0; i < 64; i++) { seed = seed * 1103515245u + 12345u; a[i] = seed >> 16; seed = seed * 1103515245u + 12345u; b[i] = seed >> 16;
    seed = seed * 1103515245u + 12345u; p[i] = seed >> 12; seed = seed * 1103515245u + 12345u; q[i] = seed >> 12; }
  for (i = 0; i < 32; i++) { seed = seed * 1103515245u + 12345u; w[i] = seed << 3; seed = seed * 1103515245u + 12345u; x[i] = seed << 2; }
  for (i = 0; i < 64; i += 16) vec_st(vec_adds(vec_ld(i, a), vec_ld(i, b)), i, r);
  unsigned long t = 0; for (i = 0; i < 64; i++) t = t * 31 + r[i]; printf("adds u8 %lu\n", t);
  for (i = 0; i < 64; i += 16) vec_st(vec_subs(vec_ld(i, a), vec_ld(i, b)), i, r);
  t = 0; for (i = 0; i < 64; i++) t = t * 31 + r[i]; printf("subs u8 %lu\n", t);
  for (i = 0; i < 64; i += 8) vec_st(vec_adds(vec_ld(2 * i, p), vec_ld(2 * i, q)), 2 * i, s);
  t = 0; for (i = 0; i < 64; i++) t = t * 31 + (uint16_t) s[i]; printf("adds s16 %lu\n", t);
  for (i = 0; i < 64; i += 8) vec_st(vec_mradds(vec_ld(2 * i, p), vec_ld(2 * i, q), vec_ld(2 * i, s)), 2 * i, s);
  t = 0; for (i = 0; i < 64; i++) t = t * 31 + (uint16_t) s[i]; printf("mradds %lu\n", t);
  for (i = 0; i < 32; i += 4) vec_st(vec_subs(vec_ld(4 * i, w), vec_ld(4 * i, x)), 4 * i, y);
  t = 0; for (i = 0; i < 32; i++) t = t * 31 + (uint32_t) y[i]; printf("subs s32 %lu\n", t);
  for (i = 0; i < 64; i += 32) vec_st((vector unsigned char) vec_packsu(vec_ld(i, p), vec_ld(i + 16, p)), i / 2, r);
  t = 0; for (i = 0; i < 32; i++) t = t * 31 + r[i]; printf("packsu %lu\n", t);
  for (i = 0; i < 64; i += 32) vec_st((vector signed char) vec_packs(vec_ld(i, p), vec_ld(i + 16, p)), i / 2, (signed char *) r);
  t = 0; for (i = 0; i < 32; i++) t = t * 31 + r[i]; printf("packs %lu\n", t);
  vector signed int z = vec_splat_s32(0);
  for (i = 0; i < 32; i += 4) z = vec_sums(vec_ld(4 * i, w), z);
  vec_st(z, 0, y); printf("sums %d\n", y[3]);
  vector signed int m = vec_msums(vec_ld(0, p), vec_ld(0, q), vec_splat_s32(5)); vec_st(m, 0, y); printf("msums %d %d %d %d\n", y[0], y[1], y[2], y[3]);
  vector unsigned int u4 = vec_sum4s(vec_ld(0, a), vec_splat_u32(3)); vec_st((vector signed int) u4, 0, y); printf("sum4s %d %d\n", y[0], y[3]);
  return 0;
}
