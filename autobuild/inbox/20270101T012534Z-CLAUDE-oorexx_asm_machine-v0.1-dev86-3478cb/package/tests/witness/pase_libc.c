/* pase_libc.c - a C program with its library: printf, malloc, getenv, fopen, fgets, perror.
 * Built for Power with musl, linked statically, by tests/witness/pase_libc.sh; its bytes stand in tests/test_libc.rex.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int argc, char **argv) {
  char *p = malloc(100000); FILE *f; char line[200]; int i, n = 0;
  if (!p) return 9;
  memset(p, 'x', 100000);
  printf("hello from C, %d arguments, home %s\n", argc, getenv("HOME") ? getenv("HOME") : "(none)");
  for (i = 1; i < argc; i++) printf("  %s\n", argv[i]);
  if (argc > 1 && (f = fopen(argv[1], "r"))) { while (fgets(line, sizeof line, f)) n++; fclose(f); printf("%s has %d lines\n", argv[1], n); }
  else if (argc > 1) perror(argv[1]);
  free(p);
  return argc;
}
