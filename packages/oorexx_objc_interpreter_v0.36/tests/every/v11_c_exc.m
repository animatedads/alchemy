#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <setjmp.h>
static jmp_buf *top; static const char *what;
#define TRY do { jmp_buf jb, *old = top; top = &jb; switch (setjmp(jb)) { case 0:
#define CATCH(n) break; case n:
#define ETRY break; } top = old; } while (0)
#define THROW(n, m) do { what = (m); longjmp(*top, (n)); } while (0)
static int parse(const char *s) { int v = 0; for (; *s; s++) { if (*s < '0' || *s > '9') THROW(2, "digit"); v = v * 10 + *s - '0'; } if (v > 99) THROW(3, "big"); return v; }
int main(void) { const char *in[] = {"12", "1x", "123", "7"}; for (volatile int i = 0; i < 4; i++) { TRY printf("%d\n", parse(in[i])); CATCH(2) printf("bad %s\n", what); CATCH(3) printf("too %s\n", what); ETRY; } return 0; }
