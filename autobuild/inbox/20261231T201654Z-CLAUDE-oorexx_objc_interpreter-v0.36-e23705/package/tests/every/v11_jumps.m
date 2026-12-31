#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <setjmp.h>
static jmp_buf env; static void deep(int n) { if (n == 0) longjmp(env, 42); deep(n - 1); } int main(void) { volatile int tries = 0; int r = setjmp(env); printf("r %d\n", r); if (r == 0) { tries++; deep(5); puts("never"); } else if (tries < 3) { tries++; longjmp(env, tries); } printf("tries %d\n", tries); return 0; }
