/* ga_test.c -- rexxos_umi_ga dev1 hosted qualification (spec section 19, stages 1-3 as far as dev1 reaches).
   Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Tests: Claude (Opus 5.5), 15 Dec 2026.
   Links the exact ga_core.o that goes into the guest.  Why C here: the assembler's SysV entry points are called
   directly, and the oracle is an independent C model (ga_ref.c).  The parent-side QEMU qualification is ooRexx. */
#include "ga.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int pass, fail;
#define CHECK(ok, ...) do { if (ok) pass++; else { fail++; printf("FAIL "); printf(__VA_ARGS__); printf("\n"); } } while (0)
static void section(const char *s) { printf("== %s\n", s); }

/* ---------- job building ---------- */
struct job { uint8_t cfg[256]; int with_pop; uint8_t *pop; uint64_t poplen; uint8_t *blob; uint64_t len; };
static void w32(uint8_t *p, uint32_t v) { memcpy(p, &v, 4); }
static void w64(uint8_t *p, uint64_t v) { memcpy(p, &v, 8); }
static void w16(uint8_t *p, uint16_t v) { memcpy(p, &v, 2); }
static uint64_t r64(const uint8_t *p) { uint64_t v; memcpy(&v, p, 8); return v; }
static uint32_t r32(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }
static const char *JOB = "J1.GA.ONEMAX";

static void cfg_default(uint8_t *c, uint32_t P, uint32_t L) {
    memset(c, 0, 256);
    memcpy(c, "GACF", 4); w16(c + 4, 1); w16(c + 6, 256); w64(c + 8, 7);
    memcpy(c + 0x10, JOB, strlen(JOB));
    w32(c + 0x50, P); w32(c + 0x54, 1); w32(c + 0x58, L); w32(c + 0x5C, 1); w32(c + 0x60, 1);
    w32(c + 0x64, 1); w32(c + 0x68, 3); w32(c + 0x6C, 1); w32(c + 0x70, 1); w32(c + 0x74, 2);
    w32(c + 0x78, 0x80000000u / L); w32(c + 0x7C, 0x66666666u);
    w64(c + 0x80, 50); w64(c + 0x90, 12345); w32(c + 0x98, 1); w64(c + 0xA8, GA_ARENA_BYTES);
    w32(c + 0xB0, 1); w32(c + 0xB4, 1); w32(c + 0xC0, 1); w32(c + 0xC8, 1);
}
static void job_build(struct job *j) {
    uint64_t n = 1 + (j->with_pop ? 1 : 0), dir = 16 + 24 * n, off = dir;
    j->len = dir + 256 + (j->with_pop ? j->poplen : 0);
    j->blob = realloc(j->blob, j->len); memset(j->blob, 0, j->len);
    memcpy(j->blob, "GADR", 4); w16(j->blob + 4, 1); w16(j->blob + 6, (uint16_t)n); w64(j->blob + 8, j->len);
    w32(j->blob + 16, 1); w64(j->blob + 24, off); w64(j->blob + 32, 256);
    memcpy(j->blob + off, j->cfg, 256); off += 256;
    if (j->with_pop) { w32(j->blob + 40, 2); w64(j->blob + 48, off); w64(j->blob + 56, j->poplen); memcpy(j->blob + off, j->pop, j->poplen); }
}
static void pop_build(struct job *j, uint32_t P, uint32_t L, uint64_t seed) {
    uint64_t W = (L + 63) / 64, G = 8 * W, s[4];
    j->poplen = 64 + P * (16 + G); j->pop = realloc(j->pop, j->poplen); memset(j->pop, 0, j->poplen);
    memcpy(j->pop, "GAPO", 4); w16(j->pop + 4, 1); w16(j->pop + 6, 64); w32(j->pop + 8, 1); w32(j->pop + 12, L);
    w32(j->pop + 16, P); w32(j->pop + 20, (uint32_t)G); w32(j->pop + 24, 1);
    ga_rng_seed(s, seed);
    for (uint32_t i = 0; i < P; i++) {
        uint8_t *rec = j->pop + 64 + i * (16 + G);
        w64(rec, 1000 + 3 * (uint64_t)i);
        for (uint64_t w = 0; w < W; w++) { uint64_t v = ga_rng_next(s); if (w == W - 1 && L % 64) v &= (1ull << (L % 64)) - 1; w64(rec + 16 + 8 * w, v); }
    }
    j->with_pop = 1;
}

/* ---------- running both implementations ---------- */
static uint8_t *arena, *outA, *outB;
struct outcome { int rc; uint32_t reason, detail, term; uint64_t len, gens, evals; };
static struct outcome run_one(int (*fn)(struct ga_ctx *), const uint8_t *in, uint64_t len, uint8_t *out, const char *job) {
    struct ga_ctx c = {0};
    c.in = in; c.in_len = len; c.arena = arena; c.arena_len = GA_ARENA_BYTES; c.out = out; c.out_cap = GA_OUT_BYTES;
    c.job = (const uint8_t *)job; c.job_len = strlen(job);
    memset(out, 0xA5, GA_OUT_BYTES);
    struct outcome o = { fn(&c), c.reason, c.detail, c.termination, c.out_len, c.generations, c.evaluations };
    return o;
}
static int out_clear(const uint8_t *o) { for (uint64_t i = 0; i < GA_OUT_BYTES; i++) if (o[i]) return 0; return 1; }
static int same(struct outcome a, struct outcome b) {
    return a.rc == b.rc && a.reason == b.reason && a.detail == b.detail && a.term == b.term && a.len == b.len &&
           a.gens == b.gens && a.evals == b.evals && !memcmp(outA, outB, a.len);
}
/* run engine and model on the same input; compare everything.  Returns the engine's outcome. */
static struct outcome diff(const uint8_t *in, uint64_t len, const char *job, const char *what) {
    struct outcome a = run_one(ga_run, in, len, outA, job), b = run_one(ref_run, in, len, outB, job);
    CHECK(same(a, b), "%s: engine rc=%d reason=%u detail=%u len=%lu gens=%lu | model rc=%d reason=%u detail=%u len=%lu gens=%lu",
          what, a.rc, a.reason, a.detail, (unsigned long)a.len, (unsigned long)a.gens, b.rc, b.reason, b.detail,
          (unsigned long)b.len, (unsigned long)b.gens);
    if (a.rc) CHECK(out_clear(outA), "%s: a refused job left output behind", what);
    else CHECK(a.len <= GA_OUT_BYTES, "%s: output length", what);
    return a;
}

/* ---------- reference xoshiro256** for the known-answer test (Vigna) ---------- */
static uint64_t rl(uint64_t x, int k) { return (x << k) | (x >> (64 - k)); }
static uint64_t vx_next(uint64_t s[4]) {
    uint64_t r = rl(s[1] * 5, 7) * 9, t = s[1] << 17;
    s[2] ^= s[0]; s[3] ^= s[1]; s[1] ^= s[2]; s[0] ^= s[3]; s[2] ^= t; s[3] = rl(s[3], 45); return r;
}

static uint64_t lcg = 88172645463325252ull;
static uint64_t rnd(void) { lcg ^= lcg << 13; lcg ^= lcg >> 7; lcg ^= lcg << 17; return lcg; }
static uint64_t rn(uint64_t n) { return rnd() % n; }

int main(void) {
    arena = aligned_alloc(64, GA_ARENA_BYTES); outA = malloc(GA_OUT_BYTES); outB = malloc(GA_OUT_BYTES);
    printf("engine: %s\n", ga_module_version);

    section("stage 1: random generator known answers");
    {
        uint64_t s[4]; ga_rng_seed(s, 0);
        CHECK(s[0] == 0xe220a8397b1dcdafull, "splitmix64(0) first output %016lx", (unsigned long)s[0]);
        int ok = 1;
        for (int seed = 0; seed < 200; seed++) {
            uint64_t a[4], b[4]; ga_rng_seed(a, (uint64_t)seed * 0x9e3779b9u); memcpy(b, a, 32);
            for (int i = 0; i < 1000; i++) if (ga_rng_next(a) != vx_next(b)) ok = 0;
        }
        CHECK(ok, "xoshiro256** = the published reference, 200 seeds x 1000 outputs");
        /* fixed known answer: xoshiro256** from the state {1, 2, 3, 4} */
        uint64_t k[4] = {1, 2, 3, 4};
        CHECK(ga_rng_next(k) == 11520 && ga_rng_next(k) == 0 && ga_rng_next(k) == 1509978240ull,
              "xoshiro256** {1,2,3,4} -> 11520, 0, 1509978240");
        int okU = 1, okC = 1;
        uint64_t a[4], b[4]; ga_rng_seed(a, 99); memcpy(b, a, 32);
        for (int i = 0; i < 20000; i++) {
            uint64_t n = 1 + rn(i % 3 ? 1000 : ~0ull >> 1);
            uint64_t t = (0 - n) % n, r, x = ga_rng_uniform(a, n);
            do r = vx_next(b); while (r < t);
            if (x != r % n || x >= n) okU = 0;
            uint32_t q = (uint32_t)rn(0x80000001u);
            if (ga_rng_chance(a, q) != (int)((vx_next(b) >> 33) < q)) okC = 0;
        }
        CHECK(okU, "uniform(n): rejection sampling as specified, always < n (20000 draws)");
        CHECK(okC, "chance(q): (next >> 33) < q (20000 draws)");
        uint64_t z[4]; ga_rng_seed(z, 5); int never = 1, always = 1;
        for (int i = 0; i < 5000; i++) { if (ga_rng_chance(z, 0)) never = 0; if (!ga_rng_chance(z, 0x80000000u)) always = 0; }
        CHECK(never && always, "chance(0) never, chance(2^31) always");
    }

    section("stage 1: operators");
    {
        int okE = 1, okU = 1, okM0 = 1, okM1 = 1, okP = 1;
        uint64_t s[4]; ga_rng_seed(s, 3);
        for (int t = 0; t < 3000; t++) {
            uint64_t L = 1 + rn(400), W = (L + 63) / 64, lm = L % 64 ? (1ull << (L % 64)) - 1 : ~0ull;
            uint64_t a[8], b[8], c1[8], c2[8], g[8];
            for (uint64_t w = 0; w < W; w++) { a[w] = rnd(); b[w] = rnd(); }
            a[W - 1] &= lm; b[W - 1] &= lm;
            uint64_t p = rn(L + 1), q = rn(L + 1); if (p > q) { uint64_t x = p; p = q; q = x; }
            ga_exchange(a, b, c1, c2, W, p, q);
            for (uint64_t i = 0; i < L; i++) {
                int ab = (a[i / 64] >> (i % 64)) & 1, bb = (b[i / 64] >> (i % 64)) & 1;
                int x = (c1[i / 64] >> (i % 64)) & 1, y = (c2[i / 64] >> (i % 64)) & 1, in = i >= p && i < q;
                if (x != (in ? bb : ab) || y != (in ? ab : bb)) okE = 0;
            }
            if (c1[W - 1] & ~lm || c2[W - 1] & ~lm) okE = 0;
            ga_cross_uniform(s, a, b, c1, c2, W, lm);
            for (uint64_t w = 0; w < W; w++) if ((c1[w] ^ c2[w]) != (a[w] ^ b[w]) || (c1[w] & c2[w]) != (a[w] & b[w])) okU = 0;
            if (c1[W - 1] & ~lm || c2[W - 1] & ~lm) okU = 0;
            memcpy(g, a, 8 * W); ga_mutate_bits(s, g, 0, L);
            if (memcmp(g, a, 8 * W)) okM0 = 0;
            ga_mutate_bits(s, g, 0x80000000u, L);
            for (uint64_t w = 0; w < W; w++) if (g[w] != ((~a[w]) & (w == W - 1 ? lm : ~0ull))) okM1 = 0;
            int64_t pc = 0; for (uint64_t w = 0; w < W; w++) pc += __builtin_popcountll(a[w]);
            if (ga_onemax(a, W) != pc) okP = 0;
        }
        CHECK(okE, "exchange [p,q): every child bit from the right parent, padding zero (3000 cases)");
        CHECK(okU, "uniform crossover conserves bits: c1^c2 = a^b, c1&c2 = a&b, padding zero");
        CHECK(okM0, "bit inversion at rate 0 changes nothing");
        CHECK(okM1, "bit inversion at rate 1 inverts exactly the L genome bits");
        CHECK(okP, "OneMax (SWAR) = popcount");
        CHECK(ga_required_arena(~0ull >> 1, 1 << 20) == ~0ull, "arena requirement: checked arithmetic reports overflow");
    }

    section("stage 1: a OneMax job, engine against the independent model");
    struct job j = {0};
    cfg_default(j.cfg, 100, 256); job_build(&j);
    struct outcome o = diff(j.blob, j.len, JOB, "default OneMax job");
    CHECK(o.rc == 0 && o.gens == 50 && o.evals == 100 + 50 * 98 && o.term == 1, "completed: 50 generations, %lu evaluations",
          (unsigned long)o.evals);
    CHECK(!memcmp(outA, "GADR", 4) && r64(outA + 8) == o.len && r32(outA + 16) == 0x106 && r32(outA + 40) == 0x101 &&
          r32(outA + 64) == 0x102, "output directory: STATUS, RESULT, STATISTICS, total = output length");
    {
        uint64_t so = r64(outA + 72);
        CHECK(r32(outA + so + 12) == 51, "51 statistics records (generation 0 and every generation)");
        int mono = 1; int64_t prev = -1;
        for (uint32_t i = 0; i < 51; i++) { int64_t best = (int64_t)r64(outA + so + 32 + 48 * i + 16); if (best < prev) mono = 0; prev = best; }
        CHECK(mono, "with 2 elites the best fitness never falls");
    }

    section("stage 1: exact deterministic replay");
    {
        struct outcome a = run_one(ga_run, j.blob, j.len, outA, JOB);
        uint8_t *keep = malloc(a.len); memcpy(keep, outA, a.len);
        struct outcome b = run_one(ga_run, j.blob, j.len, outA, JOB);
        CHECK(a.len == b.len && !memcmp(keep, outA, a.len), "same seed: byte-identical output");
        w64(j.cfg + 0x90, 12346); job_build(&j);
        struct outcome c2 = run_one(ga_run, j.blob, j.len, outA, JOB);
        CHECK(c2.len != a.len || memcmp(keep, outA, a.len), "different seed: different output");
        w64(j.cfg + 0x90, 12345); job_build(&j);
        free(keep);
    }

    section("stage 1: population codec round trip and genome bounds");
    {
        struct job p = {0};
        cfg_default(p.cfg, 37, 130); w32(p.cfg + 0xC4, 1); w64(p.cfg + 0x80, 0); pop_build(&p, 37, 130, 77); job_build(&p);
        struct outcome r = diff(p.blob, p.len, JOB, "supplied population, 0 generations");
        uint64_t po = r64(outA + 96), G = 24; int ok = r.rc == 0 && r32(outA + 88) == 0x104;
        for (uint32_t i = 0; ok && i < 37; i++) {
            const uint8_t *in = p.pop + 64 + i * (16 + G), *ou = outA + po + 64 + i * (16 + G);
            int64_t f = 0; for (int w = 0; w < 3; w++) f += __builtin_popcountll(r64(in + 16 + 8 * w));
            if (r64(in) != r64(ou) || memcmp(in + 16, ou + 16, G) || (int64_t)r64(ou + 8) != f) ok = 0;
        }
        CHECK(ok, "population in = population out: ids and genomes exact, fitness evaluated");
        CHECK(r64(outA + r64(outA + 24) + 40) == 1000 + 3 * 36 + 1, "next candidate id follows the supplied ids");
        /* the output population fed back in */
        uint8_t *back = malloc(r64(outA + 104)); memcpy(back, outA + po, r64(outA + 104));
        memcpy(p.pop, back, p.poplen); job_build(&p); free(back);
        diff(p.blob, p.len, JOB, "output population accepted as input");
        CHECK(run_one(ga_run, p.blob, p.len, outA, JOB).rc == 0, "the codec's own output is valid input");
        /* padding bits */
        pop_build(&p, 37, 130, 77); p.pop[64 + 5 * (16 + G) + 16 + 16] |= 0x80; job_build(&p);
        struct outcome b = diff(p.blob, p.len, JOB, "padding bit set");
        CHECK(b.reason == 4 && b.detail == 64 + 5 * (16 + G), "a padding bit set is INVALID_GENOME_REPRESENTATION at its record");
        pop_build(&p, 37, 130, 77); w64(p.pop + 64 + 9 * (16 + G), 1000 + 3 * 8); job_build(&p);
        b = diff(p.blob, p.len, JOB, "duplicate id");
        CHECK(b.reason == 4 && b.detail == 64 + 9 * (16 + G), "ids not strictly increasing are refused at the record");
        free(p.pop); free(p.blob);
    }

    section("stage 3: refusals (each against the model too; none leaves output)");
    {
        struct { const char *what; int off, size; uint64_t val; uint32_t reason, detail; } cases[] = {
            {"protocol version 3", 4, 2, 3, 1, 4},
            {"protocol version 0", 4, 2, 0, 1, 4},
            {"descriptor length 255", 6, 2, 255, 3, 6},
            {"job identity differs", 0x10, 1, 'X', 3, 0x10},
            {"population 1", 0x50, 4, 1, 3, 0x50},
            {"population 2^24+1", 0x50, 4, 16777217, 5, 0x50},
            {"genome type 2 (dev2)", 0x54, 4, 2, 20, 0x54},
            {"genome type 9", 0x54, 4, 9, 4, 0x54},
            {"genome length 0", 0x58, 4, 0, 3, 0x58},
            {"two objectives (dev8)", 0x5C, 4, 2, 20, 0x5C},
            {"direction bit 1", 0x60, 4, 3, 3, 0x60},
            {"selection 4", 0x64, 4, 4, 3, 0x64},
            {"tournament size 1", 0x68, 4, 1, 3, 0x68},
            {"tournament size 101 > P", 0x68, 4, 101, 3, 0x68},
            {"crossover 0", 0x6C, 4, 0, 3, 0x6C},
            {"mutation 2", 0x70, 4, 2, 3, 0x70},
            {"elites = P", 0x74, 4, 100, 3, 0x74},
            {"mutation rate > 1", 0x78, 4, 0x80000001u, 3, 0x78},
            {"crossover rate > 1", 0x7C, 4, 0xFFFFFFFFu, 3, 0x7C},
            {"policy: target only", 0xB4, 4, 4, 3, 0xB4},
            {"policy bit 3", 0xB4, 4, 9, 3, 0xB4},
            {"random mode 0", 0x98, 4, 0, 3, 0x98},
            {"checkpoint interval (dev3)", 0x9C, 4, 5, 20, 0x9C},
            {"migration interval (dev6)", 0xA0, 4, 1, 20, 0xA0},
            {"memory limit 0", 0xA8, 8, 0, 3, 0xA8},
            {"memory limit too small (needs 14784)", 0xA8, 8, 10000, 6, 0xA8},
            {"memory limit exactly enough", 0xA8, 8, 14784, 0, 0},
            {"no scalar profile permitted", 0xB0, 4, 4, 7, 0xB0},
            {"instruction set bit 4", 0xB0, 4, 17, 3, 0xB0},
            {"fitness type double (dev2)", 0xC0, 4, 2, 20, 0xC0},
            {"output flag bit 1", 0xC4, 4, 2, 3, 0xC4},
            {"reserved byte 0xF0", 0xF0, 1, 1, 3, 0xF0},
            {"generation limit set, policy bit clear", 0xB4, 4, 2, 3, 0x80},
        };
        for (size_t i = 0; i < sizeof cases / sizeof *cases; i++) {
            struct job k = {0}; cfg_default(k.cfg, 100, 256);
            if (cases[i].size == 1) k.cfg[cases[i].off] = (uint8_t)cases[i].val;
            else if (cases[i].size == 2) w16(k.cfg + cases[i].off, (uint16_t)cases[i].val);
            else if (cases[i].size == 4) w32(k.cfg + cases[i].off, (uint32_t)cases[i].val);
            else w64(k.cfg + cases[i].off, cases[i].val);
            job_build(&k);
            struct outcome r = diff(k.blob, k.len, JOB, cases[i].what);
            CHECK(r.reason == cases[i].reason && r.detail == cases[i].detail, "%s: expected %s detail 0x%x, got %s detail 0x%x",
                  cases[i].what, ga_reason_name[cases[i].reason], cases[i].detail, ga_reason_name[r.reason], r.detail);
            free(k.blob);
        }
        /* directory refusals */
        struct job k = {0}; cfg_default(k.cfg, 100, 256); job_build(&k);
        uint8_t *b = malloc(k.len + 64);
        memcpy(b, k.blob, k.len); b[0] = 'X'; struct outcome r = diff(b, k.len, JOB, "bad directory magic");
        CHECK(r.reason == 18 && r.detail == 0, "directory magic");
        memcpy(b, k.blob, k.len); w64(b + 8, k.len + 1); r = diff(b, k.len, JOB, "directory total");
        CHECK(r.reason == 18 && r.detail == 8, "directory total must equal args_len");
        memcpy(b, k.blob, k.len); w32(b + 16, 9); r = diff(b, k.len, JOB, "unknown slot id");
        CHECK(r.reason == 18 && r.detail == 16, "unknown slot id");
        memcpy(b, k.blob, k.len); w32(b + 16, 3); r = diff(b, k.len, JOB, "fitness slot");
        CHECK(r.reason == 20 && r.detail == 3, "GA.FITNESS is a dev2 slot: UNSUPPORTED_IN_THIS_RELEASE");
        memcpy(b, k.blob, k.len); w32(b + 16, 2); r = diff(b, k.len, JOB, "config missing");
        CHECK(r.reason == 2 && r.detail == 1, "GA.CONFIG missing: MISSING_REQUIRED_SLOT");
        memcpy(b, k.blob, k.len); w64(b + 32, 300); r = diff(b, k.len, JOB, "config range past the blob");
        CHECK(r.reason == 18 && r.detail == 16, "slot range outside the input");
        memcpy(b, k.blob, k.len); w64(b + 24, 36); r = diff(b, k.len, JOB, "misaligned slot");
        CHECK(r.reason == 18 && r.detail == 16, "misaligned slot offset");
        r = diff(k.blob, 15, JOB, "input shorter than a directory");
        CHECK(r.reason == 18, "input shorter than a directory");
        r = diff(k.blob, k.len, "J2", "wrong job");
        CHECK(r.reason == 3 && r.detail == 0x10, "envelope job differs from the configuration's");
        /* overlap: two entries over the same bytes */
        memcpy(b, k.blob, k.len); struct job p = {0}; cfg_default(p.cfg, 100, 256); pop_build(&p, 100, 256, 1); job_build(&p);
        uint8_t *bp = malloc(p.len); memcpy(bp, p.blob, p.len); w64(bp + 48, r64(bp + 24)); r = diff(bp, p.len, JOB, "overlap");
        CHECK(r.reason == 18 && r.detail == 40, "overlapping slots");
        free(bp); free(p.blob); free(p.pop);
        /* arena: P and L both large */
        cfg_default(k.cfg, 16777216, 16777216); w32(k.cfg + 0x78, 1); job_build(&k);
        r = diff(k.blob, k.len, JOB, "2^24 x 2^24 bits");
        CHECK(r.reason == 6 && r.detail == 0xA8, "2^24 candidates of 2^24 bits: ARENA_EXHAUSTION, not truncation");
        /* output capacity: statistics for 2^40 generations */
        cfg_default(k.cfg, 100, 256); w64(k.cfg + 0x80, 1ull << 40); job_build(&k);
        r = diff(k.blob, k.len, JOB, "statistics capacity");
        CHECK(r.reason == 19, "a statistics record every generation for 2^40 generations: OUTPUT_CAPACITY_EXCEEDED");
        free(b); free(k.blob);
    }

    section("stage 1: differential, 1500 random valid jobs");
    {
        int completed = 0;
        for (int t = 0; t < 1500; t++) {
            struct job k = {0};
            uint32_t P = 2 + (uint32_t)rn(t % 10 ? 60 : 400), L = 1 + (uint32_t)rn(t % 7 ? 140 : 700);
            cfg_default(k.cfg, P, L);
            uint32_t sel = 1 + (uint32_t)rn(3); w32(k.cfg + 0x64, sel);
            w32(k.cfg + 0x68, sel == 1 ? 2 + (uint32_t)rn(P - 1 < 63 ? P - 1 : 63) : 0);
            w32(k.cfg + 0x6C, L < 2 ? 2 + (uint32_t)rn(2) : 1 + (uint32_t)rn(3));
            w32(k.cfg + 0x74, (uint32_t)rn(P));
            uint32_t rates[] = {0, 1, 0x80000000u, 0x40000000u, (uint32_t)rn(0x80000001u), 0x80000000u / L};
            w32(k.cfg + 0x78, rates[rn(6)]); w32(k.cfg + 0x7C, rates[rn(6)]);
            w32(k.cfg + 0x60, (uint32_t)rn(2));
            uint32_t pol = 1 + (uint32_t)rn(7); if (!(pol & 3)) pol |= 1; w32(k.cfg + 0xB4, pol);
            w64(k.cfg + 0x80, pol & 1 ? rn(40) : 0);
            w64(k.cfg + 0x88, pol & 2 ? P + rn(40ull * P) : 0);
            w64(k.cfg + 0xB8, pol & 4 ? (uint64_t)(int64_t)rn(L + 1) : 0);
            w64(k.cfg + 0x90, rnd()); w32(k.cfg + 0x98, 1 + (uint32_t)rn(2));
            w32(k.cfg + 0xC4, (uint32_t)rn(2)); w32(k.cfg + 0xC8, (uint32_t)rn(5));
            w64(k.cfg + 0xA8, rn(4) ? GA_ARENA_BYTES : ga_required_arena(P, 8 * ((L + 63) / 64)));
            if (!(pol & 1) && !(pol & 2)) w32(k.cfg + 0xB4, pol | 1);
            if (rn(3) == 0) pop_build(&k, P, L, rnd());
            job_build(&k);
            char what[64]; snprintf(what, sizeof what, "random job %d (P=%u L=%u)", t, P, L);
            if (diff(k.blob, k.len, JOB, what).rc == 0) completed++;
            free(k.blob); free(k.pop);
        }
        printf("   %d of 1500 random jobs completed; the rest refused identically\n", completed);
        CHECK(completed > 1300, "most random valid jobs complete (%d)", completed);
    }

    section("stage 3: differential fuzz, 4000 corrupted inputs");
    {
        struct job k = {0}; cfg_default(k.cfg, 20, 90); w32(k.cfg + 0xC4, 1); pop_build(&k, 20, 90, 4); job_build(&k);
        uint8_t *b = malloc(k.len); int refused = 0;
        for (int t = 0; t < 4000; t++) {
            memcpy(b, k.blob, k.len);
            int flips = 1 + (int)rn(3);
            for (int f = 0; f < flips; f++) {
                uint64_t at = t % 2 ? rn(16 + 48 + 256) : rn(k.len);
                b[at] = rn(2) ? (uint8_t)rnd() : b[at] ^ (uint8_t)(1u << rn(8));
            }
            char what[48]; snprintf(what, sizeof what, "fuzz %d", t);
            if (diff(b, k.len, JOB, what).rc) refused++;
        }
        printf("   %d of 4000 corrupted inputs refused, the rest ran; engine and model agree on every one\n", refused);
        free(b); free(k.blob); free(k.pop);
    }

    section("stage 2: optimisation quality (OneMax; reported, separate from correctness)");
    {
        struct job k = {0}; cfg_default(k.cfg, 200, 512); w32(k.cfg + 0xB4, 5); w64(k.cfg + 0x80, 2000);
        w64(k.cfg + 0xB8, 512); w32(k.cfg + 0xC8, 0); job_build(&k);
        int solved = 0; uint64_t gsum = 0;
        for (int seed = 1; seed <= 10; seed++) {
            w64(k.cfg + 0x90, (uint64_t)seed); job_build(&k);
            struct outcome r = run_one(ga_run, k.blob, k.len, outA, JOB);
            if (r.rc == 0 && (r.term & 4)) { solved++; gsum += r.gens; }
        }
        printf("   OneMax L=512 P=200 tournament 3, single-point, 2 elites: %d/10 seeds reach 512; mean %lu generations\n",
               solved, solved ? (unsigned long)(gsum / solved) : 0ul);
        CHECK(solved == 10, "OneMax 512 solved for every seed");
        free(k.blob);
    }

    printf("RESULT pass=%d fail=%d\n", pass, fail);
    return fail != 0;
}
