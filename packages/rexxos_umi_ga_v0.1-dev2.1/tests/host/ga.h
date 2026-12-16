/* ga.h -- rexxos_umi_ga dev2: C view of the native engine's interface (src/ga_core.asm).
   Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Engine and tests: Claude (Opus 5.5), 15 Dec 2026. */
#ifndef GA_H
#define GA_H
#include <stdint.h>
#include <stddef.h>

struct ga_ctx {
    const uint8_t *in;  uint64_t in_len;      /* job input: slot directory first */
    uint8_t *arena;     uint64_t arena_len;   /* 64-byte aligned */
    uint8_t *out;       uint64_t out_cap;
    uint64_t out_len;                         /* set by the engine */
    const uint8_t *job; uint64_t job_len;     /* the envelope's job token */
    uint64_t generations, evaluations;
    uint32_t reason, detail, termination;
    uint32_t fitness;                         /* dev2: built-in fitness id (docs/formats-dev2.md 1); 0 = GA.ONEMAX */
};
_Static_assert(offsetof(struct ga_ctx, job) == 56 && offsetof(struct ga_ctx, reason) == 88 &&
               offsetof(struct ga_ctx, termination) == 96 && offsetof(struct ga_ctx, fitness) == 100, "ctx layout = ga_core.asm");

/* the native engine */
int ga_run(struct ga_ctx *);
void ga_rng_seed(uint64_t s[4], uint64_t seed);
uint64_t ga_rng_next(uint64_t s[4]);
uint64_t ga_rng_uniform(uint64_t s[4], uint64_t n);
int ga_rng_chance(uint64_t s[4], uint32_t q31);
int64_t ga_onemax(const uint64_t *g, uint64_t W);
void ga_exchange(const uint64_t *a, const uint64_t *b, uint64_t *c1, uint64_t *c2, uint64_t W, uint64_t p, uint64_t q);
void ga_cross_uniform(uint64_t s[4], const uint64_t *a, const uint64_t *b, uint64_t *c1, uint64_t *c2, uint64_t W,
                      uint64_t lastmask);
void ga_mutate_bits(uint64_t s[4], uint64_t *g, uint32_t q31, uint64_t L);
uint64_t ga_required_arena(uint64_t P, uint64_t G);
double ga_unit(uint64_t s[4]);
double ga_cos2pi(double x);
double ga_exp(double x);
extern const char ga_module_version[];

/* the independent C reference model (tests/host/ga_ref.c), written from docs/formats.md */
int ref_run(struct ga_ctx *);

/* guest arena: [8 MiB, 32 MiB) of the µMI's 32 MiB RAM; the hosted runs use the same size */
#define GA_ARENA_BYTES (24u * 1048576u)
#define GA_OUT_BYTES   (8u * 1048576u)

static const char *const ga_reason_name[] = {
    "OK", "UNSUPPORTED_PROTOCOL_VERSION", "MISSING_REQUIRED_SLOT", "INVALID_CONFIGURATION",
    "INVALID_GENOME_REPRESENTATION", "POPULATION_SIZE_OVERFLOW", "ARENA_EXHAUSTION", "UNSUPPORTED_PROCESSOR_PROFILE",
    "INVALID_EXECUTABLE_MODULE", "FITNESS_ABI_MISMATCH", "FITNESS_EXECUTION_FAILURE", "INVALID_FITNESS_RESULT",
    "CHECKPOINT_INCOMPATIBILITY", "CHECKPOINT_INTEGRITY_FAILURE", "MIGRATION_INCOMPATIBILITY",
    "GEOGRAPHIC_PLACEMENT_REFUSAL", "PROVIDER_FAILURE", "EXECUTION_BUDGET_EXHAUSTION", "INVALID_SLOT_DIRECTORY",
    "OUTPUT_CAPACITY_EXCEEDED", "UNSUPPORTED_IN_THIS_RELEASE", "INVALID_REFERENCE_DATA"};

/* dev2: built-in fitness entries, by ctx id */
static const char *const ga_fitness_entry[] = {"GA.ONEMAX", "GA.SPHERE", "GA.ROSENBROCK", "GA.RASTRIGIN", "GA.ACKLEY",
                                               "GA.TSP", "GA.KNAPSACK"};
/* the C model's own cos2pi and exp (tests compare them with the engine's) */
double ref_cos2pi(double x);
double ref_exp(double x);
#endif
