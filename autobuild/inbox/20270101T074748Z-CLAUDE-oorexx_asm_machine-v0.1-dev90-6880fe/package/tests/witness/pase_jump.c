/* pase_jump.c - setjmp and longjmp of a C library, and lines read from the standard input one after another.
 * setjmp of musl for Power stores the vector registers v20 to v31 with STVX; longjmp loads them with LVX.
 * Built by "sh tests/witness/pase_libc.sh pase_jump"; the bytes stand at the end of tests/test_jump.rex.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
#include <setjmp.h>
#include <stdio.h>
#include <string.h>
static jmp_buf place;
static int depth(int n) { volatile int k = n; if (k == 0) longjmp(place, 7); return depth(k - 1) + k; }
int main(int argc, char **argv)
{
  volatile int tries = 0;
  setvbuf(stdout, 0, _IONBF, 0);         /* before anything is written: a question must be seen before its answer is read */
  int r = setjmp(place);
  if (r == 0) { tries++; printf("set\n"); depth(5); printf("never\n"); }
  printf("back with %d after %d\n", r, tries);
  r = setjmp(place);
  if (r == 0) longjmp(place, 3);          /* with no call between the two */
  printf("direct %d\n", r);
  if (argc > 1 && strcmp(argv[1], "ask") == 0) {
    char line[80]; int n = 0;
    printf("name? ");
    while (fgets(line, sizeof line, stdin)) {
      line[strcspn(line, "\n")] = 0; n++;
      if (strcmp(line, "end") == 0) break;
      printf("hello %s\nname? ", line);
    }
    printf("%d lines%s\n", n, feof(stdin) ? ", end of input" : "");
  }
  return 0;
}
