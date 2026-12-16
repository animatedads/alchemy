/* ga_native_umi.c -- rexxos_umi_ga dev2.1: the GA personality as a native process on the same ABI 2 bank files.
   Architecture: Tom Dyer.  Claude (Opus 5.5), 15 Dec 2026.
   The "native" column of the timing table: same ga_core.o, same umi_mail::parse (via ga_envelope_parse), same
   protocol (boot descriptor, readiness, run header with the sequence word last, ABI 1 response envelope, the
   diagnostics line at UP+0x800), the same ooRexx parent.  Only QEMU is absent.  DOWN is mapped read-only.
   usage: ga_native_umi DOWN UP        (serial-equivalent console on stdout)
          ga_native_umi --tsc-hz        (host TSC rate against CLOCK_MONOTONIC_RAW over 500 ms) */
#include "ga.h"
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

struct ga_invocation { uint32_t op, pad; uint64_t gen, inv, step, attempt, deadline_ms; const char *pkg; uint64_t pkg_n;
                       const char *entry; uint64_t entry_n; const char *job; uint64_t job_n; const char *keys;
                       uint64_t keys_n; uint64_t off, len; };
int ga_envelope_parse(const char *p, uint32_t n, uint64_t gen, uint64_t inv, uint64_t cap, struct ga_invocation *o);

static inline uint64_t stamp(void) { uint32_t lo, hi; __asm__ volatile("lfence; rdtsc" : "=a"(lo), "=d"(hi) :: "memory"); return ((uint64_t)hi << 32) | lo; }
static uint64_t ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC_RAW, &t); return (uint64_t)t.tv_sec * 1000000000ull + t.tv_nsec; }
static const char *const BUILTIN[7] = {   /* = src/ga_guest.asm fitness_table; tests/fitness_ids.rex checks both */
    "66951bc8b841435147a5ee5655d2c857b5531d196311348738deb2ac7c20dfc8", "16a9dbe9822d6b1c87810e411364f7582aa7776a11062589dee91f45be5ac16c",
    "3190bfb369ac522ddcf027546775169b870d660811911fbc30f863283a173a76", "ab6f2ca106e49260be13052a172c4e5637bdb7da02668a5cb1611982d99b568a",
    "8f7f193eede357c9199d9a70e0b05b4c2b8341a8a5fed64513a159d55e9c24e4", "0e652155388808de0cfa49cfcf63703d583849141440cabcfd413ef522cd4807",
    "7a366ae65181fb27ac4c7fd0d851bafd185d2ad756d3473302f642dd6691a6c6"};
static int eqn(const char *p, uint64_t n, const char *z) { return strlen(z) == n && !memcmp(p, z, n); }

int main(int argc, char **argv) {
    if (argc == 2 && !strcmp(argv[1], "--tsc-hz")) {
        uint64_t n0 = ns(), t0 = stamp();
        while (ns() - n0 < 500000000ull) { }
        uint64_t n1 = ns(), t1 = stamp();
        printf("%.0f\n", (double)(t1 - t0) * 1e9 / (double)(n1 - n0));
        return 0;
    }
    if (argc != 3) { fprintf(stderr, "usage: ga_native_umi DOWN UP | --tsc-hz\n"); return 2; }
    int fd = open(argv[1], O_RDONLY), fu = open(argv[2], O_RDWR);
    if (fd < 0 || fu < 0) { perror("open"); return 2; }
    const volatile uint8_t *down = mmap(0, 16u << 20, PROT_READ, MAP_SHARED, fd, 0);
    volatile uint8_t *up = mmap(0, 16u << 20, PROT_READ | PROT_WRITE, MAP_SHARED, fu, 0);
    if (down == MAP_FAILED || up == MAP_FAILED) { perror("mmap"); return 2; }
    setvbuf(stdout, 0, _IOLBF, 0);
    printf("GA rexxos_umi_ga 0.1-dev2.1 native process (Tom Dyer architecture; Claude, Opus 5.5, code): boot\n");
    const char *pre = "UMI ABI2 BOOT v=1 gen=";
    if (memcmp((const void *)down, pre, strlen(pre))) { printf("GA FAULT BOOT DESCRIPTOR\n"); return 1; }
    uint64_t gen = strtoull((const char *)down + strlen(pre), 0, 10);
    if (!gen) { printf("GA FAULT BOOT DESCRIPTOR\n"); return 1; }
    char ready[256];
    int rn = snprintf(ready, sizeof ready, "UMI ABI2 READY gen=%lu\npersonality=rexxos_umi_ga v=0.1-dev2.1 profile=scalar arena=25165824 host=native wait=sleep\n", (unsigned long)gen);
    memcpy((void *)up, ready, rn + 1);
    printf("GA READY gen=%lu\n", (unsigned long)gen);
    uint8_t *arena = aligned_alloc(64, GA_ARENA_BYTES);
    char env[4096], resp[4096], msg[256];
    for (uint64_t inv = 1;; inv++) {
        const volatile uint64_t *seq = (const volatile uint64_t *)(down + 0x1000);
        for (;;) { uint64_t v = *seq; if (v == inv) break; if (v != inv - 1) { printf("GA FAULT RUN SEQUENCE\n"); return 1; } { struct timespec ts = {0, 1000000}; nanosleep(&ts, 0); } }   /* the guest's 1 kHz halt, as a process */
        uint64_t t_seen = stamp();
        const volatile uint8_t *h = down + 0x1000;
        uint32_t len = *(const volatile uint32_t *)(h + 24);
        int bad = *(const volatile uint64_t *)(h + 8) != gen || *(const volatile uint64_t *)(h + 16) != inv || !len || len > 4096 ||
                  *(const volatile uint32_t *)(h + 28);
        for (int i = 32; i < 64; i++) if (h[i]) bad = 1;
        if (bad) { printf("GA FAULT RUN HEADER\n"); return 1; }
        memcpy(env, (const void *)(down + 0x2000), len);
        struct ga_invocation iv;
        const char *status = "REFUSED"; uint64_t out_len = 0, steps = 0, t_admit, t_done;
        volatile uint8_t *out = up + 0x200000;
        int gref = 0;
        if (!ga_envelope_parse(env, len, gen, inv, 0x800000, &iv)) { strcpy(msg, "GA REFUSED envelope (umi_mail::parse)"); gref = 1; }
        uint32_t fid = 0;
        while (gref == 0 && fid < 7 && iv.op == 1 && !eqn(iv.entry, iv.entry_n, ga_fitness_entry[fid])) fid++;
        if (gref) ;
        else if (iv.op != 1) { strcpy(msg, "GA REFUSED reason=20 UNSUPPORTED_IN_THIS_RELEASE detail=0 LOAD (external fitness modules are not in this release)"); gref = 1; }
        else if (fid == 7) { strcpy(msg, "GA REFUSED reason=8 INVALID_EXECUTABLE_MODULE detail=0 entry"); gref = 1; }
        else if (!eqn(iv.pkg, iv.pkg_n, BUILTIN[fid])) { strcpy(msg, "GA REFUSED reason=8 INVALID_EXECUTABLE_MODULE detail=1 pkg_sha256"); gref = 1; }
        if (gref) { t_admit = t_done = stamp(); memset((void *)out, 0, 0x800000); }
        else {
            struct ga_ctx c = {0};
            c.in = (const uint8_t *)(down + 0x200000 + iv.off); c.in_len = iv.len; c.arena = arena; c.arena_len = GA_ARENA_BYTES;
            c.out = (uint8_t *)out; c.out_cap = 0x800000; c.job = (const uint8_t *)iv.job; c.job_len = iv.job_n; c.fitness = fid;
            t_admit = stamp();
            int rc = ga_run(&c);
            t_done = stamp();
            if (rc == 0) {
                status = "OK"; out_len = c.out_len; steps = c.generations;
                snprintf(msg, sizeof msg, "GA COMPLETED termination=%u generations=%lu evaluations=%lu", c.termination,
                         (unsigned long)c.generations, (unsigned long)c.evaluations);
            } else snprintf(msg, sizeof msg, "GA REFUSED reason=%u %s detail=%u", c.reason, ga_reason_name[c.reason], c.detail);
        }
        int n = snprintf(resp, sizeof resp, "v=1\ngen=%lu\ninv=%lu\nstatus=%s\ncode=\nmsg=%s\nout_off=0\nout_len=%lu\nout_sha256=\nsteps=%lu\n",
                         (unsigned long)gen, (unsigned long)inv, status, msg, (unsigned long)out_len, (unsigned long)steps);
        memcpy((void *)(up + 0x2000), resp, n);
        volatile uint8_t *u = up + 0x1000;
        *(volatile uint32_t *)(u + 24) = (uint32_t)n; *(volatile uint32_t *)(u + 28) = 0;
        *(volatile uint64_t *)(u + 8) = gen; *(volatile uint64_t *)(u + 16) = inv;
        uint64_t t_pub = stamp();
        char d[256];
        int dn = snprintf(d, sizeof d, "GA TIMING inv=%lu seen=%lu admitted=%lu engine_done=%lu published=%lu clock=tsc\n", (unsigned long)inv,
                          (unsigned long)t_seen, (unsigned long)t_admit, (unsigned long)t_done, (unsigned long)t_pub);
        memcpy((void *)(up + 0x800), d, dn + 1);
        __atomic_thread_fence(__ATOMIC_RELEASE);
        *(volatile uint64_t *)u = inv;
        printf("GA RUN inv=%lu status=%s out_len=%lu generations=%lu\n", (unsigned long)inv, status, (unsigned long)out_len, (unsigned long)steps);
    }
}
