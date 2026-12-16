/* ga_ref.c -- an independent reference model of the rexxos_umi_ga contract (docs/formats.md, docs/formats-dev2.md),
   in plain C.  Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Model: Claude (Opus 5.5), 15-16 Dec 2026.
   Written from the contract, not from ga_core.asm: the qualification compares the two byte for byte.  It uses
   different algorithms where the contract allows (bit-by-bit binary operators, qsort ordering, a linear rank
   search, a list-built OX1, 128-bit sizing).  Compiled with -ffp-contract=off: every double operation is one IEEE
   operation in the contract's order.  A test oracle only; never part of the guest. */
#include "ga.h"
#include <stdlib.h>
#include <string.h>

typedef unsigned __int128 u128;
static uint64_t rd64(const uint8_t *p) { uint64_t v; memcpy(&v, p, 8); return v; }
static uint32_t rd32(const uint8_t *p) { uint32_t v; memcpy(&v, p, 4); return v; }
static uint16_t rd16(const uint8_t *p) { uint16_t v; memcpy(&v, p, 2); return v; }
static void wr64(uint8_t *p, uint64_t v) { memcpy(p, &v, 8); }
static void wr32(uint8_t *p, uint32_t v) { memcpy(p, &v, 4); }
static void wr16(uint8_t *p, uint16_t v) { memcpy(p, &v, 2); }
static uint64_t rotl(uint64_t x, int k) { return (x << k) | (x >> (64 - k)); }
static double u2d(uint64_t u) { double d; memcpy(&d, &u, 8); return d; }
static uint64_t d2u(double d) { uint64_t u; memcpy(&u, &d, 8); return u; }
static int finite_bits(uint64_t u) { return ((u >> 52) & 0x7FF) != 0x7FF; }

/* Vigna's published xoshiro256** and splitmix64 */
static uint64_t r_next(uint64_t s[4]) {
    uint64_t result = rotl(s[1] * 5, 7) * 9, t = s[1] << 17;
    s[2] ^= s[0]; s[3] ^= s[1]; s[1] ^= s[2]; s[0] ^= s[3]; s[2] ^= t; s[3] = rotl(s[3], 45);
    return result;
}
static void r_seed(uint64_t s[4], uint64_t x) {
    for (int i = 0; i < 4; i++) {
        uint64_t z = (x += 0x9e3779b97f4a7c15ull);
        z = (z ^ (z >> 30)) * 0xbf58476d1ce4e5b9ull; z = (z ^ (z >> 27)) * 0x94d049bb133111ebull;
        s[i] = z ^ (z >> 31);
    }
}
static uint64_t r_uniform(uint64_t s[4], uint64_t n) {
    uint64_t t = (0 - n) % n, r;
    do r = r_next(s); while (r < t);
    return r % n;
}
static int r_chance(uint64_t s[4], uint32_t q) { return (r_next(s) >> 33) < q; }
static double r_unit(uint64_t s[4]) { return (double)(r_next(s) >> 11) * 0x1p-53; }

/* ---- the contract's numerical functions (docs/formats-dev2.md 8) ---- */
static const uint64_t COSC[8] = {0xBFE0000000000000, 0x3FA5555555555555, 0xBF56C16C16C16C17, 0x3EFA01A01A01A01A,
                                 0xBE927E4FB7789F5C, 0x3E21EED8EFF8D898, 0xBDA93974A8C07C9D, 0x3D2AE7F3E733B81F};
static const uint64_t SINS[8] = {0xBFC5555555555555, 0x3F81111111111111, 0xBF2A01A01A01A01A, 0x3EC71DE3A556C734,
                                 0xBE5AE64567F544E4, 0x3DE6124613A86D09, 0xBD6AE7F3E733B81F, 0x3CE952C77030AD4A};
static const uint64_t EXPE[13] = {0x3FF0000000000000, 0x3FE0000000000000, 0x3FC5555555555555, 0x3FA5555555555555,
                                  0x3F81111111111111, 0x3F56C16C16C16C17, 0x3F2A01A01A01A01A, 0x3EFA01A01A01A01A,
                                  0x3EC71DE3A556C734, 0x3E927E4FB7789F5C, 0x3E5AE64567F544E4, 0x3E21EED8EFF8D898,
                                  0x3DE6124613A86D09};
static double nearest(double x) { return __builtin_rint(x); }   /* ties to even (default rounding mode) */
double ref_cos2pi(double x) {
    double k = nearest(x), t = x - k;
    double qd = nearest(t * 4.0);
    long q = (long)qd;
    double r = t - qd * 0.25;
    double th = r * u2d(0x401921FB54442D18), z = th * th;
    double C = u2d(COSC[7]);
    for (int i = 6; i >= 0; i--) { C = C * z; C = C + u2d(COSC[i]); }
    C = C * z; C = 1.0 + C;
    double S = u2d(SINS[7]);
    for (int i = 6; i >= 0; i--) { S = S * z; S = S + u2d(SINS[i]); }
    S = S * z; S = S * th; S = th + S;
    switch (q & 3) { case 0: return C; case 1: return -S; case 2: return -C; default: return S; }
}
double ref_exp(double x) {
    if (x < -708.0) return 0.0;
    double kd = nearest(x * u2d(0x3FF71547652B82FE));
    long k = (long)kd;
    double r = x - kd * u2d(0x3FE62E42FEE00000);
    r = r - kd * u2d(0x3DEA39EF35793C76);
    double p = u2d(EXPE[12]);
    for (int j = 11; j >= 0; j--) { p = p * r; p = p + u2d(EXPE[j]); }
    p = p * r; p = p + 1.0;
    return p * u2d((uint64_t)(k + 1023) << 52);
}

#define FAIL(r, d) do { c->reason = (r); c->detail = (d); goto refused; } while (0)

struct st {
    uint64_t P, L, W, E, k, sel, xm, mm, mr, xr, maxim, glim, elim, policy, sint, oflags, island, gen, evals, nextid;
    uint64_t ver, gt, ft, fid, elem;
    int64_t lo, hi, step;                     /* integer genomes */
    double flo, fhi, fstep, span;             /* double genomes */
    uint64_t target;                          /* bits */
    uint64_t *cur, *nxt, *curid, *nxtid; uint64_t *curf, *nxtf; uint32_t *order;
    uint64_t lastmask, rng[4];
    uint8_t *ref; uint64_t cap;
};
static int better(const struct st *s, uint64_t x, uint64_t y) {
    if (s->ft == 2) return s->maxim ? u2d(x) > u2d(y) : u2d(x) < u2d(y);
    return s->maxim ? (int64_t)x > (int64_t)y : (int64_t)x < (int64_t)y;
}
static uint64_t *gen_at(const struct st *s, uint64_t *pop, uint64_t i) { return pop + i * s->W; }
static uint64_t a64(uint64_t x) { return (x + 63) & ~63ull; }
static int bitget(const uint64_t *g, uint64_t i) { return (g[i / 64] >> (i % 64)) & 1; }
static void bitset(uint64_t *g, uint64_t i, int v) { if (v) g[i / 64] |= 1ull << (i % 64); else g[i / 64] &= ~(1ull << (i % 64)); }
static double fclamp(const struct st *s, double x) { if (x < s->flo) x = s->flo; if (x > s->fhi) x = s->fhi; return x; }
static int64_t iclamp(const struct st *s, int64_t x) { if (x < s->lo) x = s->lo; if (x > s->hi) x = s->hi; return x; }

static void summary(const struct st *s, uint64_t *best, uint64_t *worst, uint64_t *besti, uint64_t *slo, uint64_t *shi) {
    *best = *worst = s->curf[0]; *besti = 0;
    u128 sum = 0; double fs = 0.0;
    for (uint64_t i = 0; i < s->P; i++) {
        uint64_t f = s->curf[i];
        sum += (u128)(__int128)(int64_t)f;
        fs = fs + u2d(f);
        if (better(s, f, *best)) { *best = f; *besti = i; }
        if (better(s, *worst, f)) *worst = f;
    }
    if (s->ft == 2) { *slo = d2u(fs); *shi = 0; } else { *slo = (uint64_t)sum; *shi = (uint64_t)(sum >> 64); }
}

static const struct st *sort_s;
static int sort_cmp(const void *x, const void *y) {          /* best first, then by index: a total order */
    uint32_t i = *(const uint32_t *)x, j = *(const uint32_t *)y;
    if (better(sort_s, sort_s->curf[i], sort_s->curf[j])) return -1;
    if (better(sort_s, sort_s->curf[j], sort_s->curf[i])) return 1;
    return i < j ? -1 : i > j;
}
static void sort_order(struct st *s) {
    for (uint64_t i = 0; i < s->P; i++) s->order[i] = (uint32_t)i;
    sort_s = s; qsort(s->order, s->P, 4, sort_cmp);
}

static uint64_t select_parent(struct st *s) {
    if (s->sel == 1) {
        uint64_t best = r_uniform(s->rng, s->P);
        for (uint64_t t = 1; t < s->k; t++) { uint64_t c = r_uniform(s->rng, s->P); if (better(s, s->curf[c], s->curf[best])) best = c; }
        return best;
    }
    if (s->sel == 3) return r_uniform(s->rng, s->P);
    uint64_t u = r_uniform(s->rng, s->P * (s->P + 1) / 2), r = 0;
    while ((r + 1) * (r + 2) / 2 <= u) r++;                  /* deliberately the plain linear search */
    return s->order[s->P - 1 - r];
}

/* ---- fitness (docs/formats-dev2.md 8) ---- */
static uint64_t fitness(const struct st *s, const uint64_t *g) {
    uint64_t L = s->L;
    switch (s->fid) {
    case 0: { int64_t f = 0; for (uint64_t b = 0; b < L; b++) f += bitget(g, b); return (uint64_t)f; }
    case 6: {
        const int64_t *w = (const int64_t *)(s->ref + 32), *v = w + L; int64_t wt = 0, val = 0;
        for (uint64_t b = 0; b < L; b++) if (bitget(g, b)) { wt += w[b]; val += v[b]; }
        return (uint64_t)(wt <= (int64_t)s->cap ? val : (int64_t)s->cap - wt);
    }
    case 5: {
        const int64_t *d = (const int64_t *)(s->ref + 32); int64_t sum = 0;
        for (uint64_t i = 0; i < L; i++) sum += d[g[i] * L + g[(i + 1) % L]];
        return (uint64_t)sum;
    }
    case 1:
        if (s->gt != 4) { int64_t sum = 0; for (uint64_t i = 0; i < L; i++) sum += (int64_t)g[i] * (int64_t)g[i]; return (uint64_t)sum; }
        else { double sum = 0.0; for (uint64_t i = 0; i < L; i++) { double x = u2d(g[i]); sum = sum + x * x; } return d2u(sum); }
    case 2: {
        double sum = 0.0;
        for (uint64_t i = 0; i + 1 < L; i++) {
            double xi = u2d(g[i]), xj = u2d(g[i + 1]);
            double a = xj - xi * xi; a = a * a; a = 100.0 * a;
            double b = 1.0 - xi; b = b * b; a = a + b; sum = sum + a;
        }
        return d2u(sum);
    }
    case 3: {
        double sum = 10.0 * (double)L;
        for (uint64_t i = 0; i < L; i++) {
            double x = u2d(g[i]), cc = ref_cos2pi(x); cc = 10.0 * cc;
            double t = x * x; t = t - cc; sum = sum + t;
        }
        return d2u(sum);
    }
    default: {
        double s1 = 0.0, s2 = 0.0;
        for (uint64_t i = 0; i < L; i++) { double x = u2d(g[i]); s1 = s1 + x * x; s2 = s2 + ref_cos2pi(x); }
        double n = (double)L;
        double t1 = __builtin_sqrt(s1 / n); t1 = -0.2 * t1; t1 = ref_exp(t1); t1 = -20.0 * t1;
        double t2 = ref_exp(s2 / n);
        double f = t1 - t2; f = f + 20.0; f = f + u2d(0x4005BF0A8B145769);
        return d2u(f);
    }
    }
}

/* ---- generation 0 ---- */
static void init_candidate(struct st *s, uint64_t *g) {
    uint64_t L = s->L;
    switch (s->gt) {
    case 1:
        for (uint64_t w = 0; w < s->W; w++) g[w] = r_next(s->rng);
        g[s->W - 1] &= s->lastmask; break;
    case 2: case 3:
        for (uint64_t i = 0; i < L; i++) g[i] = (uint64_t)s->lo + r_uniform(s->rng, (uint64_t)(s->hi - s->lo) + 1);
        break;
    case 4:
        for (uint64_t i = 0; i < L; i++) { double x = r_unit(s->rng) * s->span; x = s->flo + x; g[i] = d2u(fclamp(s, x)); }
        break;
    case 5:
        for (uint64_t i = 0; i < L; i++) g[i] = i;
        for (uint64_t i = L - 1; i >= 1; i--) { uint64_t j = r_uniform(s->rng, i + 1), t = g[i]; g[i] = g[j]; g[j] = t; }
        break;
    }
}

/* ---- OX1, built from a list of the fill parent's remaining elements ---- */
static void ox_child(const struct st *s, const uint64_t *keep, const uint64_t *fill, uint64_t *out, uint64_t p, uint64_t q) {
    uint64_t L = s->L;
    char *in = calloc(L, 1); uint64_t *rest = malloc(L * 8), nrest = 0;
    for (uint64_t i = p; i < q; i++) { out[i] = keep[i]; in[keep[i]] = 1; }
    for (uint64_t k = 0; k < L; k++) { uint64_t v = fill[(q + k) % L]; if (!in[v]) rest[nrest++] = v; }
    for (uint64_t k = 0; k < nrest; k++) out[(q + k) % L] = rest[k];
    free(in); free(rest);
}

static void crossover(struct st *s, const uint64_t *pa, const uint64_t *pb, uint64_t *c1, uint64_t *c2) {
    uint64_t L = s->L, G = 8 * s->W;
    if (s->xm == 3) {
        if (!s->elem) {
            for (uint64_t w = 0; w < s->W; w++) {
                uint64_t m = r_next(s->rng), x = (pa[w] & m) | (pb[w] & ~m), y = (pb[w] & m) | (pa[w] & ~m);
                if (w == s->W - 1) { x &= s->lastmask; y &= s->lastmask; }
                c1[w] = x; c2[w] = y;
            }
        } else {
            for (uint64_t i = 0; i < L; i++) {
                int fromA = (int)(r_next(s->rng) >> 63);
                c1[i] = fromA ? pa[i] : pb[i]; c2[i] = fromA ? pb[i] : pa[i];
            }
        }
        return;
    }
    if (s->xm == 4) {
        if (s->gt == 4) {
            double al = r_unit(s->rng);
            for (uint64_t i = 0; i < L; i++) {
                double a = u2d(pa[i]), b = u2d(pb[i]);
                double d = b - a, x = al * d; x = a + x;
                double e = a - b, y = al * e; y = b + y;
                c1[i] = d2u(fclamp(s, x)); c2[i] = d2u(fclamp(s, y));
            }
        } else {
            for (uint64_t i = 0; i < L; i++) {
                int64_t sum = (int64_t)pa[i] + (int64_t)pb[i], f = sum >> 1;   /* arithmetic shift: floor */
                c1[i] = (uint64_t)f; c2[i] = (uint64_t)(sum - f);
            }
        }
        return;
    }
    uint64_t p, q;
    if (s->xm == 1) { p = 1 + r_uniform(s->rng, L - 1); q = L; }
    else { p = r_uniform(s->rng, L); q = r_uniform(s->rng, L); if (p > q) { uint64_t t = p; p = q; q = t; } }
    if (s->xm == 5) { ox_child(s, pa, pb, c1, p, q); ox_child(s, pb, pa, c2, p, q); return; }
    if (!s->elem) {
        /* bit by bit: deliberately not the engine's word masks */
        memset(c1, 0, G); memset(c2, 0, G);
        for (uint64_t bit = 0; bit < L; bit++) {
            int inside = bit >= p && bit < q;
            bitset(c1, bit, inside ? bitget(pb, bit) : bitget(pa, bit));
            bitset(c2, bit, inside ? bitget(pa, bit) : bitget(pb, bit));
        }
    } else {
        for (uint64_t i = 0; i < L; i++) { int inside = i >= p && i < q; c1[i] = inside ? pb[i] : pa[i]; c2[i] = inside ? pa[i] : pb[i]; }
    }
}

static void mutate(struct st *s, uint64_t *g) {
    uint64_t L = s->L;
    switch (s->mm) {
    case 1:
        for (uint64_t bit = 0; bit < L; bit++) if (r_chance(s->rng, (uint32_t)s->mr)) g[bit / 64] ^= 1ull << (bit % 64);
        break;
    case 2:
        for (uint64_t i = 0; i < L; i++)
            if (r_chance(s->rng, (uint32_t)s->mr)) g[i] = (uint64_t)s->lo + r_uniform(s->rng, (uint64_t)(s->hi - s->lo) + 1);
        break;
    case 3:
        for (uint64_t i = 0; i < L; i++)
            if (r_chance(s->rng, (uint32_t)s->mr)) {
                int64_t d = (int64_t)r_uniform(s->rng, 2 * (uint64_t)s->step + 1) - s->step;
                g[i] = (uint64_t)iclamp(s, (int64_t)g[i] + d);
            }
        break;
    case 4:
        for (uint64_t i = 0; i < L; i++)
            if (r_chance(s->rng, (uint32_t)s->mr)) {
                double u = r_unit(s->rng), t = u * 2.0; t = t - 1.0; t = t * s->fstep;
                double x = u2d(g[i]); x = x + t; g[i] = d2u(fclamp(s, x));
            }
        break;
    case 5:
        for (uint64_t i = 0; i < L; i++)
            if (r_chance(s->rng, (uint32_t)s->mr)) { uint64_t j = r_uniform(s->rng, L), t = g[i]; g[i] = g[j]; g[j] = t; }
        break;
    case 6:
        if (r_chance(s->rng, (uint32_t)s->mr)) {
            uint64_t p = r_uniform(s->rng, L), q = r_uniform(s->rng, L);
            if (p > q) { uint64_t t = p; p = q; q = t; }
            while (p < q) { uint64_t t = g[p]; g[p] = g[q]; g[q] = t; p++; q--; }
        }
        break;
    }
}

/* the type checks on one genome of a supplied population */
static int genome_ok(const struct st *s, const uint64_t *g) {
    uint64_t L = s->L;
    switch (s->gt) {
    case 1: return !(g[s->W - 1] & ~s->lastmask);
    case 2: case 3: for (uint64_t i = 0; i < L; i++) if ((int64_t)g[i] < s->lo || (int64_t)g[i] > s->hi) return 0; return 1;
    case 4: for (uint64_t i = 0; i < L; i++) { if (!finite_bits(g[i])) return 0; double x = u2d(g[i]); if (x < s->flo || x > s->fhi) return 0; } return 1;
    default: {
        char *seen = calloc(L, 1); int ok = 1;
        for (uint64_t i = 0; i < L && ok; i++) { if (g[i] >= L || seen[g[i]]) ok = 0; else seen[g[i]] = 1; }
        free(seen); return ok;
    }
    }
}

int ref_run(struct ga_ctx *c) {
    struct st s; memset(&s, 0, sizeof s);
    uint8_t *refcopy = 0; uint64_t *scratch = 0;
    c->out_len = c->generations = c->evaluations = 0; c->reason = c->detail = c->termination = 0;
    if (!c->arena || ((uintptr_t)c->arena & 63) || c->arena_len < 4096) FAIL(6, 0);
    const uint8_t *in = c->in; uint64_t n = c->in_len;
    /* 1. directory */
    if (n < 16 || memcmp(in, "GADR", 4)) FAIL(18, 0);
    if (rd16(in + 4) != 1) FAIL(18, 4);
    uint64_t cnt = rd16(in + 6);
    if (cnt < 1 || cnt > 16 || 16 + 24 * cnt > n) FAIL(18, 6);
    if (rd64(in + 8) != n) FAIL(18, 8);
    uint64_t dirlen = 16 + 24 * cnt, off[16], len[16]; uint32_t id[16]; int seen[8] = {0};
    for (uint64_t j = 0; j < cnt; j++) {
        const uint8_t *e = in + 16 + 24 * j; uint32_t eo = (uint32_t)(16 + 24 * j);
        id[j] = rd32(e); off[j] = rd64(e + 8); len[j] = rd64(e + 16);
        if (rd32(e + 4) || id[j] < 1 || id[j] > 7 || seen[id[j]] || off[j] % 8 || off[j] < dirlen || !len[j] ||
            off[j] + len[j] < off[j] || off[j] + len[j] > n) FAIL(18, eo);
        seen[id[j]] = 1;
        for (uint64_t k = 0; k < j; k++)
            if (!(off[j] + len[j] <= off[k] || off[k] + len[k] <= off[j])) FAIL(18, eo);
    }
    for (uint64_t j = 0; j < cnt; j++) if (id[j] >= 3 && id[j] != 4) FAIL(20, id[j]);
    if (!seen[1]) FAIL(2, 1);
    const uint8_t *cfgp = 0, *pop = 0, *ref = 0; uint64_t cfglen = 0, poplen = 0, reflen = 0;
    for (uint64_t j = 0; j < cnt; j++) {
        if (id[j] == 1) { cfgp = in + off[j]; cfglen = len[j]; }
        if (id[j] == 2) { pop = in + off[j]; poplen = len[j]; }
        if (id[j] == 4) { ref = in + off[j]; reflen = len[j]; }
    }
    /* 2. config */
    if (cfglen < 8 || memcmp(cfgp, "GACF", 4)) FAIL(3, 0);
    s.ver = rd16(cfgp + 4);
    if (s.ver != 1 && s.ver != 2) FAIL(1, 4);
    if (rd16(cfgp + 6) != 256 || cfglen != 256) FAIL(3, 6);
    uint8_t cfg[256]; memcpy(cfg, cfgp, 256);
    int v2 = s.ver == 2;
    if (c->job_len < 1 || c->job_len > 64) FAIL(3, 0x10);
    for (uint64_t i = 0; i < 64; i++) {
        if (i < c->job_len) { if (c->job[i] < 33 || c->job[i] > 126 || cfg[0x10 + i] != c->job[i]) FAIL(3, 0x10); }
        else if (cfg[0x10 + i]) FAIL(3, 0x10);
    }
    uint32_t v = rd32(cfg + 0x50);
    if (v < 2) FAIL(3, 0x50);
    if (v > 16777216) FAIL(5, 0x50);
    s.P = v;
    v = rd32(cfg + 0x54);
    if (!v2) { if (v >= 2 && v <= 5) FAIL(20, 0x54); if (v != 1) FAIL(4, 0x54); }
    else if (v < 1 || v > 5) FAIL(4, 0x54);
    s.gt = v; s.elem = v != 1;
    v = rd32(cfg + 0x58);
    { uint32_t max = s.gt == 1 ? 16777216u : 1048576u, min = s.gt == 5 ? 2 : 1; if (v < min || v > max) FAIL(3, 0x58); }
    s.L = v;
    v = rd32(cfg + 0x5C);
    if (v >= 2 && v <= 32) FAIL(20, 0x5C);
    if (v != 1) FAIL(3, 0x5C);
    v = rd32(cfg + 0x60); if (v > 1) FAIL(3, 0x60); s.maxim = v;
    v = rd32(cfg + 0x64); if (v < 1 || v > 3) FAIL(3, 0x64); s.sel = v;
    v = rd32(cfg + 0x68);
    if (s.sel == 1) { if (v < 2 || v > 64 || v > s.P) FAIL(3, 0x68); s.k = v; } else if (v) FAIL(3, 0x68);
    v = rd32(cfg + 0x6C);
    {
        int ok = v >= 1 && v <= 5;
        if (ok) ok = s.gt == 1 ? v <= 3 : s.gt == 5 ? v == 5 : v <= 4;
        if (!ok || (v == 1 && s.L < 2)) FAIL(3, 0x6C);
    }
    s.xm = v;
    v = rd32(cfg + 0x70);
    {
        int ok = s.gt == 1 ? v == 1 : s.gt == 4 ? v == 4 : s.gt == 5 ? (v == 5 || v == 6) : (v == 2 || v == 3);
        if (!ok) FAIL(3, 0x70);
    }
    s.mm = v;
    v = rd32(cfg + 0x74); if (v >= s.P) FAIL(3, 0x74); s.E = v;
    v = rd32(cfg + 0x78); if (v > 0x80000000u) FAIL(3, 0x78); s.mr = v;
    v = rd32(cfg + 0x7C); if (v > 0x80000000u) FAIL(3, 0x7C); s.xr = v;
    v = rd32(cfg + 0xB4); if (v > 7 || !(v & 3)) FAIL(3, 0xB4); s.policy = v;
    s.glim = rd64(cfg + 0x80); if (!(s.policy & 1) && s.glim) FAIL(3, 0x80);
    s.elim = rd64(cfg + 0x88);
    if (s.policy & 2) { if (s.elim < s.P) FAIL(17, 0x88); } else if (s.elim) FAIL(3, 0x88);
    s.target = rd64(cfg + 0xB8);
    if (!(s.policy & 4)) { if (s.target) FAIL(3, 0xB8); }
    else if (v2 && rd32(cfg + 0xC0) == 2 && !finite_bits(s.target)) FAIL(3, 0xB8);
    v = rd32(cfg + 0x98); if (v < 1 || v > 2) FAIL(3, 0x98);
    if (rd32(cfg + 0x9C)) FAIL(20, 0x9C);
    if (rd32(cfg + 0xA0)) FAIL(20, 0xA0);
    if (rd32(cfg + 0xA4)) FAIL(20, 0xA4);
    uint64_t memlimit = rd64(cfg + 0xA8); if (!memlimit) FAIL(3, 0xA8);
    v = rd32(cfg + 0xB0); if (!(v & 1)) FAIL(7, 0xB0); if (v > 15) FAIL(3, 0xB0);
    v = rd32(cfg + 0xC0);
    if (v == 2 && !v2) FAIL(20, 0xC0);
    if (v != 1 && v != 2) FAIL(3, 0xC0);
    s.ft = v;
    v = rd32(cfg + 0xC4); if (v > 1) FAIL(3, 0xC4); s.oflags = v;
    s.sint = rd32(cfg + 0xC8);
    if (v2) {
        uint64_t lo = rd64(cfg + 0xD0), hi = rd64(cfg + 0xD8), st = rd64(cfg + 0xE0);
        const int64_t M = 0x3FFFFFFFFFFFFFFFll;
        if (s.gt == 1 || s.gt == 5) { if (lo) FAIL(3, 0xD0); if (hi) FAIL(3, 0xD8); if (st) FAIL(3, 0xE0); }
        else if (s.gt == 2 || s.gt == 3) {
            if (s.gt == 2) { if (lo > (uint64_t)M) FAIL(3, 0xD0); if (hi > (uint64_t)M || hi < lo) FAIL(3, 0xD8); }
            else {
                if ((int64_t)lo < -M || (int64_t)lo > M) FAIL(3, 0xD0);
                if ((int64_t)hi < -M || (int64_t)hi > M || (int64_t)hi < (int64_t)lo) FAIL(3, 0xD8);
            }
            if (s.mm == 3) { if (st < 1 || st > (1ull << 61)) FAIL(3, 0xE0); } else if (st) FAIL(3, 0xE0);
            s.lo = (int64_t)lo; s.hi = (int64_t)hi; s.step = (int64_t)st;
        } else {
            double dl = u2d(lo), dh = u2d(hi), ds = u2d(st);
            if (!finite_bits(lo) || __builtin_fabs(dl) > 1048576.0) FAIL(3, 0xD0);
            if (!finite_bits(hi) || __builtin_fabs(dh) > 1048576.0 || dh < dl) FAIL(3, 0xD8);
            if (s.mm == 4) { if (!finite_bits(st) || !(ds > 0.0) || ds > 1048576.0) FAIL(3, 0xE0); } else if (st) FAIL(3, 0xE0);
            s.flo = dl; s.fhi = dh; s.fstep = ds; s.span = dh - dl;
        }
        for (uint32_t i = 0xCC; i < 0xD0; i++) if (cfg[i]) FAIL(3, i);
        for (uint32_t i = 0xE8; i < 256; i++) if (cfg[i]) FAIL(3, i);
    } else {
        for (uint32_t i = 0xCC; i < 256; i++) if (cfg[i]) FAIL(3, i);
    }
    s.island = rd64(cfg + 0x08);
    if (s.elem) { s.W = s.L; s.lastmask = ~0ull; }
    else { s.W = (s.L + 63) / 64; s.lastmask = s.L % 64 ? (1ull << (s.L % 64)) - 1 : ~0ull; }
    uint64_t G = 8 * s.W;
    /* 3. fitness compatibility */
    s.fid = c->fitness;
    if (!v2) { if (s.fid != 0) FAIL(9, 4); }
    else {
        if (s.fid > 6) FAIL(8, 0);
        switch (s.fid) {
        case 0:
            if (s.gt != 1) FAIL(9, 0x54);
            if (s.ft != 1) FAIL(9, 0xC0);
            break;
        case 1:
            if (s.gt < 2 || s.gt > 4) FAIL(9, 0x54);
            if (s.ft != (s.gt == 4 ? 2u : 1u)) FAIL(9, 0xC0);
            if (s.gt != 4) {
                if (s.lo < -1048576 || s.lo > 1048576) FAIL(3, 0xD0);
                if (s.hi < -1048576 || s.hi > 1048576) FAIL(3, 0xD8);
            }
            break;
        case 2: case 3: case 4:
            if (s.gt != 4) FAIL(9, 0x54);
            if (s.ft != 2) FAIL(9, 0xC0);
            if (s.fid == 2 && s.L < 2) FAIL(3, 0x58);
            break;
        case 5:
            if (s.gt != 5) FAIL(9, 0x54);
            if (s.ft != 1) FAIL(9, 0xC0);
            break;
        case 6:
            if (s.gt != 1) FAIL(9, 0x54);
            if (s.ft != 1) FAIL(9, 0xC0);
            if (s.L > 1048576) FAIL(3, 0x58);
            break;
        }
    }
    {
        int needs = s.fid == 5 || s.fid == 6;
        if (needs && !ref) FAIL(2, 4);
        if (!needs && ref) FAIL(9, 4);
    }
    /* 4. reference header */
    if (ref) {
        uint32_t kind = s.fid == 5 ? 1 : 2;
        if (reflen < 32 || memcmp(ref, "GARF", 4)) FAIL(21, 0);
        if (rd16(ref + 4) != 1) FAIL(21, 4);
        if (rd16(ref + 6) != 32) FAIL(21, 6);
        if (rd32(ref + 8) != kind) FAIL(21, 8);
        if (rd32(ref + 12) != s.L) FAIL(21, 12);
        s.cap = rd64(ref + 16);
        if (kind == 1 ? s.cap != 0 : s.cap > (1ull << 62)) FAIL(21, 16);
        if (rd64(ref + 24)) FAIL(21, 24);
        u128 want = 32 + (kind == 1 ? (u128)8 * s.L * s.L : (u128)16 * s.L);
        if (want != reflen) FAIL(21, 0);
    }
    /* 5. population header */
    if (pop) {
        if (poplen < 64 || memcmp(pop, "GAPO", 4)) FAIL(4, 0);
        if (rd16(pop + 4) != 1) FAIL(4, 4);
        if (rd16(pop + 6) != 64) FAIL(4, 6);
        if (rd32(pop + 8) != s.gt) FAIL(4, 8);
        if (rd32(pop + 12) != s.L) FAIL(4, 12);
        if (rd32(pop + 16) != s.P) FAIL(4, 16);
        if (rd32(pop + 20) != G) FAIL(4, 20);
        if (rd32(pop + 24) != s.ft) FAIL(4, 24);
        if (rd32(pop + 28) > 1) FAIL(4, 28);
        for (int i = 48; i < 64; i++) if (pop[i]) FAIL(4, 48);
        if (poplen != 64 + s.P * (16 + G)) FAIL(4, 0);
    }
    /* 6. arena, written plainly in 128 bits; output capacity */
    u128 need = 4096 + 2 * (u128)a64(s.P * G) + 4 * (u128)a64(8 * s.P) + 2 * (u128)a64(4 * s.P) + a64(G);
    if (s.gt == 5) need += a64(G);
    if (ref) need += a64(reflen);
    uint64_t lim = memlimit < c->arena_len ? memlimit : c->arena_len;
    if (need > lim) FAIL(6, 0xA8);
    u128 maxgen = ~(u128)0 >> 64;
    if (s.policy & 1) maxgen = s.glim;
    if (s.policy & 2) { u128 e = (s.elim - s.P) / (s.P - s.E); if (e < maxgen) maxgen = e; }
    u128 recs = 1 + (s.sint ? maxgen / s.sint + 1 : 0);
    if (recs > ~0ull) FAIL(19, 0);
    uint64_t ndir = 3 + s.oflags;
    u128 outneed = 16 + 24 * ndir + 64 + 64 + G + 32 + 48 * recs + (s.oflags ? 64 + (u128)s.P * (16 + G) : 0);
    if (outneed > c->out_cap) FAIL(19, 0);
    /* 7. reference elements, on a private copy */
    if (ref) {
        refcopy = malloc(reflen); memcpy(refcopy, ref, reflen); s.ref = refcopy;
        const int64_t *el = (const int64_t *)(refcopy + 32);
        uint64_t total = s.fid == 5 ? s.L * s.L : 2 * s.L;
        for (uint64_t i = 0; i < total; i++) {
            int bad = el[i] < 0 || el[i] > (1ll << 40);
            if (s.fid == 5 && i / s.L == i % s.L && el[i] != 0) bad = 1;
            if (bad) { free(refcopy); FAIL(21, (uint32_t)(32 + 8 * i)); }
        }
    }
    /* the model allocates its own memory; the requirement above is the contract's */
    s.cur = calloc(s.P, G); s.nxt = calloc(s.P, G); s.curid = calloc(s.P, 8); s.nxtid = calloc(s.P, 8);
    s.curf = calloc(s.P, 8); s.nxtf = calloc(s.P, 8); s.order = calloc(s.P, 4);
    scratch = calloc(1, G);
    r_seed(s.rng, rd64(cfg + 0x90));
    /* 8. generation 0 */
    if (pop) {
        uint64_t prev = 0;
        for (uint64_t r = 0; r < s.P; r++) {
            const uint8_t *rec = pop + 64 + r * (16 + G);
            uint64_t idv = rd64(rec);
            memcpy(gen_at(&s, s.cur, r), rec + 16, G);
            if (!idv || idv == ~0ull || idv <= prev || !genome_ok(&s, gen_at(&s, s.cur, r))) {
                c->reason = 4; c->detail = (uint32_t)(64 + r * (16 + G)); goto freed;
            }
            s.curid[r] = prev = idv;
        }
        s.nextid = prev + 1;
    } else {
        for (uint64_t i = 0; i < s.P; i++) { s.curid[i] = i + 1; init_candidate(&s, gen_at(&s, s.cur, i)); }
        s.nextid = s.P + 1;
    }
    memset(c->out, 0, (size_t)outneed);
    uint8_t *out = c->out;
    uint64_t srec = 16 + 24 * ndir + 64 + 64 + G + 32, scount = 0, lastsg = ~0ull;
#define RECORD() do { uint64_t b_, w_, i_, lo_, hi_; summary(&s, &b_, &w_, &i_, &lo_, &hi_); \
        uint8_t *p_ = out + srec + 48 * scount++; wr64(p_, s.gen); wr64(p_ + 8, s.evals); wr64(p_ + 16, b_); \
        wr64(p_ + 24, w_); wr64(p_ + 32, lo_); wr64(p_ + 40, hi_); lastsg = s.gen; } while (0)
#define EVAL(pop_, f_, i_) do { uint64_t fv_ = fitness(&s, gen_at(&s, pop_, i_)); \
        if (s.ft == 2 && !finite_bits(fv_)) { c->reason = 11; c->detail = 0; goto freed; } f_[i_] = fv_; } while (0)
    for (uint64_t i = 0; i < s.P; i++) EVAL(s.cur, s.curf, i);
    s.evals = s.P;
    if (s.sint) RECORD();
    uint32_t term;
    for (;;) {
        uint64_t best, worst, besti, slo, shi;
        summary(&s, &best, &worst, &besti, &slo, &shi);
        term = 0;
        if ((s.policy & 1) && s.gen >= s.glim) term |= 1;
        if ((s.policy & 2) && s.evals + (s.P - s.E) > s.elim) term |= 2;
        if (s.policy & 4) {
            int meets = s.ft == 2 ? (s.maxim ? u2d(best) >= u2d(s.target) : u2d(best) <= u2d(s.target))
                                  : (s.maxim ? (int64_t)best >= (int64_t)s.target : (int64_t)best <= (int64_t)s.target);
            if (meets) term |= 4;
        }
        if (term) break;
        if (s.E || s.sel == 2) sort_order(&s);
        for (uint64_t e = 0; e < s.E; e++) {
            uint32_t src = s.order[e];
            memcpy(gen_at(&s, s.nxt, e), gen_at(&s, s.cur, src), G);
            s.nxtf[e] = s.curf[src]; s.nxtid[e] = s.curid[src];
        }
        for (uint64_t i = s.E; i < s.P; i += 2) {
            uint64_t a = select_parent(&s), b = select_parent(&s);
            uint64_t *pa = gen_at(&s, s.cur, a), *pb = gen_at(&s, s.cur, b);
            uint64_t *c1 = gen_at(&s, s.nxt, i), *c2 = i + 1 < s.P ? gen_at(&s, s.nxt, i + 1) : scratch;
            if (r_chance(s.rng, (uint32_t)s.xr)) crossover(&s, pa, pb, c1, c2);
            else { memcpy(c1, pa, G); memcpy(c2, pb, G); }
            mutate(&s, c1); mutate(&s, c2);
            s.nxtid[i] = s.nextid++;
            if (i + 1 < s.P) s.nxtid[i + 1] = s.nextid++;
        }
        for (uint64_t i = s.E; i < s.P; i++) EVAL(s.nxt, s.nxtf, i);
        { uint64_t *t = s.cur; s.cur = s.nxt; s.nxt = t; } { uint64_t *t = s.curf; s.curf = s.nxtf; s.nxtf = t; }
        { uint64_t *t = s.curid; s.curid = s.nxtid; s.nxtid = t; }
        s.evals += s.P - s.E; s.gen++;
        if (s.sint && s.gen % s.sint == 0) RECORD();
    }
    if (s.gen != lastsg) RECORD();
    {
        uint64_t best, worst, besti, slo, shi;
        summary(&s, &best, &worst, &besti, &slo, &shi);
        uint64_t cur = 16 + 24 * ndir;
        memcpy(out, "GADR", 4); wr16(out + 4, 1); wr16(out + 6, (uint16_t)ndir);
        uint8_t *d = out + cur;
        memcpy(d, "GAST", 4); wr16(d + 4, 1); wr16(d + 6, 64); wr32(d + 8, 1); wr32(d + 12, term);
        wr64(d + 16, s.gen); wr64(d + 24, s.evals); wr64(d + 32, s.island); wr64(d + 40, s.nextid);
        wr32(out + 16, 0x106); wr64(out + 24, cur); wr64(out + 32, 64); cur += 64;
        d = out + cur;
        memcpy(d, "GARS", 4); wr16(d + 4, 1); wr16(d + 6, 64); wr32(d + 8, (uint32_t)s.gt); wr32(d + 12, (uint32_t)s.L);
        wr32(d + 16, 1); wr32(d + 20, (uint32_t)s.ft); wr64(d + 24, s.curid[besti]); wr64(d + 32, s.gen); wr64(d + 40, best);
        memcpy(d + 64, gen_at(&s, s.cur, besti), G);
        wr32(out + 40, 0x101); wr64(out + 48, cur); wr64(out + 56, 64 + G); cur += 64 + G;
        d = out + cur;
        memcpy(d, "GASS", 4); wr16(d + 4, 1); wr16(d + 6, 32); wr32(d + 8, 48); wr32(d + 12, (uint32_t)scount);
        wr32(out + 64, 0x102); wr64(out + 72, cur); wr64(out + 80, 32 + 48 * scount); cur += 32 + 48 * scount;
        if (s.oflags) {
            d = out + cur; memset(d, 0, 64);
            memcpy(d, "GAPO", 4); wr16(d + 4, 1); wr16(d + 6, 64); wr32(d + 8, (uint32_t)s.gt); wr32(d + 12, (uint32_t)s.L);
            wr32(d + 16, (uint32_t)s.P); wr32(d + 20, (uint32_t)G); wr32(d + 24, (uint32_t)s.ft); wr32(d + 28, 1);
            wr64(d + 32, s.island); wr64(d + 40, s.gen);
            for (uint64_t i = 0; i < s.P; i++) {
                uint8_t *rec = d + 64 + i * (16 + G);
                wr64(rec, s.curid[i]); wr64(rec + 8, s.curf[i]); memcpy(rec + 16, gen_at(&s, s.cur, i), G);
            }
            wr32(out + 88, 0x104); wr64(out + 96, cur); wr64(out + 104, 64 + s.P * (16 + G)); cur += 64 + s.P * (16 + G);
        }
        wr64(out + 8, cur);
        c->out_len = cur; c->generations = s.gen; c->evaluations = s.evals; c->termination = term;
    }
freed:
    free(s.cur); free(s.nxt); free(s.curid); free(s.nxtid); free(s.curf); free(s.nxtf); free(s.order); free(scratch);
    free(refcopy);
    if (c->reason) goto refused;
    return 0;
refused:
    if (c->out) memset(c->out, 0, c->out_cap);
    c->out_len = 0;
    return (int)c->reason;
}
