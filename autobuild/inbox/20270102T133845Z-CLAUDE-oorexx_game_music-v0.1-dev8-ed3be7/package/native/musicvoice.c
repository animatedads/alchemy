/* musicvoice.c -- runs the trained parts of a singing voice (ONNX models) for src/MusicSinger.cls.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).  CPL 1.0.
   It knows nothing of singing: it opens models, gives them named inputs, runs them, hands back named outputs.
   What is sung, when and how is ooRexx's.  ONNX Runtime is not linked: mv_start opens the library it is told of.
   Numbers cross as doubles.  Every function answers 0 or more when all is well; -1: mv_why says why.
   Build: ORT_INCLUDE=folder-of-onnxruntime_c_api.h sh native/build.sh                                        */
#include <dlfcn.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <onnxruntime_c_api.h>
#define API __attribute__((visibility("default")))
#define MODELS 16
#define PORTS 16
#define ORT_NEEDED 17                    /* the oldest interface that has all that is used here */
typedef int64_t I;
typedef double D;
typedef struct { OrtSession *session; size_t ins, outs; char *in[PORTS], *out[PORTS]; OrtValue *give[PORTS], *got[PORTS]; } Model;
static const OrtApi *ort; static OrtEnv *env; static OrtMemoryInfo *memory; static OrtAllocator *allocator;
static Model model[MODELS]; static char why[600] = "";

static I no(const char *text) { snprintf(why, sizeof why, "%s", text); return -1; }
static int bad(OrtStatus *s) { if (!s) return 0; no(ort->GetErrorMessage(s)); ort->ReleaseStatus(s); return 1; }
static Model *at(I h) { if (!ort || h < 0 || h >= MODELS || !model[h].session) { no("there is no such model"); return NULL; } return &model[h]; }
static int port(char **names, size_t n, const char *name) { for (size_t i = 0; i < n; i++) if (!strcmp(names[i], name)) return (int)i; no(name); return -1; }

API I mv_version(void) { return 1; }
API I mv_why(char *o, I n) { snprintf(o, (size_t)n, "%s", why); return (I)strlen(o); }
API I mv_start(const char *library) {
    if (ort) return 0;
    void *l = dlopen(library, RTLD_NOW | RTLD_LOCAL);
    if (!l) return no(dlerror());
    const OrtApiBase *(*base)(void) = (const OrtApiBase *(*)(void))dlsym(l, "OrtGetApiBase");
    if (!base) return no("this is not ONNX Runtime");
    const OrtApi *a = base()->GetApi(ORT_NEEDED);
    if (!a) return no("this ONNX Runtime is too old");
    ort = a;
    if (bad(ort->CreateEnv(ORT_LOGGING_LEVEL_ERROR, "music", &env)) || bad(ort->CreateCpuMemoryInfo(OrtArenaAllocator, OrtMemTypeDefault, &memory))
        || bad(ort->GetAllocatorWithDefaultOptions(&allocator))) { ort = NULL; return -1; }
    if (bad(ort->DisableTelemetryEvents(env))) why[0] = 0;
    return 0; }
static void drop(OrtValue **v, size_t n) { for (size_t i = 0; i < n; i++) if (v[i]) { ort->ReleaseValue(v[i]); v[i] = NULL; } }
API I mv_close(I h) {
    Model *m = at(h); if (!m) return -1;
    drop(m->give, m->ins); drop(m->got, m->outs);
    for (size_t i = 0; i < m->ins; i++) allocator->Free(allocator, m->in[i]);
    for (size_t i = 0; i < m->outs; i++) allocator->Free(allocator, m->out[i]);
    ort->ReleaseSession(m->session); memset(m, 0, sizeof *m); return 0; }
API I mv_open(const char *file, I threads) {
    if (!ort) return no("mv_start first");
    int h = 0; while (h < MODELS && model[h].session) h++;
    if (h == MODELS) return no("too many models are open");
    Model *m = &model[h]; OrtSessionOptions *o;
    if (bad(ort->CreateSessionOptions(&o))) return -1;
    if (threads > 0 && bad(ort->SetIntraOpNumThreads(o, (int)threads))) { ort->ReleaseSessionOptions(o); return -1; }
    int failed = bad(ort->CreateSession(env, file, o, &m->session));
    ort->ReleaseSessionOptions(o);
    if (failed) { m->session = NULL; return -1; }
    size_t ins = 0, outs = 0;
    if (bad(ort->SessionGetInputCount(m->session, &ins)) || bad(ort->SessionGetOutputCount(m->session, &outs))) { mv_close(h); return -1; }
    if (ins > PORTS || outs > PORTS) { mv_close(h); return no("the model has more inputs or outputs than there is room for"); }
    for (; m->ins < ins; m->ins++) if (bad(ort->SessionGetInputName(m->session, m->ins, allocator, &m->in[m->ins]))) { mv_close(h); return -1; }
    for (; m->outs < outs; m->outs++) if (bad(ort->SessionGetOutputName(m->session, m->outs, allocator, &m->out[m->outs]))) { mv_close(h); return -1; }
    return h; }
API I mv_has(I h, const char *name) { Model *m = at(h); if (!m) return -1; return port(m->in, m->ins, name) >= 0; }
static void *room(Model *m, int p, const int64_t *shape, size_t rank, ONNXTensorElementDataType t) {
    void *to = NULL; drop(&m->give[p], 1);
    if (bad(ort->CreateTensorAsOrtValue(allocator, shape, rank, t, &m->give[p]))) return NULL;
    if (bad(ort->GetTensorMutableData(m->give[p], &to))) return NULL;
    return to; }
/* KIND 0 real, 1 whole, 2 yes or no.  WIDE 0: a row of N; 1 or more: N rows of WIDE; -1: one number, no row */
API I mv_put(I h, const char *name, const D *a, I n, I wide, I kind) {
    Model *m = at(h); if (!m) return -1;
    int p = port(m->in, m->ins, name); if (p < 0) return -1;
    int64_t shape[3] = { 1, n, wide }; I all = wide > 0 ? n * wide : wide < 0 ? 1 : n;
    void *to = room(m, p, shape, wide > 0 ? 3 : wide < 0 ? 0 : 2, kind == 0 ? ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT : kind == 1 ? ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64 : ONNX_TENSOR_ELEMENT_DATA_TYPE_BOOL);
    if (!to) return -1;
    for (I i = 0; i < all; i++) { if (kind == 0) ((float *)to)[i] = (float)a[i]; else if (kind == 1) ((int64_t *)to)[i] = llround(a[i]); else ((uint8_t *)to)[i] = a[i] != 0; }
    return 0; }
/* the same row of WIDE numbers N times: who is singing */
API I mv_same(I h, const char *name, const D *row, I n, I wide) {
    Model *m = at(h); if (!m) return -1;
    int p = port(m->in, m->ins, name); if (p < 0) return -1;
    int64_t shape[3] = { 1, n, wide }; float *to = room(m, p, shape, 3, ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT);
    if (!to) return -1;
    for (I i = 0; i < n; i++) for (I j = 0; j < wide; j++) *to++ = (float)row[j];
    return 0; }
/* what one model said is what the next is told; it is moved, not copied */
API I mv_pass(I from, const char *out, I h, const char *name) {
    Model *a = at(from), *m = at(h); if (!a || !m) return -1;
    int q = port(a->out, a->outs, out), p = port(m->in, m->ins, name); if (q < 0 || p < 0) return -1;
    if (!a->got[q]) return no("that model has not been run");
    drop(&m->give[p], 1); m->give[p] = a->got[q]; a->got[q] = NULL; return 0; }
API I mv_run(I h) {
    Model *m = at(h); if (!m) return -1;
    for (size_t i = 0; i < m->ins; i++) if (!m->give[i]) { snprintf(why, sizeof why, "the input %s has not been given", m->in[i]); return -1; }
    drop(m->got, m->outs);
    int failed = bad(ort->Run(m->session, NULL, (const char *const *)m->in, (const OrtValue *const *)m->give, m->ins, (const char *const *)m->out, m->outs, m->got));
    drop(m->give, m->ins);
    return failed ? -1 : 0; }
static I items(OrtValue *v) { OrtTensorTypeAndShapeInfo *t; size_t n = 0; if (bad(ort->GetTensorTypeAndShape(v, &t))) return -1;
    ONNXTensorElementDataType k = ONNX_TENSOR_ELEMENT_DATA_TYPE_UNDEFINED; int failed = bad(ort->GetTensorShapeElementCount(t, &n)) || bad(ort->GetTensorElementType(t, &k));
    ort->ReleaseTensorTypeAndShapeInfo(t); if (failed) return -1;
    return k == ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT ? (I)n : no("that output is not of real numbers"); }
API I mv_size(I h, const char *name) { Model *m = at(h); if (!m) return -1; int q = port(m->out, m->outs, name); if (q < 0) return -1;
    return m->got[q] ? items(m->got[q]) : no("that model has not been run"); }
API I mv_take(I h, const char *name, D *o, I n) {
    I have = mv_size(h, name); if (have < 0) return -1;
    if (have < n) n = have;
    Model *m = at(h); float *from; if (bad(ort->GetTensorMutableData(m->got[port(m->out, m->outs, name)], (void **)&from))) return -1;
    for (I i = 0; i < n; i++) o[i] = from[i];
    return n; }
/* a file of 32-bit reals, low byte first */
API I mv_reals(const char *file, D *o, I n) {
    FILE *f = fopen(file, "rb"); if (!f) return no("the file cannot be read");
    I i = 0; float x; while (i < n && fread(&x, 4, 1, f) == 1) o[i++] = x;
    fclose(f); return i; }
