/* pase_vfloat.c - loops over arrays of float that clang -O2 turns into floating-point instructions of the vector unit.
 * For tests/test_vfloat.rex of oorexx_asm_machine.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * Build for the chip (the vector unit on, as zig's -mcpu=ppc64 has it):
 *   python3 -m ziglang cc -target powerpc64-linux-musl -mcpu=ppc64 -O2 -ffp-contract=off -s -static -o pase_vfloat pase_vfloat.c
 * The expected text is that of the same source on x86-64 (gcc -O2 -ffp-contract=off). */
#include <stdio.h>
#define N 64
static float a[N], b[N], c[N], d[N]; static int w[N];
int main(void) {
  int i; float s = 0, big = -1e30f, small = 1e30f; int over = 0; volatile int seed = 7;
  for (i = 0; i < N; i++) { a[i] = (float)(i * seed) * 0.25f - 20.0f; b[i] = (float)(N - i) * 1.5f; }
  for (i = 0; i < N; i++) c[i] = a[i] + b[i];
  for (i = 0; i < N; i++) d[i] = a[i] * b[i] - c[i];
  for (i = 0; i < N; i++) { if (d[i] > big) big = d[i]; if (d[i] < small) small = d[i]; }
  for (i = 0; i < N; i++) w[i] = (int)(d[i] * 0.5f);
  for (i = 0; i < N; i++) { s += c[i]; if (a[i] > b[i]) over++; }
  printf("sum %.3f, largest %.3f, smallest %.3f\n", (double)s, (double)big, (double)small);
  printf("whole numbers %d %d %d %d, %d above\n", w[0], w[1], w[N / 2], w[N - 1], over);
  for (i = 0; i < N; i++) a[i] = (float)w[i] / 8.0f;
  printf("back %.4f %.4f %.4f\n", (double)a[0], (double)a[5], (double)a[N - 1]);
  return 0;
}
