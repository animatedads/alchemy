#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
const char *f(int c) { switch (c) { case 'a' ... 'z': return "lower"; case 'A' ... 'Z': return "upper"; case '0' ... '9': return "digit"; default: return "other"; } }
int days(int m, int y) { switch (m) { case 2: { int l = y % 4 == 0; return 28 + l; } case 4: case 6: case 9: case 11: return 30; default: return 31; } }
void copy(char *to, const char *from, int n) { int k = (n + 3) / 4; switch (n % 4) { case 0: do { *to++ = *from++; case 3: *to++ = *from++; case 2: *to++ = *from++; case 1: *to++ = *from++; } while (--k > 0); } }
int main(void) { printf("%s %s %s %s\n", f('q'), f('Q'), f('4'), f('-')); printf("%d %d %d\n", days(2, 2024), days(4, 1), days(12, 1)); char b[12] = {0}; copy(b, "duff device", 11); puts(b); int n = 0; for (int i = 0; i < 6; i++) switch (i) { case 1: continue; case 4: n += 10; break; default: n++; } printf("%d\n", n); switch (3) { default: puts("d"); case 1: puts("1"); } long long big = 1LL << 40; switch (big) { case 1LL << 40: puts("big"); } return 0; }
