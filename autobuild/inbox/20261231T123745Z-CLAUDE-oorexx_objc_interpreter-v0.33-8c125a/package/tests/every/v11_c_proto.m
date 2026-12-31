#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
#define BEGIN static int st = 0; switch (st) { case 0:
#define YIELD(x) do { st = __LINE__; return x; case __LINE__:; } while (0)
#define END } st = 0; return -1
static int gen(void) { static int i; BEGIN; for (i = 0; i < 3; i++) {
 YIELD(i * 10);
 if (i == 1)
  YIELD(99);
 } END; }
int main(void) { int v; while ((v = gen()) >= 0) printf("%d ", v); printf("| "); while ((v = gen()) != -1) printf("%d ", v); printf("\n"); return 0; }
