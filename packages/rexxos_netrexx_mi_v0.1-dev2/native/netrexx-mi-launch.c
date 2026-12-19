/* netrexx-mi-launch.c JAVA ARGS... -- the NetRexx MI's runner (GRID_MI_RUNNER_NETREXX): sets MALLOC_ARENA_MAX=1 (one malloc arena),
   then execs JAVA ARGS.  glibc gives each thread that mallocs its own arena, reserving up to 64 MB of address space
   each; under the grid's ulimit -v (MODE ... memory 512) a JVM's dozen threads exhaust the ceiling.  No JVM flag sets
   this, and under noshell env and sh are hidden (only the runner's own first word stays visible), so it is this.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026. */
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
int main(int argc, char **argv) {
  if (argc < 2) { fprintf(stderr, "usage: netrexx-mi-launch JAVA ARGS...\n"); return 2; }
  if (setenv("MALLOC_ARENA_MAX", "1", 1) != 0) { perror("netrexx-mi-launch: setenv"); return 2; }
  execv(argv[1], argv + 1);
  perror("netrexx-mi-launch: exec");
  return 127;
}
