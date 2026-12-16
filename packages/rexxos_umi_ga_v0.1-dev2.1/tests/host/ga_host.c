/* ga_host.c -- run one GA job on the host: the exact ga_core.o, or the reference model.  For the ooRexx harness.
   Architecture: Tom Dyer.  Tool: Claude (Opus 5.5), 15 Dec 2026.
   usage: ga_host IN.bin OUT.bin JOB [model|engine] [ENTRY]
   prints: rc reason detail out_len generations evaluations termination.  ENTRY names the built-in fitness (default
   GA.ONEMAX), as the µMI resolves it from the envelope.  dev2: Claude (Opus 5.5), 16 Dec 2026. */
#include "ga.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int argc, char **argv) {
    if (argc < 4) { fprintf(stderr, "usage: ga_host IN OUT JOB [model]\n"); return 2; }
    FILE *f = fopen(argv[1], "rb"); if (!f) { perror(argv[1]); return 2; }
    fseek(f, 0, SEEK_END); long n = ftell(f); fseek(f, 0, SEEK_SET);
    uint8_t *in = malloc(n ? n : 1); if (fread(in, 1, n, f) != (size_t)n) return 2; fclose(f);
    struct ga_ctx c = {0};
    c.in = in; c.in_len = (uint64_t)n; c.arena = aligned_alloc(64, GA_ARENA_BYTES); c.arena_len = GA_ARENA_BYTES;
    c.out = calloc(1, GA_OUT_BYTES); c.out_cap = GA_OUT_BYTES; c.job = (const uint8_t *)argv[3]; c.job_len = strlen(argv[3]);
    if (argc > 5) {
        uint32_t fid = 0;
        while (fid < 7 && strcmp(argv[5], ga_fitness_entry[fid])) fid++;
        if (fid == 7) { fprintf(stderr, "ga_host: %s is not a built-in fitness entry\n", argv[5]); return 2; }
        c.fitness = fid;
    }
    int rc = (argc > 4 && !strcmp(argv[4], "model")) ? ref_run(&c) : ga_run(&c);
    f = fopen(argv[2], "wb"); if (!f) { perror(argv[2]); return 2; }
    fwrite(c.out, 1, c.out_len, f); fclose(f);
    printf("%d %u %u %lu %lu %lu %u\n", rc, c.reason, c.detail, (unsigned long)c.out_len, (unsigned long)c.generations,
           (unsigned long)c.evaluations, c.termination);
    return 0;
}
