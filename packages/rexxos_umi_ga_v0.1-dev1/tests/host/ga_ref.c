/* ga_ref.c -- an independent reference model of the rexxos_umi_ga dev1 contract (docs/formats.md), in plain C.
   Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Model: Claude (Opus 5.5), 15 Dec 2026.
   Written from the contract, not from ga_core.asm: the qualification compares the two byte for byte.  This is a test
   oracle only; it is never part of the guest. */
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

enum { CONFIG = 1, POPULATION = 2 };
#define FAIL(r, d) do { c->reason = (r); c->detail = (d); goto refused; } while (0)

struct st {
    uint64_t P, L, W, E, k, sel, xm, mr, xr, maxim, glim, elim, policy, sint, oflags, island, gen, evals, nextid;
    int64_t target;
    uint64_t *cur, *nxt, *curid, *nxtid; int64_t *curf, *nxtf; uint32_t *order;
    uint64_t lastmask, rng[4];
};
static int better(const struct st *s, int64_t x, int64_t y) { return s->maxim ? x > y : x < y; }
static uint64_t *gen_at(const struct st *s, uint64_t *pop, uint64_t i) { return pop + i * s->W; }

static uint64_t a64(uint64_t x) { return (x + 63) & ~63ull; }

static void summary(const struct st *s, int64_t *best, int64_t *worst, uint64_t *besti, u128 *sum) {
    *best = *worst = s->curf[0]; *besti = 0; *sum = 0;
    for (uint64_t i = 0; i < s->P; i++) {
        int64_t f = s->curf[i];
        *sum += (u128)(__int128)f;
        if (better(s, f, *best)) { *best = f; *besti = i; }
        if (better(s, *worst, f)) *worst = f;
    }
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

static void bitset(uint64_t *g, uint64_t i, int v) { if (v) g[i / 64] |= 1ull << (i % 64); else g[i / 64] &= ~(1ull << (i % 64)); }
static int bitget(const uint64_t *g, uint64_t i) { return (g[i / 64] >> (i % 64)) & 1; }

int ref_run(struct ga_ctx *c) {
    struct st s; memset(&s, 0, sizeof s);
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
    for (uint64_t j = 0; j < cnt; j++) if (id[j] >= 3) FAIL(20, id[j]);
    if (!seen[CONFIG]) FAIL(2, 1);
    const uint8_t *cfgp = 0, *pop = 0; uint64_t cfglen = 0, poplen = 0;
    for (uint64_t j = 0; j < cnt; j++) {
        if (id[j] == CONFIG) { cfgp = in + off[j]; cfglen = len[j]; }
        if (id[j] == POPULATION) { pop = in + off[j]; poplen = len[j]; }
    }
    /* 2. config */
    if (cfglen < 8 || memcmp(cfgp, "GACF", 4)) FAIL(3, 0);
    if (rd16(cfgp + 4) != 1) FAIL(1, 4);
    if (rd16(cfgp + 6) != 256 || cfglen != 256) FAIL(3, 6);
    uint8_t cfg[256]; memcpy(cfg, cfgp, 256);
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
    if (v >= 2 && v <= 5) FAIL(20, 0x54);
    if (v != 1) FAIL(4, 0x54);
    v = rd32(cfg + 0x58); if (v < 1 || v > 16777216) FAIL(3, 0x58); s.L = v;
    v = rd32(cfg + 0x5C);
    if (v >= 2 && v <= 32) FAIL(20, 0x5C);
    if (v != 1) FAIL(3, 0x5C);
    v = rd32(cfg + 0x60); if (v > 1) FAIL(3, 0x60); s.maxim = v;
    v = rd32(cfg + 0x64); if (v < 1 || v > 3) FAIL(3, 0x64); s.sel = v;
    v = rd32(cfg + 0x68);
    if (s.sel == 1) { if (v < 2 || v > 64 || v > s.P) FAIL(3, 0x68); s.k = v; } else if (v) FAIL(3, 0x68);
    v = rd32(cfg + 0x6C); if (v < 1 || v > 3 || (v == 1 && s.L < 2)) FAIL(3, 0x6C); s.xm = v;
    if (rd32(cfg + 0x70) != 1) FAIL(3, 0x70);
    v = rd32(cfg + 0x74); if (v >= s.P) FAIL(3, 0x74); s.E = v;
    v = rd32(cfg + 0x78); if (v > 0x80000000u) FAIL(3, 0x78); s.mr = v;
    v = rd32(cfg + 0x7C); if (v > 0x80000000u) FAIL(3, 0x7C); s.xr = v;
    v = rd32(cfg + 0xB4); if (v > 7 || !(v & 3)) FAIL(3, 0xB4); s.policy = v;
    s.glim = rd64(cfg + 0x80); if (!(s.policy & 1) && s.glim) FAIL(3, 0x80);
    s.elim = rd64(cfg + 0x88);
    if (s.policy & 2) { if (s.elim < s.P) FAIL(17, 0x88); } else if (s.elim) FAIL(3, 0x88);
    s.target = (int64_t)rd64(cfg + 0xB8); if (!(s.policy & 4) && s.target) FAIL(3, 0xB8);
    v = rd32(cfg + 0x98); if (v < 1 || v > 2) FAIL(3, 0x98);
    if (rd32(cfg + 0x9C)) FAIL(20, 0x9C);
    if (rd32(cfg + 0xA0)) FAIL(20, 0xA0);
    if (rd32(cfg + 0xA4)) FAIL(20, 0xA4);
    uint64_t memlimit = rd64(cfg + 0xA8); if (!memlimit) FAIL(3, 0xA8);
    v = rd32(cfg + 0xB0); if (!(v & 1)) FAIL(7, 0xB0); if (v > 15) FAIL(3, 0xB0);
    v = rd32(cfg + 0xC0); if (v == 2) FAIL(20, 0xC0); if (v != 1) FAIL(3, 0xC0);
    v = rd32(cfg + 0xC4); if (v > 1) FAIL(3, 0xC4); s.oflags = v;
    s.sint = rd32(cfg + 0xC8);
    for (uint32_t i = 0xCC; i < 256; i++) if (cfg[i]) FAIL(3, i);
    s.island = rd64(cfg + 0x08);
    s.W = (s.L + 63) / 64;
    uint64_t G = 8 * s.W;
    s.lastmask = s.L % 64 ? (1ull << (s.L % 64)) - 1 : ~0ull;
    /* 3. population header */
    if (pop) {
        if (poplen < 64 || memcmp(pop, "GAPO", 4)) FAIL(4, 0);
        if (rd16(pop + 4) != 1) FAIL(4, 4);
        if (rd16(pop + 6) != 64) FAIL(4, 6);
        if (rd32(pop + 8) != 1) FAIL(4, 8);
        if (rd32(pop + 12) != s.L) FAIL(4, 12);
        if (rd32(pop + 16) != s.P) FAIL(4, 16);
        if (rd32(pop + 20) != G) FAIL(4, 20);
        if (rd32(pop + 24) != 1) FAIL(4, 24);
        if (rd32(pop + 28) > 1) FAIL(4, 28);
        for (int i = 48; i < 64; i++) if (pop[i]) FAIL(4, 48);
        if (poplen != 64 + s.P * (16 + G)) FAIL(4, 0);
    }
    /* 4. arena, written plainly in 128 bits */
    u128 need = 4096 + 2 * (u128)a64(s.P * G) + 4 * (u128)a64(8 * s.P) + 2 * (u128)a64(4 * s.P) + a64(G);
    uint64_t lim = memlimit < c->arena_len ? memlimit : c->arena_len;
    if (need > lim) FAIL(6, 0xA8);
    u128 maxgen = ~(u128)0 >> 64;          /* 2^64 - 1 */
    if (s.policy & 1) maxgen = s.glim;
    if (s.policy & 2) { u128 e = (s.elim - s.P) / (s.P - s.E); if (e < maxgen) maxgen = e; }
    u128 recs = 1 + (s.sint ? maxgen / s.sint + 1 : 0);
    if (recs > ~0ull) FAIL(19, 0);
    uint64_t ndir = 3 + s.oflags;
    u128 outneed = 16 + 24 * ndir + 64 + 64 + G + 32 + 48 * recs + (s.oflags ? 64 + (u128)s.P * (16 + G) : 0);
    if (outneed > c->out_cap) FAIL(19, 0);
    /* the model allocates its own memory; the requirement above is the contract's */
    s.cur = calloc(s.P, G); s.nxt = calloc(s.P, G); s.curid = calloc(s.P, 8); s.nxtid = calloc(s.P, 8);
    s.curf = calloc(s.P, 8); s.nxtf = calloc(s.P, 8); s.order = calloc(s.P, 4);
    uint64_t *scratch = calloc(1, G);
    r_seed(s.rng, rd64(cfg + 0x90));
    /* 5. generation 0 */
    if (pop) {
        uint64_t prev = 0;
        for (uint64_t r = 0; r < s.P; r++) {
            const uint8_t *rec = pop + 64 + r * (16 + G);
            uint64_t idv = rd64(rec);
            memcpy(gen_at(&s, s.cur, r), rec + 16, G);
            if (!idv || idv == ~0ull || idv <= prev || (gen_at(&s, s.cur, r)[s.W - 1] & ~s.lastmask)) {
                c->reason = 4; c->detail = (uint32_t)(64 + r * (16 + G)); goto freed;
            }
            s.curid[r] = prev = idv;
        }
        s.nextid = prev + 1;
    } else {
        for (uint64_t i = 0; i < s.P; i++) {
            for (uint64_t w = 0; w < s.W; w++) gen_at(&s, s.cur, i)[w] = r_next(s.rng);
            gen_at(&s, s.cur, i)[s.W - 1] &= s.lastmask;
            s.curid[i] = i + 1;
        }
        s.nextid = s.P + 1;
    }
    memset(c->out, 0, (size_t)outneed);
    uint8_t *out = c->out;
    uint64_t srec = 16 + 24 * ndir + 64 + 64 + G + 32, scount = 0, lastsg = ~0ull;
#define RECORD() do { int64_t b_, w_; uint64_t i_; u128 sum_; summary(&s, &b_, &w_, &i_, &sum_); \
        uint8_t *p_ = out + srec + 48 * scount++; wr64(p_, s.gen); wr64(p_ + 8, s.evals); wr64(p_ + 16, (uint64_t)b_); \
        wr64(p_ + 24, (uint64_t)w_); wr64(p_ + 32, (uint64_t)sum_); wr64(p_ + 40, (uint64_t)(sum_ >> 64)); lastsg = s.gen; } while (0)
    for (uint64_t i = 0; i < s.P; i++) { int64_t f = 0; for (uint64_t b = 0; b < s.L; b++) f += bitget(gen_at(&s, s.cur, i), b); s.curf[i] = f; }
    s.evals = s.P;
    if (s.sint) RECORD();
    uint32_t term;
    for (;;) {
        int64_t best, worst; uint64_t besti; u128 sum;
        summary(&s, &best, &worst, &besti, &sum);
        term = 0;
        if ((s.policy & 1) && s.gen >= s.glim) term |= 1;
        if ((s.policy & 2) && s.evals + (s.P - s.E) > s.elim) term |= 2;
        if ((s.policy & 4) && (s.maxim ? best >= s.target : best <= s.target)) term |= 4;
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
            if (r_chance(s.rng, (uint32_t)s.xr)) {
                if (s.xm == 3) {
                    for (uint64_t w = 0; w < s.W; w++) {
                        uint64_t m = r_next(s.rng), x = (pa[w] & m) | (pb[w] & ~m), y = (pb[w] & m) | (pa[w] & ~m);
                        if (w == s.W - 1) { x &= s.lastmask; y &= s.lastmask; }
                        c1[w] = x; c2[w] = y;
                    }
                } else {
                    uint64_t p, q;
                    if (s.xm == 1) { p = 1 + r_uniform(s.rng, s.L - 1); q = s.L; }
                    else { p = r_uniform(s.rng, s.L); q = r_uniform(s.rng, s.L); if (p > q) { uint64_t t = p; p = q; q = t; } }
                    /* bit by bit: deliberately not the engine's word masks */
                    memset(c1, 0, G); memset(c2, 0, G);
                    for (uint64_t bit = 0; bit < s.L; bit++) {
                        int inside = bit >= p && bit < q;
                        bitset(c1, bit, inside ? bitget(pb, bit) : bitget(pa, bit));
                        bitset(c2, bit, inside ? bitget(pa, bit) : bitget(pb, bit));
                    }
                }
            } else { memcpy(c1, pa, G); memcpy(c2, pb, G); }
            for (uint64_t bit = 0; bit < s.L; bit++) if (r_chance(s.rng, (uint32_t)s.mr)) c1[bit / 64] ^= 1ull << (bit % 64);
            for (uint64_t bit = 0; bit < s.L; bit++) if (r_chance(s.rng, (uint32_t)s.mr)) c2[bit / 64] ^= 1ull << (bit % 64);
            s.nxtid[i] = s.nextid++;
            if (i + 1 < s.P) s.nxtid[i + 1] = s.nextid++;
        }
        for (uint64_t i = s.E; i < s.P; i++) { int64_t f = 0; for (uint64_t bit = 0; bit < s.L; bit++) f += bitget(gen_at(&s, s.nxt, i), bit); s.nxtf[i] = f; }
        { uint64_t *t = s.cur; s.cur = s.nxt; s.nxt = t; } { int64_t *t = s.curf; s.curf = s.nxtf; s.nxtf = t; }
        { uint64_t *t = s.curid; s.curid = s.nxtid; s.nxtid = t; }
        s.evals += s.P - s.E; s.gen++;
        if (s.sint && s.gen % s.sint == 0) RECORD();
    }
    if (s.gen != lastsg) RECORD();
    /* output */
    {
        int64_t best, worst; uint64_t besti; u128 sum;
        summary(&s, &best, &worst, &besti, &sum);
        uint64_t cur = 16 + 24 * ndir;
        memcpy(out, "GADR", 4); wr16(out + 4, 1); wr16(out + 6, (uint16_t)ndir);
        uint8_t *d = out + cur;
        memcpy(d, "GAST", 4); wr16(d + 4, 1); wr16(d + 6, 64); wr32(d + 8, 1); wr32(d + 12, term);
        wr64(d + 16, s.gen); wr64(d + 24, s.evals); wr64(d + 32, s.island); wr64(d + 40, s.nextid);
        wr32(out + 16, 0x106); wr64(out + 24, cur); wr64(out + 32, 64); cur += 64;
        d = out + cur;
        memcpy(d, "GARS", 4); wr16(d + 4, 1); wr16(d + 6, 64); wr32(d + 8, 1); wr32(d + 12, (uint32_t)s.L);
        wr32(d + 16, 1); wr32(d + 20, 1); wr64(d + 24, s.curid[besti]); wr64(d + 32, s.gen); wr64(d + 40, (uint64_t)best);
        memcpy(d + 64, gen_at(&s, s.cur, besti), G);
        wr32(out + 40, 0x101); wr64(out + 48, cur); wr64(out + 56, 64 + G); cur += 64 + G;
        d = out + cur;
        memcpy(d, "GASS", 4); wr16(d + 4, 1); wr16(d + 6, 32); wr32(d + 8, 48); wr32(d + 12, (uint32_t)scount);
        wr32(out + 64, 0x102); wr64(out + 72, cur); wr64(out + 80, 32 + 48 * scount); cur += 32 + 48 * scount;
        if (s.oflags) {
            d = out + cur; memset(d, 0, 64);
            memcpy(d, "GAPO", 4); wr16(d + 4, 1); wr16(d + 6, 64); wr32(d + 8, 1); wr32(d + 12, (uint32_t)s.L);
            wr32(d + 16, (uint32_t)s.P); wr32(d + 20, (uint32_t)G); wr32(d + 24, 1); wr32(d + 28, 1);
            wr64(d + 32, s.island); wr64(d + 40, s.gen);
            for (uint64_t i = 0; i < s.P; i++) {
                uint8_t *rec = d + 64 + i * (16 + G);
                wr64(rec, s.curid[i]); wr64(rec + 8, (uint64_t)s.curf[i]); memcpy(rec + 16, gen_at(&s, s.cur, i), G);
            }
            wr32(out + 88, 0x104); wr64(out + 96, cur); wr64(out + 104, 64 + s.P * (16 + G)); cur += 64 + s.P * (16 + G);
        }
        wr64(out + 8, cur);
        c->out_len = cur; c->generations = s.gen; c->evaluations = s.evals; c->termination = term;
    }
freed:
    free(s.cur); free(s.nxt); free(s.curid); free(s.nxtid); free(s.curf); free(s.nxtf); free(s.order); free(scratch);
    if (c->reason) goto refused;
    return 0;
refused:
    if (c->out) memset(c->out, 0, c->out_cap);
    c->out_len = 0;
    return (int)c->reason;
}
