/* ga_test2.c -- rexxos_umi_ga dev2 hosted qualification: numeric, permutation and benchmark GAs (docs/formats-dev2.md).
   Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Tests: Claude (Opus 5.5), 16 Dec 2026.
   Links the exact ga_core.o that goes into the guest, and compares it byte for byte with the independent C model
   (ga_ref.c, built with -ffp-contract=off).  dev1's suite (ga_test.c) runs unchanged beside it: ProtocolVersion 1
   behaves as dev1. */
#include "ga.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int pass, fail;
#define CHECK(ok, ...) do { if (ok) pass++; else { fail++; printf("FAIL "); printf(__VA_ARGS__); printf("\n"); } } while (0)
static void section(const char *s) { printf("== %s\n", s); }

static void w16(uint8_t *p, uint16_t v) { memcpy(p, &v, 2); }
static void w32(uint8_t *p, uint32_t v) { memcpy(p, &v, 4); }
static void w64(uint8_t *p, uint64_t v) { memcpy(p, &v, 8); }
static uint64_t r64(const uint8_t *p) { uint64_t v; memcpy(&v, p, 8); return v; }
static uint32_t r32(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }
static double u2d(uint64_t u) { double d; memcpy(&d, &u, 8); return d; }
static uint64_t d2u(double d) { uint64_t u; memcpy(&u, &d, 8); return u; }

static uint64_t lcg = 0x2545F4914F6CDD1Dull;
static uint64_t rnd(void) { lcg ^= lcg << 13; lcg ^= lcg >> 7; lcg ^= lcg << 17; return lcg; }
static uint64_t rn(uint64_t n) { return rnd() % n; }
static double rdbl(double lo, double hi) { return lo + (double)(rnd() >> 11) * 0x1p-53 * (hi - lo); }

/* ---------- a dev2 job: configuration, optional population, optional reference ---------- */
struct job {
    uint32_t fid, gt, ft, P, L, sel, k, xm, mm, E, mr, xr, policy, sint, oflags, maxim;
    uint64_t glim, elim, target, seed, lo, hi, step;
    uint8_t cfg[256];
    uint8_t *pop; uint64_t poplen; uint8_t *ref; uint64_t reflen;
    uint8_t *blob; uint64_t len; char token[80];
};
static uint64_t gbytes(const struct job *j) { return j->gt == 1 ? 8 * (uint64_t)((j->L + 63) / 64) : 8 * (uint64_t)j->L; }
static void cfg_make(struct job *j) {
    uint8_t *c = j->cfg; memset(c, 0, 256);
    snprintf(j->token, sizeof j->token, "J2.%s", ga_fitness_entry[j->fid]);
    memcpy(c, "GACF", 4); w16(c + 4, 2); w16(c + 6, 256); w64(c + 8, 11);
    memcpy(c + 0x10, j->token, strlen(j->token));
    w32(c + 0x50, j->P); w32(c + 0x54, j->gt); w32(c + 0x58, j->L); w32(c + 0x5C, 1); w32(c + 0x60, j->maxim);
    w32(c + 0x64, j->sel); w32(c + 0x68, j->sel == 1 ? j->k : 0); w32(c + 0x6C, j->xm); w32(c + 0x70, j->mm);
    w32(c + 0x74, j->E); w32(c + 0x78, j->mr); w32(c + 0x7C, j->xr);
    w64(c + 0x80, j->policy & 1 ? j->glim : 0); w64(c + 0x88, j->policy & 2 ? j->elim : 0); w64(c + 0x90, j->seed);
    w32(c + 0x98, 1); w64(c + 0xA8, GA_ARENA_BYTES); w32(c + 0xB0, 1); w32(c + 0xB4, j->policy);
    w64(c + 0xB8, j->policy & 4 ? j->target : 0); w32(c + 0xC0, j->ft); w32(c + 0xC4, j->oflags); w32(c + 0xC8, j->sint);
    w64(c + 0xD0, j->lo); w64(c + 0xD8, j->hi); w64(c + 0xE0, j->step);
}
static void blob_make(struct job *j) {        /* from j->cfg as it stands (tests may have edited it) */
    uint64_t n = 1 + !!j->pop + !!j->ref, off = 16 + 24 * n, e = 16;
    j->len = off + 256 + (j->pop ? j->poplen : 0) + (j->ref ? j->reflen : 0);
    j->blob = realloc(j->blob, j->len); memset(j->blob, 0, j->len);
    memcpy(j->blob, "GADR", 4); w16(j->blob + 4, 1); w16(j->blob + 6, (uint16_t)n); w64(j->blob + 8, j->len);
#define SLOT(id_, p_, l_) do { w32(j->blob + e, id_); w64(j->blob + e + 8, off); w64(j->blob + e + 16, l_); \
        memcpy(j->blob + off, p_, l_); off += l_; e += 24; } while (0)
    SLOT(1, j->cfg, 256);
    if (j->pop) SLOT(2, j->pop, j->poplen);
    if (j->ref) SLOT(4, j->ref, j->reflen);
}
static void genome_make(const struct job *j, uint8_t *g) {
    uint64_t L = j->L;
    if (j->gt == 1) {
        uint64_t W = (L + 63) / 64;
        for (uint64_t w = 0; w < W; w++) { uint64_t v = rnd(); if (w == W - 1 && L % 64) v &= (1ull << (L % 64)) - 1; w64(g + 8 * w, v); }
    } else if (j->gt == 2 || j->gt == 3) {
        for (uint64_t i = 0; i < L; i++) w64(g + 8 * i, j->lo + rn(j->hi - j->lo + 1));
    } else if (j->gt == 4) {
        double lo = u2d(j->lo), hi = u2d(j->hi);
        for (uint64_t i = 0; i < L; i++) { double x = rdbl(lo, hi); if (rn(8) == 0) x = rn(2) ? lo : hi; w64(g + 8 * i, d2u(x)); }
    } else {
        uint64_t *v = malloc(8 * L);
        for (uint64_t i = 0; i < L; i++) v[i] = i;
        for (uint64_t i = L - 1; i >= 1; i--) { uint64_t r = rn(i + 1), t = v[i]; v[i] = v[r]; v[r] = t; }
        memcpy(g, v, 8 * L); free(v);
    }
}
static void pop_make(struct job *j) {
    uint64_t G = gbytes(j);
    j->poplen = 64 + j->P * (16 + G); j->pop = realloc(j->pop, j->poplen); memset(j->pop, 0, j->poplen);
    memcpy(j->pop, "GAPO", 4); w16(j->pop + 4, 1); w16(j->pop + 6, 64); w32(j->pop + 8, j->gt); w32(j->pop + 12, j->L);
    w32(j->pop + 16, j->P); w32(j->pop + 20, (uint32_t)G); w32(j->pop + 24, j->ft);
    uint64_t id = 1 + rn(100);
    for (uint32_t i = 0; i < j->P; i++) {
        uint8_t *rec = j->pop + 64 + i * (16 + G);
        w64(rec, id); id += 1 + rn(3); genome_make(j, rec + 16);
    }
}
static void ref_tsp(struct job *j, uint64_t maxd, int symmetric) {
    uint64_t n = j->L; j->reflen = 32 + 8 * n * n; j->ref = realloc(j->ref, j->reflen); memset(j->ref, 0, j->reflen);
    memcpy(j->ref, "GARF", 4); w16(j->ref + 4, 1); w16(j->ref + 6, 32); w32(j->ref + 8, 1); w32(j->ref + 12, (uint32_t)n);
    for (uint64_t a = 0; a < n; a++)
        for (uint64_t b = 0; b < n; b++) {
            uint64_t d = a == b ? 0 : (symmetric && b < a) ? r64(j->ref + 32 + 8 * (b * n + a)) : rn(maxd + 1);
            w64(j->ref + 32 + 8 * (a * n + b), d);
        }
}
static void ref_knap(struct job *j, uint64_t maxw, uint64_t cap) {
    uint64_t n = j->L; j->reflen = 32 + 16 * n; j->ref = realloc(j->ref, j->reflen); memset(j->ref, 0, j->reflen);
    memcpy(j->ref, "GARF", 4); w16(j->ref + 4, 1); w16(j->ref + 6, 32); w32(j->ref + 8, 2); w32(j->ref + 12, (uint32_t)n);
    w64(j->ref + 16, cap);
    for (uint64_t i = 0; i < 2 * n; i++) w64(j->ref + 32 + 8 * i, rn(maxw + 1));
}
static void job_free(struct job *j) { free(j->pop); free(j->ref); free(j->blob); j->pop = j->ref = j->blob = 0; }

/* a random valid dev2 job */
static void job_random(struct job *j) {
    memset(j, 0, sizeof *j);
    j->fid = (uint32_t)rn(7);
    switch (j->fid) {
    case 0: j->gt = 1; j->ft = 1; j->L = 1 + (uint32_t)rn(300); break;
    case 6: j->gt = 1; j->ft = 1; j->L = 1 + (uint32_t)rn(120); break;
    case 5: j->gt = 5; j->ft = 1; j->L = 2 + (uint32_t)rn(30); break;
    case 1: j->gt = 2 + (uint32_t)rn(3); j->ft = j->gt == 4 ? 2 : 1; j->L = 1 + (uint32_t)rn(40); break;
    default: j->gt = 4; j->ft = 2; j->L = (j->fid == 2 ? 2 : 1) + (uint32_t)rn(40); break;
    }
    j->P = 2 + (uint32_t)rn(60);
    j->E = (uint32_t)rn(j->P < 6 ? j->P : 6);
    j->sel = 1 + (uint32_t)rn(3);
    if (j->sel == 1) { uint32_t m = j->P < 64 ? j->P : 64; j->k = 2 + (uint32_t)rn(m - 1); }
    if (j->gt == 1) { j->xm = 1 + (uint32_t)rn(3); if (j->L < 2 && j->xm == 1) j->xm = 2; j->mm = 1; }
    else if (j->gt == 5) { j->xm = 5; j->mm = 5 + (uint32_t)rn(2); }
    else {
        j->xm = 1 + (uint32_t)rn(4); if (j->L < 2 && j->xm == 1) j->xm = 2;
        j->mm = j->gt == 4 ? 4 : 2 + (uint32_t)rn(2);
    }
    uint32_t rates[] = {0, 1, 0x80000000u, 0x40000000u};
    j->mr = rn(4) ? (uint32_t)rn(0x80000000u / (j->L + 1) * 2 + 1) : rates[rn(4)];   /* <= 2^31 */
    j->xr = rn(4) ? (uint32_t)rn(0x80000001u) : rates[rn(4)];
    j->maxim = (uint32_t)rn(2);
    j->policy = 1 + (uint32_t)rn(7); if (!(j->policy & 3)) j->policy |= 1;
    j->glim = rn(25);
    j->elim = j->P + rn(400);
    j->seed = rnd();
    j->sint = (uint32_t)rn(5);
    j->oflags = (uint32_t)rn(2);
    if (j->gt == 2) { j->lo = rn(3000); j->hi = j->lo + rn(3000); if (rn(10) == 0) j->hi = j->lo; }
    if (j->gt == 3) { int64_t lo = -(int64_t)rn(3000); j->lo = (uint64_t)lo; j->hi = (uint64_t)(lo + (int64_t)rn(5000)); }
    if (j->gt == 2 || j->gt == 3) {
        if (rn(6) == 0) { j->lo = (uint64_t)-1048576ll; if (j->gt == 2) j->lo = 0; j->hi = 1048576; }
        if (j->mm == 3) j->step = rn(5) ? 1 + rn(200) : (rn(2) ? 1ull << 61 : 1);
    }
    if (j->gt == 4) {
        double lo = rdbl(-100.0, 5.0), hi = lo + rdbl(0.0, 200.0);
        if (rn(8) == 0) { lo = -1048576.0; hi = 1048576.0; }
        if (rn(12) == 0) hi = lo;
        j->lo = d2u(lo); j->hi = d2u(hi);
        j->step = d2u(rn(6) ? rdbl(1e-6, 10.0) : 1048576.0);
    }
    if (j->policy & 4) {
        if (j->ft == 2) j->target = d2u(rdbl(-1.0, 50.0));
        else j->target = (uint64_t)(int64_t)(rn(2) ? (int64_t)rn(500) : -(int64_t)rn(500));
    }
    if (j->fid == 5) ref_tsp(j, rn(3) ? 1000 : 1ull << 40, (int)rn(2));
    if (j->fid == 6) ref_knap(j, rn(3) ? 100 : 1ull << 40, rn(3) ? rn(2000) : (rn(2) ? 1ull << 62 : 0));
    cfg_make(j);
    if (rn(3) == 0) pop_make(j);
    blob_make(j);
}

/* ---------- running both implementations ---------- */
static uint8_t *arena, *outA, *outB;
struct outcome { int rc; uint32_t reason, detail, term; uint64_t len, gens, evals; };
static struct outcome run_one(int (*fn)(struct ga_ctx *), const struct job *j, uint8_t *out, uint32_t fid) {
    struct ga_ctx c = {0};
    c.in = j->blob; c.in_len = j->len; c.arena = arena; c.arena_len = GA_ARENA_BYTES; c.out = out; c.out_cap = GA_OUT_BYTES;
    c.job = (const uint8_t *)j->token; c.job_len = strlen(j->token); c.fitness = fid;
    memset(out, 0xA5, GA_OUT_BYTES);
    struct outcome o = { fn(&c), c.reason, c.detail, c.termination, c.out_len, c.generations, c.evaluations };
    return o;
}
static int out_clear(const uint8_t *o) { for (uint64_t i = 0; i < GA_OUT_BYTES; i++) if (o[i]) return 0; return 1; }
static struct outcome diff_fid(const struct job *j, uint32_t fid, const char *what) {
    struct outcome a = run_one(ga_run, j, outA, fid), b = run_one(ref_run, j, outB, fid);
    int same = a.rc == b.rc && a.reason == b.reason && a.detail == b.detail && a.term == b.term && a.len == b.len &&
               a.gens == b.gens && a.evals == b.evals && !memcmp(outA, outB, a.len);
    CHECK(same, "%s: engine rc=%d reason=%u detail=0x%x len=%lu gens=%lu | model rc=%d reason=%u detail=0x%x len=%lu gens=%lu",
          what, a.rc, a.reason, a.detail, (unsigned long)a.len, (unsigned long)a.gens, b.rc, b.reason, b.detail,
          (unsigned long)b.len, (unsigned long)b.gens);
    if (a.rc) CHECK(out_clear(outA), "%s: a refused job left output behind", what);
    return a;
}
static struct outcome diff(const struct job *j, const char *what) { return diff_fid(j, j->fid, what); }

/* output navigation */
static const uint8_t *slot(const uint8_t *o, uint32_t id, uint64_t *len) {
    uint32_t n = (uint32_t)(o[6] | o[7] << 8);
    for (uint32_t i = 0; i < n; i++) if (r32(o + 16 + 24 * i) == id) { if (len) *len = r64(o + 32 + 24 * i); return o + r64(o + 24 + 24 * i); }
    return 0;
}
static uint64_t best_fitness(const uint8_t *o) { const uint8_t *r = slot(o, 0x101, 0); return r ? r64(r + 40) : 0x7FF8000000000000ull; }

/* every genome in the output population, and the best, is of its type and within bounds */
static int output_genomes_ok(const struct job *j, const uint8_t *o) {
    uint64_t G = gbytes(j), L = j->L; const uint8_t *rs = slot(o, 0x101, 0);
    const uint8_t *gs[1] = {rs + 64};
    int ok = 1;
    for (int pass_ = 0; pass_ < 2; pass_++) {
        const uint8_t *po = pass_ ? slot(o, 0x104, 0) : 0;
        uint64_t count = pass_ ? (po ? j->P : 0) : 1;
        for (uint64_t r = 0; r < count; r++) {
            const uint8_t *g = pass_ ? po + 64 + r * (16 + G) + 16 : gs[0];
            if (j->gt == 1) { if (L % 64 && (r64(g + G - 8) >> (L % 64))) ok = 0; }
            else if (j->gt == 2) { for (uint64_t i = 0; i < L; i++) if (r64(g + 8 * i) < j->lo || r64(g + 8 * i) > j->hi) ok = 0; }
            else if (j->gt == 3) {
                for (uint64_t i = 0; i < L; i++) { int64_t x = (int64_t)r64(g + 8 * i); if (x < (int64_t)j->lo || x > (int64_t)j->hi) ok = 0; }
            } else if (j->gt == 4) {
                for (uint64_t i = 0; i < L; i++) { double x = u2d(r64(g + 8 * i)); if (!(x >= u2d(j->lo) && x <= u2d(j->hi))) ok = 0; }
            } else {
                char *seen = calloc(L, 1);
                for (uint64_t i = 0; i < L; i++) { uint64_t v = r64(g + 8 * i); if (v >= L || seen[v]) ok = 0; else seen[v] = 1; }
                free(seen);
            }
        }
    }
    return ok;
}

/* a base job for named refusals and for known answers */
static void job_base(struct job *j, uint32_t fid) {
    memset(j, 0, sizeof *j);
    j->fid = fid; j->P = 20; j->sel = 1; j->k = 3; j->E = 2; j->mr = 0x08000000u; j->xr = 0x66666666u;
    j->policy = 1; j->glim = 10; j->seed = 99; j->sint = 1;
    switch (fid) {
    case 0: j->gt = 1; j->ft = 1; j->L = 64; j->xm = 1; j->mm = 1; j->maxim = 1; break;
    case 6: j->gt = 1; j->ft = 1; j->L = 16; j->xm = 2; j->mm = 1; j->maxim = 1; ref_knap(j, 50, 200); break;
    case 5: j->gt = 5; j->ft = 1; j->L = 10; j->xm = 5; j->mm = 5; ref_tsp(j, 100, 1); break;
    case 1: j->gt = 3; j->ft = 1; j->L = 8; j->xm = 2; j->mm = 3; j->lo = (uint64_t)-100ll; j->hi = 100; j->step = 5; break;
    default: j->gt = 4; j->ft = 2; j->L = 8; j->xm = 4; j->mm = 4; j->lo = d2u(-5.12); j->hi = d2u(5.12); j->step = d2u(0.1); break;
    }
    cfg_make(j);
}

/* reference optima for the quality stage */
static int64_t knap_opt(const struct job *j) {
    uint64_t n = j->L, cap = r64(j->ref + 16); int64_t *best = calloc(cap + 1, 8);
    for (uint64_t i = 0; i < n; i++) {
        uint64_t w = r64(j->ref + 32 + 8 * i); int64_t v = (int64_t)r64(j->ref + 32 + 8 * (n + i));
        for (uint64_t c = cap; c >= w && c != (uint64_t)-1; c--) { if (best[c - w] + v > best[c]) best[c] = best[c - w] + v; if (!c) break; }
    }
    int64_t r = best[cap]; free(best); return r;
}

int main(void) {
    arena = aligned_alloc(64, GA_ARENA_BYTES); outA = malloc(GA_OUT_BYTES); outB = malloc(GA_OUT_BYTES);
    setvbuf(stdout, 0, _IOLBF, 0);
    printf("engine: %s\n", ga_module_version);

    section("stage 1: numerics -- the engine's unit, cos2pi and exp against the model, bit for bit");
    {
        uint64_t a[4], b[4]; int ok = 1;
        ga_rng_seed(a, 5); memcpy(b, a, 32);
        for (int i = 0; i < 100000; i++) {
            double u = ga_unit(a), v = (double)(ga_rng_next(b) >> 11) * 0x1p-53;
            if (d2u(u) != d2u(v) || !(u >= 0.0 && u < 1.0)) ok = 0;
        }
        CHECK(ok, "unit() = (next >> 11) x 2^-53, in [0, 1), 100000 draws");
        int okc = 1, oke = 1; long nc = 0, ne = 0;
        double edges[] = {0.0, -0.0, 0.25, 0.5, 0.75, 1.0, -0.25, -0.5, 0.125, 0.375, 1048576.0, -1048576.0, 1048575.5,
                          1e-300, -1e-300, 0x1p-1074, 0.2499999999999999, 0.2500000000000001, 1.0 / 3.0, 5.12, -5.12};
        for (unsigned i = 0; i < sizeof edges / sizeof *edges; i++) {
            nc++; if (d2u(ga_cos2pi(edges[i])) != d2u(ref_cos2pi(edges[i]))) { okc = 0; printf("  cos2pi(%a) engine %a model %a\n", edges[i], ga_cos2pi(edges[i]), ref_cos2pi(edges[i])); }
        }
        for (int i = 0; i < 400000; i++) {
            double x = i % 3 == 0 ? rdbl(-1048576.0, 1048576.0) : i % 3 == 1 ? rdbl(-8.0, 8.0) : rdbl(-1e-3, 1e-3);
            nc++; if (d2u(ga_cos2pi(x)) != d2u(ref_cos2pi(x))) okc = 0;
        }
        CHECK(okc, "cos2pi: engine = model on %ld inputs (edges, |x| <= 2^20, |x| <= 8, |x| <= 1e-3)", nc);
        double eedges[] = {0.0, -0.0, 1.0, -1.0, -708.0, -708.0000000000001, -709.0, -1000.0, -209715.2, 0.5, -0.5, 1e-300};
        for (unsigned i = 0; i < sizeof eedges / sizeof *eedges; i++) {
            ne++; if (d2u(ga_exp(eedges[i])) != d2u(ref_exp(eedges[i]))) { oke = 0; printf("  exp(%a) engine %a model %a\n", eedges[i], ga_exp(eedges[i]), ref_exp(eedges[i])); }
        }
        for (int i = 0; i < 400000; i++) {
            double x = i % 2 ? rdbl(-720.0, 1.0) : rdbl(-1.0, 1.0);
            ne++; if (d2u(ga_exp(x)) != d2u(ref_exp(x))) oke = 0;
        }
        CHECK(oke, "exp: engine = model on %ld inputs (edges, [-720, 1], [-1, 1])", ne);
        /* cos2pi(1/4): q = 1, r = 0, so the result is -S with S = +0, which is -0 by the contract's rule */
        CHECK(d2u(ga_exp(0.0)) == d2u(1.0) && d2u(ga_cos2pi(0.0)) == d2u(1.0) && d2u(ga_cos2pi(0.5)) == d2u(-1.0) &&
              d2u(ga_cos2pi(0.25)) == 0x8000000000000000ull && d2u(ga_cos2pi(0.75)) == 0 && d2u(ga_exp(-709.0)) == 0,
              "exact points: exp(0) = 1, cos2pi(0) = 1, cos2pi(0.5) = -1, cos2pi(0.25) = -0, cos2pi(0.75) = +0, exp(-709) = +0");
    }

    section("stage 1: numerics -- accuracy against long-double libm (reported; the contract defines the bits)");
    {
        long double maxc = 0, maxe = 0;
        for (int i = 0; i < 200000; i++) {
            double x = i % 2 ? rdbl(-1048576.0, 1048576.0) : rdbl(-2.0, 2.0);
            double t = x - rint(x);
            long double want = cosl(2.0L * 3.141592653589793238462643383279502884L * (long double)t);
            long double err = fabsl((long double)ga_cos2pi(x) - want);
            if (err > maxc) maxc = err;
            double y = i % 2 ? rdbl(-700.0, 1.0) : rdbl(-1.0, 1.0);
            long double ew = expl((long double)y);
            long double ulp = (long double)nextafter((double)ew, INFINITY) - (long double)(double)ew;
            long double eu = fabsl((long double)ga_exp(y) - ew) / ulp;
            if (eu > maxe) maxe = eu;
        }
        printf("   cos2pi: max |error| %.3Le over 200000 inputs (one ulp of 1.0 is 2.2e-16)\n", maxc);
        printf("   exp:    max error %.3Lf ulp over 200000 inputs in [-700, 1]\n", maxe);
        CHECK(maxc < 1e-15L, "cos2pi within 1e-15 of cos(2 pi x)");
        CHECK(maxe < 2.0L, "exp within 2 ulp of e^x");
    }

    section("stage 1: known answers through whole jobs (generation 0 only; supplied populations)");
    {
        struct job j;
        /* SPHERE double at 0, ROSENBROCK at 1, RASTRIGIN at 0, ACKLEY at 0 */
        uint32_t fids[] = {1, 2, 3, 4}; double at[] = {0.0, 1.0, 0.0, 0.0};
        const char *names[] = {"SPHERE(0) = +0", "ROSENBROCK(1, ..., 1) = +0", "RASTRIGIN(0) = +0", "ACKLEY(0)"};
        for (int t = 0; t < 4; t++) {
            job_base(&j, fids[t]); j.gt = 4; j.ft = 2; j.xm = 4; j.mm = 4; j.P = 2; j.k = 2; j.L = 6; j.glim = 0; j.E = 0;
            j.lo = d2u(-5.0); j.hi = d2u(5.0); j.step = d2u(0.1); j.oflags = 1; cfg_make(&j); pop_make(&j);
            for (uint32_t r = 0; r < 2; r++) for (uint32_t i = 0; i < 6; i++) w64(j.pop + 64 + r * (16 + 48) + 16 + 8 * i, d2u(at[t]));
            blob_make(&j);
            struct outcome o = diff(&j, names[t]);
            double f = u2d(best_fitness(outA));
            if (t < 3) CHECK(o.rc == 0 && d2u(f) == 0, "%s: got %a", names[t], f);
            else { CHECK(o.rc == 0 && fabs(f) < 1e-15, "%s within 1e-15 of 0: got %a", names[t], f); printf("   ACKLEY(0) = %a (contract arithmetic; e^1 by the contract's exp)\n", f); }
            job_free(&j);
        }
        /* integer SPHERE */
        job_base(&j, 1); j.P = 2; j.k = 2; j.L = 3; j.glim = 0; j.E = 0; j.oflags = 1; cfg_make(&j); pop_make(&j);
        int64_t xs[2][3] = {{3, -4, 12}, {0, 0, -1}};
        for (int r = 0; r < 2; r++) for (int i = 0; i < 3; i++) w64(j.pop + 64 + r * 40 + 16 + 8 * i, (uint64_t)xs[r][i]);
        blob_make(&j); diff(&j, "integer sphere");
        { const uint8_t *po = slot(outA, 0x104, 0); CHECK(po && (int64_t)r64(po + 64 + 8) == 169 && (int64_t)r64(po + 64 + 40 + 8) == 1, "integer SPHERE: 3,-4,12 -> 169; 0,0,-1 -> 1"); }
        job_free(&j);
        /* TSP: four cities on a square, side 3, diagonal 5 */
        job_base(&j, 5); j.L = 4; j.P = 2; j.k = 2; j.glim = 0; j.E = 0; j.oflags = 1; ref_tsp(&j, 0, 1);
        int64_t D[4][4] = {{0, 3, 5, 3}, {3, 0, 3, 5}, {5, 3, 0, 3}, {3, 5, 3, 0}};
        for (int a = 0; a < 4; a++) for (int b = 0; b < 4; b++) w64(j.ref + 32 + 8 * (4 * a + b), (uint64_t)D[a][b]);
        cfg_make(&j); pop_make(&j);
        uint64_t tours[2][4] = {{0, 1, 2, 3}, {0, 2, 1, 3}};
        for (int r = 0; r < 2; r++) for (int i = 0; i < 4; i++) w64(j.pop + 64 + r * 48 + 16 + 8 * i, tours[r][i]);
        blob_make(&j); diff(&j, "tsp square");
        { const uint8_t *po = slot(outA, 0x104, 0); CHECK(po && r64(po + 64 + 8) == 12 && r64(po + 64 + 48 + 8) == 16, "TSP: perimeter tour 12, crossed tour 16"); }
        job_free(&j);
        /* KNAPSACK: feasible and infeasible */
        job_base(&j, 6); j.L = 3; j.P = 2; j.k = 2; j.glim = 0; j.E = 0; j.oflags = 1; ref_knap(&j, 0, 10);
        uint64_t wv[6] = {4, 5, 6, 10, 20, 30};
        for (int i = 0; i < 6; i++) w64(j.ref + 32 + 8 * i, wv[i]);
        cfg_make(&j); pop_make(&j);
        w64(j.pop + 64 + 16, 0x3); w64(j.pop + 64 + 24 + 16, 0x7);     /* items 0+1 (wt 9, v 30); all (wt 15) */
        blob_make(&j); diff(&j, "knapsack");
        { const uint8_t *po = slot(outA, 0x104, 0); CHECK(po && (int64_t)r64(po + 64 + 8) == 30 && (int64_t)r64(po + 64 + 24 + 8) == -5, "KNAPSACK: {0,1} value 30; all items overweight by 5 -> -5"); }
        job_free(&j);
    }

    section("stage 1: operators -- every combination, engine = model, outputs within type and bounds");
    {
        int combos = 0;
        uint32_t gts[] = {1, 2, 3, 4, 5};
        for (unsigned g = 0; g < 5; g++)
            for (uint32_t xm = 1; xm <= 5; xm++)
                for (uint32_t mm = 1; mm <= 6; mm++) {
                    uint32_t gt = gts[g];
                    int okx = gt == 1 ? xm <= 3 : gt == 5 ? xm == 5 : xm <= 4;
                    int okm = gt == 1 ? mm == 1 : gt == 4 ? mm == 4 : gt == 5 ? mm >= 5 : (mm == 2 || mm == 3);
                    if (!okx || !okm) continue;
                    for (int rep = 0; rep < 20; rep++) {
                        struct job j;
                        job_base(&j, gt == 1 ? 0 : gt == 5 ? 5 : gt == 4 ? (uint32_t)(1 + rn(4)) : 1);
                        j.gt = gt; j.ft = gt == 4 ? 2 : 1; j.xm = xm; j.mm = mm; j.L = gt == 1 ? 2 + (uint32_t)rn(200) : 2 + (uint32_t)rn(25);
                        if (j.fid == 5) ref_tsp(&j, 100, 0);
                        if (gt == 2) { j.lo = rn(50); j.hi = j.lo + rn(100); }
                        if (gt == 3) { j.lo = (uint64_t)-(int64_t)rn(50); j.hi = (uint64_t)((int64_t)j.lo + (int64_t)rn(100)); }
                        if (gt == 4) { j.lo = d2u(-2.0); j.hi = d2u(rn(2) ? 2.0 : -2.0 + 1e-9); }
                        j.step = (gt == 2 || gt == 3) ? (mm == 3 ? 1 + rn(10) : 0) : gt == 4 ? d2u(rdbl(1e-3, 3.0)) : 0;
                        j.mr = (uint32_t)rn(0x30000000u); j.xr = rep % 4 == 0 ? 0x80000000u : (uint32_t)rn(0x80000001u);
                        j.P = 3 + (uint32_t)rn(30); j.E = (uint32_t)rn(2); j.glim = 1 + rn(15); j.oflags = 1;
                        cfg_make(&j); if (rep % 3 == 0) pop_make(&j); blob_make(&j);
                        char what[96]; snprintf(what, sizeof what, "type %u crossover %u mutation %u rep %d", gt, xm, mm, rep);
                        struct outcome o = diff(&j, what);
                        CHECK(o.rc == 0, "%s ran (reason %u detail 0x%x)", what, o.reason, o.detail);
                        if (o.rc == 0) CHECK(output_genomes_ok(&j, outA), "%s: every output genome is of its type and within bounds", what);
                        job_free(&j);
                    }
                    combos++;
                }
        printf("   %d genome/crossover/mutation combinations x 20 jobs\n", combos);
        CHECK(combos == 3 + 8 + 8 + 4 + 2, "all %d legal combinations exercised", combos);
    }

    section("stage 3: dev2 refusals (each against the model too; none leaves output)");
    {
        struct { const char *what; uint32_t fid; int off, size; uint64_t val; uint32_t reason, detail; } cases[] = {
            {"genome type 0 (v2)", 1, 0x54, 4, 0, 4, 0x54},
            {"genome type 6 (v2)", 1, 0x54, 4, 6, 4, 0x54},
            {"element length 2^20+1", 1, 0x58, 4, 1048577, 3, 0x58},
            {"crossover 5 on integers", 1, 0x6C, 4, 5, 3, 0x6C},
            {"crossover 6", 1, 0x6C, 4, 6, 3, 0x6C},
            {"mutation 1 on integers", 1, 0x70, 4, 1, 3, 0x70},
            {"mutation 4 on integers", 1, 0x70, 4, 4, 3, 0x70},
            {"mutation 7", 1, 0x70, 4, 7, 3, 0x70},
            {"mutation 2 on doubles", 2, 0x70, 4, 2, 3, 0x70},
            {"crossover 4 on bits", 0, 0x6C, 4, 4, 3, 0x6C},
            {"mutation 5 on bits", 0, 0x70, 4, 5, 3, 0x70},
            {"crossover 1 on a permutation", 5, 0x6C, 4, 1, 3, 0x6C},
            {"mutation 2 on a permutation", 5, 0x70, 4, 2, 3, 0x70},
            {"permutation of length 1", 5, 0x58, 4, 1, 3, 0x58},
            {"integer lo below -(2^62-1)", 1, 0xD0, 8, 0xC000000000000000ull, 3, 0xD0},
            {"integer hi < lo", 1, 0xD8, 8, (uint64_t)-101ll, 3, 0xD8},
            {"integer step 0 with perturbation", 1, 0xE0, 8, 0, 3, 0xE0},
            {"integer step 2^61+1", 1, 0xE0, 8, (1ull << 61) + 1, 3, 0xE0},
            {"SPHERE integer hi 2^20+1", 1, 0xD8, 8, 1048577, 3, 0xD8},
            {"double lo NaN", 2, 0xD0, 8, 0x7FF8000000000000ull, 3, 0xD0},
            {"double hi +inf", 2, 0xD8, 8, 0x7FF0000000000000ull, 3, 0xD8},
            {"double hi 2^20+1", 2, 0xD8, 8, 0x4130000010000000ull, 3, 0xD8},
            {"double hi < lo", 2, 0xD8, 8, 0xC024000000000000ull, 3, 0xD8},
            {"double step 0", 2, 0xE0, 8, 0, 3, 0xE0},
            {"double step -0.1", 2, 0xE0, 8, 0xBFB999999999999Aull, 3, 0xE0},
            {"double step NaN", 2, 0xE0, 8, 0x7FF8000000000001ull, 3, 0xE0},
            {"bounds on a binary genome", 0, 0xD0, 8, 1, 3, 0xD0},
            {"step on a permutation", 5, 0xE0, 8, 1, 3, 0xE0},
            {"reserved 0xCC", 1, 0xCC, 1, 1, 3, 0xCC},
            {"reserved 0xE8", 1, 0xE8, 1, 1, 3, 0xE8},
            {"reserved 0xFF", 2, 0xFF, 1, 1, 3, 0xFF},
            {"fitness type 3", 2, 0xC0, 4, 3, 3, 0xC0},
            {"ROSENBROCK with an integer fitness type", 2, 0xC0, 4, 1, 9, 0xC0},
            {"ROSENBROCK of length 1", 2, 0x58, 4, 1, 3, 0x58},
            {"target NaN with a double fitness", 3, 0xB4, 4, 5, 3, 0xB8},
        };
        for (unsigned i = 0; i < sizeof cases / sizeof *cases; i++) {
            struct job j; job_base(&j, cases[i].fid);
            if (!strcmp(cases[i].what, "target NaN with a double fitness")) w64(j.cfg + 0xB8, 0x7FF8000000000000ull);
            if (!strcmp(cases[i].what, "ROSENBROCK of length 1")) w32(j.cfg + 0x6C, 2);
            uint8_t *p = j.cfg + cases[i].off;
            if (cases[i].size == 1) *p = (uint8_t)cases[i].val; else if (cases[i].size == 4) w32(p, (uint32_t)cases[i].val); else w64(p, cases[i].val);
            if (cases[i].fid == 5 && cases[i].off == 0x58) { j.L = 1; ref_tsp(&j, 10, 0); }
            blob_make(&j);
            struct outcome o = diff(&j, cases[i].what);
            CHECK(o.reason == cases[i].reason && o.detail == cases[i].detail, "%s: expected %s detail 0x%x, got %s detail 0x%x",
                  cases[i].what, ga_reason_name[cases[i].reason], cases[i].detail, ga_reason_name[o.reason], o.detail);
            job_free(&j);
        }
        /* fitness entry against the configuration */
        struct { const char *what; uint32_t base, fid; uint32_t reason, detail; } mm[] = {
            {"GA.SPHERE on bits", 0, 1, 9, 0x54},
            {"GA.ONEMAX on doubles", 2, 0, 9, 0x54},
            {"GA.TSP on doubles", 2, 5, 9, 0x54},
            {"GA.RASTRIGIN on integers", 1, 3, 9, 0x54},
            {"GA.ACKLEY on a permutation", 5, 4, 9, 0x54},
            {"fitness id 7 (an external module, not in dev2)", 0, 7, 8, 0},
        };
        for (unsigned i = 0; i < sizeof mm / sizeof *mm; i++) {
            struct job j; job_base(&j, mm[i].base);
            if (j.ref) { free(j.ref); j.ref = 0; }
            blob_make(&j);
            struct outcome o = diff_fid(&j, mm[i].fid, mm[i].what);
            CHECK(o.reason == mm[i].reason && o.detail == mm[i].detail, "%s: expected %s detail 0x%x, got %s detail 0x%x",
                  mm[i].what, ga_reason_name[mm[i].reason], mm[i].detail, ga_reason_name[o.reason], o.detail);
            job_free(&j);
        }
        /* GA.REFERENCE */
        struct job j;
        job_base(&j, 5); free(j.ref); j.ref = 0; blob_make(&j);
        struct outcome o = diff(&j, "TSP without a reference");
        CHECK(o.reason == 2 && o.detail == 4, "TSP without GA.REFERENCE is MISSING_REQUIRED_INPUT at 4 (got %u 0x%x)", o.reason, o.detail);
        job_free(&j);
        job_base(&j, 1); ref_knap(&j, 5, 5); j.ref[12] = 8; blob_make(&j);
        o = diff(&j, "SPHERE with a reference");
        CHECK(o.reason == 9 && o.detail == 4, "a reference the function does not take is FITNESS_ABI_MISMATCH at 4 (got %u 0x%x)", o.reason, o.detail);
        job_free(&j);
        { /* v1 with a reference slot: the single documented v1 difference */
            job_base(&j, 0); w16(j.cfg + 4, 1); ref_knap(&j, 5, 5); blob_make(&j);
            o = diff(&j, "v1 with GA.REFERENCE");
            CHECK(o.reason == 9 && o.detail == 4, "v1 job with GA.REFERENCE is FITNESS_ABI_MISMATCH at 4 (got %u 0x%x)", o.reason, o.detail);
            job_free(&j);
            job_base(&j, 2); w16(j.cfg + 4, 1); blob_make(&j);
            o = diff_fid(&j, 2, "v1 configuration for ROSENBROCK");
            CHECK(o.rc != 0, "a v1 configuration with genome type 4 is refused (got %u 0x%x)", o.reason, o.detail);
            job_free(&j);
        }
        struct { const char *what; uint32_t fid; int off, size; uint64_t val; uint32_t detail; } rc[] = {
            {"reference magic", 5, 0, 4, 0x46524147u ^ 1, 0},
            {"reference version 2", 5, 4, 2, 2, 4},
            {"reference header 48", 5, 6, 2, 48, 6},
            {"TSP reference kind 2", 5, 8, 4, 2, 8},
            {"knapsack reference kind 1", 6, 8, 4, 1, 8},
            {"reference n != L", 5, 12, 4, 9, 12},
            {"TSP capacity nonzero", 5, 16, 8, 1, 16},
            {"knapsack capacity 2^62+1", 6, 16, 8, (1ull << 62) + 1, 16},
            {"reference reserved", 6, 24, 8, 1, 24},
            {"TSP negative distance", 5, 32 + 8, 8, (uint64_t)-1ll, 40},
            {"TSP distance 2^40+1", 5, 32 + 8 * 13, 8, (1ull << 40) + 1, 32 + 8 * 13},
            {"TSP nonzero diagonal", 5, 32 + 8 * 11, 8, 7, 32 + 8 * 11},
            {"knapsack weight 2^40+1", 6, 32 + 8 * 3, 8, (1ull << 40) + 1, 32 + 8 * 3},
            {"knapsack value negative", 6, 32 + 8 * 20, 8, (uint64_t)-5ll, 32 + 8 * 20},
        };
        for (unsigned i = 0; i < sizeof rc / sizeof *rc; i++) {
            job_base(&j, rc[i].fid);
            uint8_t *p = j.ref + rc[i].off;
            if (rc[i].size == 2) w16(p, (uint16_t)rc[i].val); else if (rc[i].size == 4) w32(p, (uint32_t)rc[i].val); else w64(p, rc[i].val);
            blob_make(&j);
            o = diff(&j, rc[i].what);
            CHECK(o.reason == 21 && o.detail == rc[i].detail, "%s: expected INVALID_REFERENCE_DATA detail 0x%x, got %s detail 0x%x",
                  rc[i].what, rc[i].detail, ga_reason_name[o.reason], o.detail);
            job_free(&j);
        }
        job_base(&j, 6); j.reflen -= 8; blob_make(&j);
        o = diff(&j, "reference short by one element");
        CHECK(o.reason == 21 && o.detail == 0, "a reference of the wrong length is INVALID_REFERENCE_DATA at 0 (got %u 0x%x)", o.reason, o.detail);
        job_free(&j);
        /* supplied populations by type */
        struct { const char *what; uint32_t fid; uint64_t elem; int index; } bad[] = {
            {"integer below lo", 1, (uint64_t)-101ll, 3},
            {"integer above hi", 1, 101, 0},
            {"double NaN", 2, 0x7FF8000000000000ull, 5},
            {"double -inf", 3, 0xFFF0000000000000ull, 1},
            {"double above hi", 4, d2u(5.2), 7},
            {"permutation element L", 5, 10, 2},
            {"permutation duplicate", 5, (uint64_t)-1, 4},
        };
        for (unsigned i = 0; i < sizeof bad / sizeof *bad; i++) {
            job_base(&j, bad[i].fid); pop_make(&j);
            uint64_t G = gbytes(&j); uint8_t *rec = j.pop + 64 + 7 * (16 + G);
            if (bad[i].elem == (uint64_t)-1) w64(rec + 16 + 8 * 4, r64(rec + 16 + 8 * 5));
            else w64(rec + 16 + 8 * bad[i].index, bad[i].elem);
            blob_make(&j);
            o = diff(&j, bad[i].what);
            CHECK(o.reason == 4 && o.detail == 64 + 7 * (16 + G), "%s: INVALID_GENOME_REPRESENTATION at record 7 (got %u 0x%x)", bad[i].what, o.reason, o.detail);
            job_free(&j);
        }
        job_base(&j, 2); pop_make(&j); w32(j.pop + 24, 1); blob_make(&j);
        o = diff(&j, "population fitness type differs");
        CHECK(o.reason == 4 && o.detail == 24, "population header fitness type != configuration is refused at 24 (got %u 0x%x)", o.reason, o.detail);
        job_free(&j);
        job_base(&j, 2); pop_make(&j); w32(j.pop + 8, 1); blob_make(&j);
        o = diff(&j, "population genome type differs");
        CHECK(o.reason == 4 && o.detail == 8, "population header genome type != configuration is refused at 8 (got %u 0x%x)", o.reason, o.detail);
        job_free(&j);
    }

    section("stage 1: differential, 3000 random valid dev2 jobs across every type, operator and benchmark");
    {
        int ran = 0, bounded = 1, per[7] = {0};
        for (int n = 0; n < 3000; n++) {
            struct job j; job_random(&j);
            char what[64]; snprintf(what, sizeof what, "random job %d (%s)", n, ga_fitness_entry[j.fid]);
            struct outcome o = diff(&j, what);
            if (o.rc == 0) { ran++; per[j.fid]++; if (!output_genomes_ok(&j, outA)) { bounded = 0; printf("   bounds: %s\n", what); } }
            job_free(&j);
        }
        printf("   %d of 3000 completed (ONEMAX %d, SPHERE %d, ROSENBROCK %d, RASTRIGIN %d, ACKLEY %d, TSP %d, KNAPSACK %d); the rest refused identically\n",
               ran, per[0], per[1], per[2], per[3], per[4], per[5], per[6]);
        CHECK(ran > 2500, "most random valid jobs complete (%d)", ran);
        CHECK(bounded, "every completed job's output genomes are of their type and within bounds");
    }

    section("stage 3: differential fuzz, 6000 corrupted dev2 inputs");
    {
        int refused = 0;
        for (int n = 0; n < 6000; n++) {
            struct job j; job_random(&j);
            int flips = 1 + (int)rn(4);
            for (int f = 0; f < flips; f++) {
                uint64_t at = rn(j.len);
                if (rn(3) == 0) at = 16 + rn(j.len - 16 < 400 ? j.len - 16 : 400);
                j.blob[at] ^= (uint8_t)(1u << rn(8));
            }
            uint8_t *cf = j.blob + 16 + 24 * (1 + !!j.pop + !!j.ref);   /* where the configuration was placed */
            for (int b = 2; b < 8; b++) { cf[0x80 + b] = 0; cf[0x88 + b] = 0; }
            char what[48]; snprintf(what, sizeof what, "fuzz %d", n);
            struct outcome o = diff(&j, what);
            if (o.rc) refused++;
            job_free(&j);
        }
        printf("   %d of 6000 corrupted inputs refused, the rest ran; engine and model agree on every one\n", refused);
    }

    section("stage 2: optimisation quality (reported, separate from correctness)");
    {
        struct { const char *name; uint32_t fid; uint32_t L; double lo, hi, step; uint32_t gens; double goal; } q[] = {
            {"SPHERE L=10 [-5.12, 5.12]", 1, 10, -5.12, 5.12, 0.2, 300, 1e-2},
            {"ROSENBROCK L=5 [-2.048, 2.048]", 2, 5, -2.048, 2.048, 0.05, 1500, 1.0},
            {"RASTRIGIN L=5 [-5.12, 5.12]", 3, 5, -5.12, 5.12, 0.3, 600, 2.0},
            {"ACKLEY L=10 [-32.768, 32.768]", 4, 10, -32.768, 32.768, 0.5, 600, 0.5},
        };
        for (unsigned t = 0; t < sizeof q / sizeof *q; t++) {
            int hit = 0; double mean = 0;
            for (int seed = 0; seed < 10; seed++) {
                struct job j; job_base(&j, q[t].fid);
                j.gt = 4; j.ft = 2; j.L = q[t].L; j.P = 100; j.sel = 1; j.k = 3; j.E = 2; j.xm = 4; j.mm = 4;
                j.xr = 0x66666666u; j.mr = 0x80000000u / q[t].L; j.glim = q[t].gens; j.seed = 1000 + seed; j.sint = 0;
                j.lo = d2u(q[t].lo); j.hi = d2u(q[t].hi); j.step = d2u(q[t].step); cfg_make(&j); blob_make(&j);
                struct outcome o = run_one(ga_run, &j, outA, j.fid);
                double f = o.rc ? 1e99 : u2d(best_fitness(outA));
                mean += f / 10; if (f <= q[t].goal) hit++;
                job_free(&j);
            }
            printf("   %-34s P=100, %u generations: %d/10 seeds reach <= %g; mean best %.4g\n", q[t].name, q[t].gens, hit, q[t].goal, mean);
        }
        { /* TSP on a circle: the optimum is the circle */
            int hit = 0; double mean = 0; const uint32_t n = 16;
            for (int seed = 0; seed < 10; seed++) {
                struct job j; job_base(&j, 5); j.L = n; ref_tsp(&j, 0, 1);
                for (uint32_t a = 0; a < n; a++) for (uint32_t b = 0; b < n; b++) {
                    double ax = cos(2 * M_PI * a / n), ay = sin(2 * M_PI * a / n), bx = cos(2 * M_PI * b / n), by = sin(2 * M_PI * b / n);
                    w64(j.ref + 32 + 8 * (a * n + b), (uint64_t)llround(1000 * hypot(ax - bx, ay - by)));
                }
                j.P = 150; j.sel = 1; j.k = 3; j.E = 2; j.xm = 5; j.mm = 6; j.xr = 0x66666666u; j.mr = 0x40000000u; j.glim = 800;
                j.seed = 2000 + seed; j.sint = 0; cfg_make(&j); blob_make(&j);
                struct outcome o = run_one(ga_run, &j, outA, 5);
                int64_t f = o.rc ? 1 << 30 : (int64_t)best_fitness(outA), opt = (int64_t)n * (int64_t)r64(j.ref + 32 + 8);
                mean += (double)f / 10; if (f == opt) hit++;
                if (seed == 0) printf("   TSP circle n=16: optimum %ld\n", (long)opt);
                job_free(&j);
            }
            printf("   TSP circle n=16, OX1 + inversion, P=150, 800 generations: %d/10 seeds find the optimum; mean best %.1f\n", hit, mean);
        }
        { /* KNAPSACK against dynamic programming */
            int hit = 0; double gap = 0;
            for (int seed = 0; seed < 10; seed++) {
                struct job j; job_base(&j, 6); j.L = 40; ref_knap(&j, 0, 0);
                uint64_t total = 0;
                for (uint32_t i = 0; i < 40; i++) { uint64_t w = 5 + rn(40); total += w; w64(j.ref + 32 + 8 * i, w); w64(j.ref + 32 + 8 * (40 + i), w + rn(30)); }
                w64(j.ref + 16, total / 2);
                j.P = 150; j.sel = 1; j.k = 3; j.E = 2; j.xm = 3; j.mm = 1; j.mr = 0x80000000u / 40; j.glim = 400; j.seed = 3000 + seed; j.sint = 0;
                cfg_make(&j); blob_make(&j);
                struct outcome o = run_one(ga_run, &j, outA, 6);
                int64_t f = o.rc ? 0 : (int64_t)best_fitness(outA), opt = knap_opt(&j);
                if (f == opt) hit++;
                gap += (double)(opt - f) / (double)opt / 10;
                job_free(&j);
            }
            printf("   KNAPSACK n=40 (capacity half the weight), P=150, 400 generations: %d/10 seeds reach the DP optimum; mean gap %.2f%%\n", hit, 100 * gap);
        }
    }

    printf("RESULT pass=%d fail=%d\n", pass, fail);
    return fail != 0;
}
