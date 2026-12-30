/* pase_host.c - what a host gives a started process: random bytes, the time, the user; and how abort() and system() end.
 * Built by "sh tests/witness/pase_libc.sh pase_host"; its bytes stand at the end of tests/test_host_gifts.rex.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <sys/random.h>
#include <sys/auxv.h>
int main(int argc, char **argv) {
  unsigned char b[8], *r = (unsigned char *)getauxval(AT_RANDOM); long n; struct timespec t;
  if (argc > 1 && !strcmp(argv[1], "abort")) { puts("before"); fflush(stdout); abort(); }
  if (argc > 1 && !strcmp(argv[1], "system")) { printf("system %d\n", system("echo hi")); return 0; }
  n = getrandom(b, 8, 0); clock_gettime(CLOCK_REALTIME, &t);
  printf("%ld %02x%02x%02x%02x%02x%02x%02x%02x %ld %ld uid %d pid %d start %02x%02x%02x%02x\n", n, b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7],
         (long)t.tv_sec, (long)t.tv_nsec, (int)getuid(), (int)getpid(), r[0], r[1], r[2], r[3]);
  n = getrandom(b, 4, 0); printf("%ld %02x%02x%02x%02x\n", n, b[0], b[1], b[2], b[3]);
  return 0;
}
