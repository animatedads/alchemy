/*----------------------------------------------------------------------------*/
/* ood3d.c -- ooDialog 3D renderer core.  See ood3d.h.                       */
/*                                                                            */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.5).                          */
/* Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.  CPL 1.0.          */
/*----------------------------------------------------------------------------*/
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <math.h>
#include <stdint.h>

#define SOKOL_GFX_IMPL
#include "sokol_gfx.h"
#define SOKOL_SHAPE_IMPL
#include "util/sokol_shape.h"
#include "ood3d.h"

/*============================================================ state ========*/

#define MAXID      1000000
#define MAXLIGHTS  4
enum { MAT_UNLIT = 0, MAT_LIT = 1, MAT_WIRE = 2 };
enum { PROJ_PERSP = 0, PROJ_ORTHO = 1, PROJ_RAW = 2 };

typedef struct {
  int used;
  sg_buffer vb, ib, lb;          /* vertices (pos+normal), triangle and line indices */
  int nv, ni, nl;
  float* pos;                    /* CPU positions, 3 per vertex, for picking */
  uint32_t* idx;                 /* CPU triangle indices */
  float bmin[3], bmax[3];
} Mesh;

typedef struct { int used; int kind; float col[4]; float shin; } Mat;
typedef struct { int used; int mesh, mat, vis; float m[16]; } Node;
typedef struct {
  int used; int proj;
  float fovy, znear, zfar, oh;   /* PERSP: fovy degrees; ORTHO: visible height */
  float view[16], rawproj[16];
  float clear[4];
} View;

typedef struct { float col[4]; float vec[4]; } Light;   /* col.a = on; vec.w = 0 dir, 1 point */

typedef struct {
  int ready;
  Mesh* mesh; int nmesh;
  Mat*  mat;  int nmat;
  Node* node; int nnode;
  View* view; int nview;
  Light light[MAXLIGHTS];
  float ambient[4];
  sg_shader shd;
  sg_pipeline pip_tri, pip_line;
  char out[16384]; int outlen;
  char log[512];
} State;

static State S;

/*============================================================ tables =======*/

static void* grow(void* arr, int* cap, size_t sz, int id) {
  if (id < *cap) return arr;
  int n = *cap ? *cap : 64;
  while (n <= id) n *= 2;
  char* a = (char*)realloc(arr, (size_t)n * sz);
  if (!a) return NULL;
  memset(a + (size_t)(*cap) * sz, 0, (size_t)(n - *cap) * sz);
  *cap = n;
  return a;
}
#define SLOT(T, arr, cap, id) \
  ((id) < 1 || (id) > MAXID ? NULL : \
   ((arr) = (T*)grow((arr), &(cap), sizeof(T), (id))) ? &(arr)[id] : NULL)
#define FIND(arr, cap, id) ((id) >= 1 && (id) < (cap) && (arr)[id].used ? &(arr)[id] : NULL)

/*============================================================ maths ========*/
/* Column-major 4x4: element (row r, column c) is m[c*4 + r]. */

static void m_ident(float* m) { memset(m, 0, 16 * sizeof(float)); m[0] = m[5] = m[10] = m[15] = 1.0f; }

static void m_mul(float* r, const float* a, const float* b) {
  float t[16];
  for (int c = 0; c < 4; c++)
    for (int rr = 0; rr < 4; rr++) {
      float s = 0.0f;
      for (int k = 0; k < 4; k++) s += a[k * 4 + rr] * b[c * 4 + k];
      t[c * 4 + rr] = s;
    }
  memcpy(r, t, sizeof t);
}

static int m_inv(float* r, const float* m) {
  float inv[16], det;
  inv[0] = m[5]*m[10]*m[15] - m[5]*m[11]*m[14] - m[9]*m[6]*m[15] + m[9]*m[7]*m[14] + m[13]*m[6]*m[11] - m[13]*m[7]*m[10];
  inv[4] = -m[4]*m[10]*m[15] + m[4]*m[11]*m[14] + m[8]*m[6]*m[15] - m[8]*m[7]*m[14] - m[12]*m[6]*m[11] + m[12]*m[7]*m[10];
  inv[8] = m[4]*m[9]*m[15] - m[4]*m[11]*m[13] - m[8]*m[5]*m[15] + m[8]*m[7]*m[13] + m[12]*m[5]*m[11] - m[12]*m[7]*m[9];
  inv[12] = -m[4]*m[9]*m[14] + m[4]*m[10]*m[13] + m[8]*m[5]*m[14] - m[8]*m[6]*m[13] - m[12]*m[5]*m[10] + m[12]*m[6]*m[9];
  inv[1] = -m[1]*m[10]*m[15] + m[1]*m[11]*m[14] + m[9]*m[2]*m[15] - m[9]*m[3]*m[14] - m[13]*m[2]*m[11] + m[13]*m[3]*m[10];
  inv[5] = m[0]*m[10]*m[15] - m[0]*m[11]*m[14] - m[8]*m[2]*m[15] + m[8]*m[3]*m[14] + m[12]*m[2]*m[11] - m[12]*m[3]*m[10];
  inv[9] = -m[0]*m[9]*m[15] + m[0]*m[11]*m[13] + m[8]*m[1]*m[15] - m[8]*m[3]*m[13] - m[12]*m[1]*m[11] + m[12]*m[3]*m[9];
  inv[13] = m[0]*m[9]*m[14] - m[0]*m[10]*m[13] - m[8]*m[1]*m[14] + m[8]*m[2]*m[13] + m[12]*m[1]*m[10] - m[12]*m[2]*m[9];
  inv[2] = m[1]*m[6]*m[15] - m[1]*m[7]*m[14] - m[5]*m[2]*m[15] + m[5]*m[3]*m[14] + m[13]*m[2]*m[7] - m[13]*m[3]*m[6];
  inv[6] = -m[0]*m[6]*m[15] + m[0]*m[7]*m[14] + m[4]*m[2]*m[15] - m[4]*m[3]*m[14] - m[12]*m[2]*m[7] + m[12]*m[3]*m[6];
  inv[10] = m[0]*m[5]*m[15] - m[0]*m[7]*m[13] - m[4]*m[1]*m[15] + m[4]*m[3]*m[13] + m[12]*m[1]*m[7] - m[12]*m[3]*m[5];
  inv[14] = -m[0]*m[5]*m[14] + m[0]*m[6]*m[13] + m[4]*m[1]*m[14] - m[4]*m[2]*m[13] - m[12]*m[1]*m[6] + m[12]*m[2]*m[5];
  inv[3] = -m[1]*m[6]*m[11] + m[1]*m[7]*m[10] + m[5]*m[2]*m[11] - m[5]*m[3]*m[10] - m[9]*m[2]*m[7] + m[9]*m[3]*m[6];
  inv[7] = m[0]*m[6]*m[11] - m[0]*m[7]*m[10] - m[4]*m[2]*m[11] + m[4]*m[3]*m[10] + m[8]*m[2]*m[7] - m[8]*m[3]*m[6];
  inv[11] = -m[0]*m[5]*m[11] + m[0]*m[7]*m[9] + m[4]*m[1]*m[11] - m[4]*m[3]*m[9] - m[8]*m[1]*m[7] + m[8]*m[3]*m[5];
  inv[15] = m[0]*m[5]*m[10] - m[0]*m[6]*m[9] - m[4]*m[1]*m[10] + m[4]*m[2]*m[9] + m[8]*m[1]*m[6] - m[8]*m[2]*m[5];
  det = m[0]*inv[0] + m[1]*inv[4] + m[2]*inv[8] + m[3]*inv[12];
  if (fabsf(det) < 1e-20f) return 0;
  det = 1.0f / det;
  for (int i = 0; i < 16; i++) r[i] = inv[i] * det;
  return 1;
}

static void m_xform(float* o, const float* m, float x, float y, float z, float w) {
  for (int r = 0; r < 4; r++) o[r] = m[r] * x + m[4 + r] * y + m[8 + r] * z + m[12 + r] * w;
}

static void m_persp(float* m, float fovy_deg, float aspect, float n, float f) {
  float t = 1.0f / tanf(fovy_deg * 0.5f * 3.14159265358979f / 180.0f);
  memset(m, 0, 16 * sizeof(float));
  m[0] = t / aspect; m[5] = t;
  m[10] = (f + n) / (n - f); m[11] = -1.0f;
  m[14] = 2.0f * f * n / (n - f);
}

static void m_ortho(float* m, float height, float aspect, float n, float f) {
  float hh = height * 0.5f, hw = hh * aspect;
  m_ident(m);
  m[0] = 1.0f / hw; m[5] = 1.0f / hh;
  m[10] = -2.0f / (f - n); m[14] = -(f + n) / (f - n);
}

static void v_norm(float* v) { float l = sqrtf(v[0]*v[0] + v[1]*v[1] + v[2]*v[2]); if (l > 0) { v[0] /= l; v[1] /= l; v[2] /= l; } }
static void v_cross(float* r, const float* a, const float* b) {
  r[0] = a[1]*b[2] - a[2]*b[1]; r[1] = a[2]*b[0] - a[0]*b[2]; r[2] = a[0]*b[1] - a[1]*b[0];
}

static void m_lookat(float* m, const float* e, const float* t, const float* up) {
  float f[3] = { t[0]-e[0], t[1]-e[1], t[2]-e[2] }, s[3], u[3];
  v_norm(f); v_cross(s, f, up); v_norm(s); v_cross(u, s, f);
  m_ident(m);
  m[0] = s[0]; m[4] = s[1]; m[8]  = s[2];
  m[1] = u[0]; m[5] = u[1]; m[9]  = u[2];
  m[2] = -f[0]; m[6] = -f[1]; m[10] = -f[2];
  m[12] = -(s[0]*e[0] + s[1]*e[1] + s[2]*e[2]);
  m[13] = -(u[0]*e[0] + u[1]*e[1] + u[2]*e[2]);
  m[14] =  (f[0]*e[0] + f[1]*e[1] + f[2]*e[2]);
}

/* T * Rz * Ry * Rx * S: scale first, then rotate about X, Y, Z (degrees), then move. */
static void m_trs(float* m, const float* t, const float* rdeg, const float* s) {
  const float k = 3.14159265358979f / 180.0f;
  float cx = cosf(rdeg[0]*k), sx = sinf(rdeg[0]*k);
  float cy = cosf(rdeg[1]*k), sy = sinf(rdeg[1]*k);
  float cz = cosf(rdeg[2]*k), sz = sinf(rdeg[2]*k);
  float r[9] = {                         /* column-major 3x3 of Rz*Ry*Rx */
    cz*cy,               sz*cy,               -sy,
    cz*sy*sx - sz*cx,    sz*sy*sx + cz*cx,    cy*sx,
    cz*sy*cx + sz*sx,    sz*sy*cx - cz*sx,    cy*cx };
  m_ident(m);
  for (int c = 0; c < 3; c++) for (int rr = 0; rr < 3; rr++) m[c*4 + rr] = r[c*3 + rr] * s[c];
  m[12] = t[0]; m[13] = t[1]; m[14] = t[2];
}

/*============================================================ shaders ======*/

typedef struct { float mvp[16]; float model[16]; } VsParams;
typedef struct { float color[4], ambient[4], eye[4], lcol[MAXLIGHTS][4], lvec[MAXLIGHTS][4], params[4]; } FsParams;

#if defined(SOKOL_D3D11)
static const char* VS_SRC =
  "cbuffer vs_params : register(b0) { float4x4 mvp; float4x4 model; };\n"
  "struct vin { float3 pos : TEXCOORD0; float3 nrm : TEXCOORD1; };\n"
  "struct vout { float3 wpos : TEXCOORD0; float3 wnrm : TEXCOORD1; float4 p : SV_Position; };\n"
  "vout main(vin i) {\n"
  "  vout o; float4 w = mul(model, float4(i.pos, 1.0));\n"
  "  o.wpos = w.xyz; o.wnrm = mul((float3x3)model, i.nrm);\n"
  "  o.p = mul(mvp, float4(i.pos, 1.0));\n"
  "  o.p.z = (o.p.z + o.p.w) * 0.5;\n"             /* GL clip depth -1..1 to D3D 0..1 */
  "  return o;\n}\n";
static const char* FS_SRC =
  "cbuffer fs_params : register(b1) { float4 color; float4 ambient; float4 eye; float4 lcol[4]; float4 lvec[4]; float4 params; };\n"
  "float4 main(float3 wpos : TEXCOORD0, float3 wnrm : TEXCOORD1, bool ff : SV_IsFrontFace) : SV_Target0 {\n"
  "  if (params.y < 0.5) return color;\n"
  "  float3 n = normalize(wnrm); if (!ff) n = -n;\n"
  "  float3 v = normalize(eye.xyz - wpos);\n"
  "  float3 c = ambient.rgb * color.rgb;\n"
  "  for (int i = 0; i < 4; i++) {\n"
  "    if (lcol[i].a < 0.5) continue;\n"
  "    float3 l = lvec[i].w < 0.5 ? normalize(-lvec[i].xyz) : normalize(lvec[i].xyz - wpos);\n"
  "    float d = max(dot(n, l), 0.0); float3 h = normalize(l + v);\n"
  "    float s = d > 0.0 ? pow(max(dot(n, h), 0.0), params.x) : 0.0;\n"
  "    c += lcol[i].rgb * (d * color.rgb + s * 0.5);\n"
  "  }\n"
  "  return float4(c, color.a);\n}\n";
#else
#if defined(SOKOL_GLES3)
#define GLSL_HEAD "#version 300 es\nprecision highp float;\n"
#else
#define GLSL_HEAD "#version 410\n"
#endif
static const char* VS_SRC = GLSL_HEAD
  "layout(location=0) in vec3 pos;\n"
  "layout(location=1) in vec3 nrm;\n"
  "uniform mat4 mvp; uniform mat4 model;\n"
  "out vec3 wpos; out vec3 wnrm;\n"
  "void main() {\n"
  "  vec4 w = model * vec4(pos, 1.0); wpos = w.xyz; wnrm = mat3(model) * nrm;\n"
  "  gl_Position = mvp * vec4(pos, 1.0);\n}\n";
static const char* FS_SRC = GLSL_HEAD
  "uniform vec4 color; uniform vec4 ambient; uniform vec4 eye;\n"
  "uniform vec4 lcol[4]; uniform vec4 lvec[4]; uniform vec4 params;\n"
  "in vec3 wpos; in vec3 wnrm; out vec4 frag;\n"
  "void main() {\n"
  "  if (params.y < 0.5) { frag = color; return; }\n"
  "  vec3 n = normalize(wnrm); if (!gl_FrontFacing) n = -n;\n"
  "  vec3 v = normalize(eye.xyz - wpos);\n"
  "  vec3 c = ambient.rgb * color.rgb;\n"
  "  for (int i = 0; i < 4; i++) {\n"
  "    if (lcol[i].a < 0.5) continue;\n"
  "    vec3 l = lvec[i].w < 0.5 ? normalize(-lvec[i].xyz) : normalize(lvec[i].xyz - wpos);\n"
  "    float d = max(dot(n, l), 0.0); vec3 h = normalize(l + v);\n"
  "    float s = d > 0.0 ? pow(max(dot(n, h), 0.0), params.x) : 0.0;\n"
  "    c += lcol[i].rgb * (d * color.rgb + s * 0.5);\n"
  "  }\n"
  "  frag = vec4(c, color.a);\n}\n";
#endif

static void slog(const char* tag, uint32_t level, uint32_t id, const char* msg, uint32_t line, const char* file, void* ud) {
  (void)id; (void)file; (void)ud;
  snprintf(S.log, sizeof S.log, "%s level %u line %u: %s", tag ? tag : "sg", level, line, msg ? msg : "(no message)");
}

static int make_pipelines(void) {
  sg_shader_desc d;
  memset(&d, 0, sizeof d);
  d.vertex_func.source = VS_SRC;
  d.fragment_func.source = FS_SRC;
#if defined(SOKOL_D3D11)
  d.vertex_func.d3d11_target = "vs_5_0";
  d.fragment_func.d3d11_target = "ps_5_0";
#endif
  d.attrs[0].base_type = SG_SHADERATTRBASETYPE_FLOAT; d.attrs[0].glsl_name = "pos";
  d.attrs[0].hlsl_sem_name = "TEXCOORD"; d.attrs[0].hlsl_sem_index = 0;
  d.attrs[1].base_type = SG_SHADERATTRBASETYPE_FLOAT; d.attrs[1].glsl_name = "nrm";
  d.attrs[1].hlsl_sem_name = "TEXCOORD"; d.attrs[1].hlsl_sem_index = 1;

  sg_shader_uniform_block* v = &d.uniform_blocks[0];
  v->stage = SG_SHADERSTAGE_VERTEX; v->size = sizeof(VsParams);
  v->layout = SG_UNIFORMLAYOUT_STD140; v->hlsl_register_b_n = 0;
  v->glsl_uniforms[0] = (sg_glsl_shader_uniform){ SG_UNIFORMTYPE_MAT4, 0, "mvp" };
  v->glsl_uniforms[1] = (sg_glsl_shader_uniform){ SG_UNIFORMTYPE_MAT4, 0, "model" };

  sg_shader_uniform_block* f = &d.uniform_blocks[1];
  f->stage = SG_SHADERSTAGE_FRAGMENT; f->size = sizeof(FsParams);
  f->layout = SG_UNIFORMLAYOUT_STD140; f->hlsl_register_b_n = 1;
  f->glsl_uniforms[0] = (sg_glsl_shader_uniform){ SG_UNIFORMTYPE_FLOAT4, 0, "color" };
  f->glsl_uniforms[1] = (sg_glsl_shader_uniform){ SG_UNIFORMTYPE_FLOAT4, 0, "ambient" };
  f->glsl_uniforms[2] = (sg_glsl_shader_uniform){ SG_UNIFORMTYPE_FLOAT4, 0, "eye" };
  f->glsl_uniforms[3] = (sg_glsl_shader_uniform){ SG_UNIFORMTYPE_FLOAT4, MAXLIGHTS, "lcol" };
  f->glsl_uniforms[4] = (sg_glsl_shader_uniform){ SG_UNIFORMTYPE_FLOAT4, MAXLIGHTS, "lvec" };
  f->glsl_uniforms[5] = (sg_glsl_shader_uniform){ SG_UNIFORMTYPE_FLOAT4, 0, "params" };
  d.label = "ood3d-shader";
  S.shd = sg_make_shader(&d);
  if (sg_query_shader_state(S.shd) != SG_RESOURCESTATE_VALID) return 0;

  for (int k = 0; k < 2; k++) {
    sg_pipeline_desc p;
    memset(&p, 0, sizeof p);
    p.shader = S.shd;
    p.layout.attrs[0].format = SG_VERTEXFORMAT_FLOAT3;
    p.layout.attrs[1].format = SG_VERTEXFORMAT_FLOAT3;
    p.index_type = SG_INDEXTYPE_UINT32;
    p.primitive_type = k == 0 ? SG_PRIMITIVETYPE_TRIANGLES : SG_PRIMITIVETYPE_LINES;
    p.cull_mode = SG_CULLMODE_NONE;
    p.depth.write_enabled = true;
    p.depth.compare = SG_COMPAREFUNC_LESS_EQUAL;
    p.colors[0].blend.enabled = true;
    p.colors[0].blend.src_factor_rgb = SG_BLENDFACTOR_SRC_ALPHA;
    p.colors[0].blend.dst_factor_rgb = SG_BLENDFACTOR_ONE_MINUS_SRC_ALPHA;
    p.label = k == 0 ? "ood3d-tri" : "ood3d-line";
    sg_pipeline pip = sg_make_pipeline(&p);
    if (sg_query_pipeline_state(pip) != SG_RESOURCESTATE_VALID) return 0;
    if (k == 0) S.pip_tri = pip; else S.pip_line = pip;
  }
  return 1;
}

/*============================================================ setup ========*/

static void defaults(void) {
  S.ambient[0] = S.ambient[1] = S.ambient[2] = 0.2f; S.ambient[3] = 1.0f;
  memset(S.light, 0, sizeof S.light);
  /* one white light from above, front-left: a scene shows up with no light commands */
  S.light[0].col[0] = S.light[0].col[1] = S.light[0].col[2] = 0.8f; S.light[0].col[3] = 1.0f;
  S.light[0].vec[0] = -0.4f; S.light[0].vec[1] = -1.0f; S.light[0].vec[2] = -0.6f; S.light[0].vec[3] = 0.0f;
}

static int setup(sg_environment env) {
  if (S.ready) return 1;
  memset(&S, 0, sizeof S);
  sg_desc d;
  memset(&d, 0, sizeof d);
  d.environment = env;
  d.environment.defaults.color_format = SG_PIXELFORMAT_RGBA8;
  d.environment.defaults.depth_format = SG_PIXELFORMAT_DEPTH_STENCIL;
  d.environment.defaults.sample_count = 1;
  d.logger.func = slog;
  sg_setup(&d);
  if (!sg_isvalid()) return 0;
  if (!make_pipelines()) return 0;
  defaults();
  S.ready = 1;
  return 1;
}

int ood3d_init(void) { sg_environment env; memset(&env, 0, sizeof env); return setup(env); }

#if defined(SOKOL_D3D11)
int ood3d_init_d3d11(const void* device, const void* device_context) {
  sg_environment env; memset(&env, 0, sizeof env);
  env.d3d11.device = device; env.d3d11.device_context = device_context;
  return setup(env);
}
#endif

/*============================================================ meshes =======*/

static void mesh_free(Mesh* m) {
  if (m->vb.id) sg_destroy_buffer(m->vb);
  if (m->ib.id) sg_destroy_buffer(m->ib);
  if (m->lb.id) sg_destroy_buffer(m->lb);
  free(m->pos); free(m->idx);
  memset(m, 0, sizeof *m);
}

/* vtx: nv * 6 floats (x y z nx ny nz).  idx: ni triangle indices.  Takes neither. */
static const char* mesh_set(int id, const float* vtx, int nv, const uint32_t* idx, int ni) {
  if (nv < 3 || ni < 3 || ni % 3) return "a mesh needs at least one triangle (index count a multiple of 3)";
  for (int i = 0; i < ni; i++) if (idx[i] >= (uint32_t)nv) return "an index is past the last vertex";
  Mesh* m = SLOT(Mesh, S.mesh, S.nmesh, id);
  if (!m) return "mesh id out of range 1-1000000";
  if (m->used) mesh_free(m);
  m->pos = (float*)malloc((size_t)nv * 3 * sizeof(float));
  m->idx = (uint32_t*)malloc((size_t)ni * sizeof(uint32_t));
  uint32_t* lines = (uint32_t*)malloc((size_t)ni * 2 * sizeof(uint32_t));
  if (!m->pos || !m->idx || !lines) { free(lines); mesh_free(m); return "out of memory"; }
  for (int i = 0; i < nv; i++) {
    for (int k = 0; k < 3; k++) {
      float p = vtx[i * 6 + k];
      m->pos[i * 3 + k] = p;
      if (i == 0 || p < m->bmin[k]) m->bmin[k] = p;
      if (i == 0 || p > m->bmax[k]) m->bmax[k] = p;
    }
  }
  memcpy(m->idx, idx, (size_t)ni * sizeof(uint32_t));
  for (int t = 0; t < ni; t += 3) {                     /* three edges per triangle */
    uint32_t a = idx[t], b = idx[t + 1], c = idx[t + 2];
    uint32_t* l = lines + t * 2;
    l[0] = a; l[1] = b; l[2] = b; l[3] = c; l[4] = c; l[5] = a;
  }
  sg_buffer_desc bd;
  memset(&bd, 0, sizeof bd);
  bd.usage.vertex_buffer = true;
  bd.data.ptr = vtx; bd.data.size = (size_t)nv * 6 * sizeof(float);
  m->vb = sg_make_buffer(&bd);
  memset(&bd, 0, sizeof bd);
  bd.usage.index_buffer = true;
  bd.data.ptr = idx; bd.data.size = (size_t)ni * sizeof(uint32_t);
  m->ib = sg_make_buffer(&bd);
  memset(&bd, 0, sizeof bd);
  bd.usage.index_buffer = true;
  bd.data.ptr = lines; bd.data.size = (size_t)ni * 2 * sizeof(uint32_t);
  m->lb = sg_make_buffer(&bd);
  free(lines);
  m->nv = nv; m->ni = ni; m->nl = ni * 2;
  m->used = 1;
  if (sg_query_buffer_state(m->vb) != SG_RESOURCESTATE_VALID ||
      sg_query_buffer_state(m->ib) != SG_RESOURCESTATE_VALID) { mesh_free(m); return "the GPU refused the buffers"; }
  return NULL;
}

enum { PRIM_BOX, PRIM_SPHERE, PRIM_PLANE, PRIM_CYLINDER, PRIM_TORUS };

static const char* mesh_prim(int id, int kind, const float* a, int na) {
  sshape_optional_components_t on = { .normals = true, .texcoords = false, .colors = false };
  size_t vsz = sshape_vertex_size(&on);
  #define A(i, dflt) (na > (i) ? a[i] : (dflt))
  uint16_t s1 = 0, s2 = 0;
  sshape_sizes_t sz;
  switch (kind) {
    case PRIM_BOX:      sz = sshape_box_sizes(1, vsz); break;
    case PRIM_PLANE:    sz = sshape_plane_sizes(1, vsz); break;
    case PRIM_SPHERE:   s1 = (uint16_t)A(1, 24); s2 = (uint16_t)A(2, 16); sz = sshape_sphere_sizes(s1, s2, vsz); break;
    case PRIM_CYLINDER: s1 = (uint16_t)A(2, 24); s2 = 1; sz = sshape_cylinder_sizes(s1, s2, vsz); break;
    default:            s1 = (uint16_t)A(2, 16); s2 = (uint16_t)A(3, 32); sz = sshape_torus_sizes(s1, s2, vsz); break;
  }
  if ((kind == PRIM_SPHERE || kind == PRIM_CYLINDER || kind == PRIM_TORUS) && (s1 < 3 || s1 > 256 || s2 < 1 || s2 > 256))
    return "segment counts must be 3-256";
  uint8_t* vb = (uint8_t*)malloc(sz.vertices.size);
  uint16_t* ib = (uint16_t*)malloc(sz.indices.size);
  if (!vb || !ib) { free(vb); free(ib); return "out of memory"; }
  sshape_state_t st;
  memset(&st, 0, sizeof st);
  st.disable.texcoords = true; st.disable.colors = true;
  st.vertices.buffer.ptr = vb; st.vertices.buffer.size = sz.vertices.size;
  st.indices.buffer.ptr = ib; st.indices.buffer.size = sz.indices.size;
  switch (kind) {
    case PRIM_BOX:      sshape_build_box(&st, &(sshape_box_t){ .width = A(0, 1), .height = A(1, 1), .depth = A(2, 1), .tiles = 1 }); break;
    case PRIM_PLANE:    sshape_build_plane(&st, &(sshape_plane_t){ .width = A(0, 1), .depth = A(1, 1), .tiles = 1 }); break;
    case PRIM_SPHERE:   sshape_build_sphere(&st, &(sshape_sphere_t){ .radius = A(0, 0.5f), .slices = s1, .stacks = s2 }); break;
    case PRIM_CYLINDER: sshape_build_cylinder(&st, &(sshape_cylinder_t){ .radius = A(0, 0.5f), .height = A(1, 1), .slices = s1, .stacks = s2 }); break;
    default:            sshape_build_torus(&st, &(sshape_torus_t){ .radius = A(0, 0.5f), .ring_radius = A(1, 0.2f), .sides = s1, .rings = s2 }); break;
  }
  #undef A
  if (!st.valid) { free(vb); free(ib); return "shape build failed"; }
  int nv = (int)(st.vertices.data_size / vsz), ni = (int)(st.indices.data_size / sizeof(uint16_t));
  float* v6 = (float*)malloc((size_t)nv * 6 * sizeof(float));
  uint32_t* i32 = (uint32_t*)malloc((size_t)ni * sizeof(uint32_t));
  if (!v6 || !i32) { free(vb); free(ib); free(v6); free(i32); return "out of memory"; }
  for (int i = 0; i < nv; i++) {
    const uint8_t* src = vb + (size_t)i * vsz;
    float p[3]; uint32_t pn;
    memcpy(p, src, sizeof p); memcpy(&pn, src + 12, 4);
    v6[i*6+0] = p[0]; v6[i*6+1] = p[1]; v6[i*6+2] = p[2];
    v6[i*6+3] = (float)(int8_t)(pn & 0xFF) / 127.0f;
    v6[i*6+4] = (float)(int8_t)((pn >> 8) & 0xFF) / 127.0f;
    v6[i*6+5] = (float)(int8_t)((pn >> 16) & 0xFF) / 127.0f;
  }
  for (int i = 0; i < ni; i++) i32[i] = ib[i];
  const char* e = mesh_set(id, v6, nv, i32, ni);
  free(vb); free(ib); free(v6); free(i32);
  return e;
}

/*============================================================ commands =====*/

static void out_add(const char* s) {
  int n = (int)strlen(s);
  if (S.outlen + n + 1 >= (int)sizeof S.out) return;
  memcpy(S.out + S.outlen, s, (size_t)n + 1);
  S.outlen += n;
}

static int is_sp(char c) { return c == ' ' || c == '\t' || c == '\r'; }

/* Split one line in place.  Answers the token count (at most max). */
static int tokens(char* s, char** tok, int max) {
  int n = 0;
  while (*s) {
    while (*s && is_sp(*s)) *s++ = 0;
    if (!*s) break;
    if (n == max) return max + 1;
    tok[n++] = s;
    while (*s && !is_sp(*s)) s++;
  }
  return n;
}

static int num(const char* t, float* f) {
  char* end; double d = strtod(t, &end);
  if (end == t || *end) return 0;
  *f = (float)d; return 1;
}
static int inum(const char* t, int* v) {
  float f; if (!num(t, &f) || f != floorf(f)) return 0;
  *v = (int)f; return 1;
}
static int nums(char** tok, int n, float* f) { for (int i = 0; i < n; i++) if (!num(tok[i], &f[i])) return 0; return 1; }

static View* view_get(int vp) {
  View* v = SLOT(View, S.view, S.nview, vp);
  if (v && !v->used) {
    v->used = 1; v->proj = PROJ_PERSP; v->fovy = 45.0f; v->znear = 0.1f; v->zfar = 1000.0f; v->oh = 10.0f;
    float e[3] = { 0, 2, 6 }, t[3] = { 0, 0, 0 }, u[3] = { 0, 1, 0 };
    m_lookat(v->view, e, t, u);
    v->clear[0] = v->clear[1] = v->clear[2] = 0.12f; v->clear[3] = 1.0f;
  }
  return v;
}

#define MAXTOK 4096

/* Run one command.  Answers NULL, or the reason it was refused. */
static const char* run(char** t, int n) {
  const char* c = t[0];
  float f[16];
  int id;

  if (!strcmp(c, "mesh")) {                    /* mesh ID NV NI <NV*6 floats> <NI ints> */
    int nv, ni;
    if (n < 4 || !inum(t[1], &id) || !inum(t[2], &nv) || !inum(t[3], &ni)) return "usage: mesh ID NV NI x y z nx ny nz ... i ...";
    if (nv < 3 || ni < 3) return "too few vertices or indices";
    if (n != 4 + nv * 6 + ni) return "the number of values does not match NV and NI";
    float* v = (float*)malloc((size_t)nv * 6 * sizeof(float));
    uint32_t* ix = (uint32_t*)malloc((size_t)ni * sizeof(uint32_t));
    if (!v || !ix) { free(v); free(ix); return "out of memory"; }
    const char* e = NULL;
    if (!nums(t + 4, nv * 6, v)) e = "a vertex value is not a number";
    for (int i = 0; !e && i < ni; i++) { int k; if (!inum(t[4 + nv * 6 + i], &k) || k < 0) e = "an index is not a whole number"; else ix[i] = (uint32_t)k; }
    if (!e) e = mesh_set(id, v, nv, ix, ni);
    free(v); free(ix);
    return e;
  }
  if (!strcmp(c, "box") || !strcmp(c, "sphere") || !strcmp(c, "plane") || !strcmp(c, "cylinder") || !strcmp(c, "torus")) {
    int kind = !strcmp(c, "box") ? PRIM_BOX : !strcmp(c, "sphere") ? PRIM_SPHERE : !strcmp(c, "plane") ? PRIM_PLANE
             : !strcmp(c, "cylinder") ? PRIM_CYLINDER : PRIM_TORUS;
    if (n < 2 || n > 6 || !inum(t[1], &id) || !nums(t + 2, n - 2, f)) return "usage: box|sphere|plane|cylinder|torus ID [sizes and segments]";
    return mesh_prim(id, kind, f, n - 2);
  }
  if (!strcmp(c, "mat")) {                     /* mat ID unlit|lit|wire R G B [A [SHININESS]] */
    if (n < 6 || n > 8 || !inum(t[1], &id) || !nums(t + 3, n - 3, f)) return "usage: mat ID unlit|lit|wire R G B [A [SHININESS]]";
    int kind = !strcmp(t[2], "unlit") ? MAT_UNLIT : !strcmp(t[2], "lit") ? MAT_LIT : !strcmp(t[2], "wire") ? MAT_WIRE : -1;
    if (kind < 0) return "material kind must be unlit, lit or wire";
    Mat* m = SLOT(Mat, S.mat, S.nmat, id);
    if (!m) return "material id out of range 1-1000000";
    m->used = 1; m->kind = kind;
    m->col[0] = f[0]; m->col[1] = f[1]; m->col[2] = f[2]; m->col[3] = n > 6 ? f[3] : 1.0f;
    m->shin = n > 7 ? f[4] : 32.0f;
    return NULL;
  }
  if (!strcmp(c, "node")) {                    /* node ID MESH MAT */
    int me, ma;
    if (n != 4 || !inum(t[1], &id) || !inum(t[2], &me) || !inum(t[3], &ma)) return "usage: node ID MESH MAT";
    Node* nd = SLOT(Node, S.node, S.nnode, id);
    if (!nd) return "node id out of range 1-1000000";
    if (!nd->used) { m_ident(nd->m); nd->vis = 1; }
    nd->used = 1; nd->mesh = me; nd->mat = ma;
    return NULL;
  }
  if (!strcmp(c, "xform") || !strcmp(c, "trs")) {
    Node* nd;
    if (n < 2 || !inum(t[1], &id) || !(nd = FIND(S.node, S.nnode, id))) return "no such node";
    if (!strcmp(c, "xform")) {                 /* xform ID m0..m15 (column-major) */
      if (n != 18 || !nums(t + 2, 16, f)) return "usage: xform ID m0 ... m15";
      memcpy(nd->m, f, sizeof nd->m);
    } else {                                   /* trs ID tx ty tz rx ry rz sx sy sz */
      if (n != 11 || !nums(t + 2, 9, f)) return "usage: trs ID tx ty tz rx ry rz sx sy sz";
      m_trs(nd->m, f, f + 3, f + 6);
    }
    return NULL;
  }
  if (!strcmp(c, "show")) {
    Node* nd; int on;
    if (n != 3 || !inum(t[1], &id) || !inum(t[2], &on) || !(nd = FIND(S.node, S.nnode, id))) return "usage: show NODE 1|0";
    nd->vis = on != 0;
    return NULL;
  }
  if (!strcmp(c, "del")) {                     /* del node|mesh|mat ID */
    if (n != 3 || !inum(t[2], &id)) return "usage: del node|mesh|mat ID";
    if (!strcmp(t[1], "node")) { Node* x = FIND(S.node, S.nnode, id); if (x) memset(x, 0, sizeof *x); return NULL; }
    if (!strcmp(t[1], "mesh")) { Mesh* x = FIND(S.mesh, S.nmesh, id); if (x) mesh_free(x); return NULL; }
    if (!strcmp(t[1], "mat"))  { Mat* x = FIND(S.mat, S.nmat, id); if (x) memset(x, 0, sizeof *x); return NULL; }
    return "usage: del node|mesh|mat ID";
  }
  if (!strcmp(c, "persp") || !strcmp(c, "ortho")) {  /* persp VP FOVY NEAR FAR | ortho VP HEIGHT NEAR FAR */
    View* v;
    if (n != 5 || !inum(t[1], &id) || !nums(t + 2, 3, f) || !(v = view_get(id))) return "usage: persp VP FOVY NEAR FAR | ortho VP HEIGHT NEAR FAR";
    if (f[1] <= 0 || f[2] <= f[1]) return "need 0 < near < far";
    if (!strcmp(c, "persp")) { if (f[0] <= 0 || f[0] >= 180) return "fovy must be between 0 and 180"; v->proj = PROJ_PERSP; v->fovy = f[0]; }
    else { if (f[0] <= 0) return "height must be positive"; v->proj = PROJ_ORTHO; v->oh = f[0]; }
    v->znear = f[1]; v->zfar = f[2];
    return NULL;
  }
  if (!strcmp(c, "lookat")) {                  /* lookat VP ex ey ez tx ty tz [ux uy uz] */
    View* v;
    if ((n != 8 && n != 11) || !inum(t[1], &id) || !nums(t + 2, n - 2, f) || !(v = view_get(id))) return "usage: lookat VP ex ey ez tx ty tz [ux uy uz]";
    float up[3] = { 0, 1, 0 };
    if (n == 11) { up[0] = f[6]; up[1] = f[7]; up[2] = f[8]; }
    m_lookat(v->view, f, f + 3, up);
    return NULL;
  }
  if (!strcmp(c, "viewm") || !strcmp(c, "projm")) {  /* raw matrices from Maths */
    View* v;
    if (n != 18 || !inum(t[1], &id) || !nums(t + 2, 16, f) || !(v = view_get(id))) return "usage: viewm|projm VP m0 ... m15";
    if (!strcmp(c, "viewm")) memcpy(v->view, f, sizeof v->view);
    else { memcpy(v->rawproj, f, sizeof v->rawproj); v->proj = PROJ_RAW; }
    return NULL;
  }
  if (!strcmp(c, "clear")) {                   /* clear VP R G B [A] */
    View* v;
    if ((n != 5 && n != 6) || !inum(t[1], &id) || !nums(t + 2, n - 2, f) || !(v = view_get(id))) return "usage: clear VP R G B [A]";
    v->clear[0] = f[0]; v->clear[1] = f[1]; v->clear[2] = f[2]; v->clear[3] = n == 6 ? f[3] : 1.0f;
    return NULL;
  }
  if (!strcmp(c, "ambient")) {
    if (n != 4 || !nums(t + 1, 3, f)) return "usage: ambient R G B";
    S.ambient[0] = f[0]; S.ambient[1] = f[1]; S.ambient[2] = f[2];
    return NULL;
  }
  if (!strcmp(c, "light")) {                   /* light N off | light N dir|point R G B X Y Z */
    if (n < 3 || !inum(t[1], &id) || id < 1 || id > MAXLIGHTS) return "usage: light 1-4 off | dir|point R G B X Y Z";
    Light* l = &S.light[id - 1];
    if (!strcmp(t[2], "off")) { if (n != 3) return "usage: light N off"; memset(l, 0, sizeof *l); return NULL; }
    if (n != 9 || !nums(t + 3, 6, f) || (strcmp(t[2], "dir") && strcmp(t[2], "point"))) return "usage: light N dir|point R G B X Y Z";
    l->col[0] = f[0]; l->col[1] = f[1]; l->col[2] = f[2]; l->col[3] = 1.0f;
    l->vec[0] = f[3]; l->vec[1] = f[4]; l->vec[2] = f[5]; l->vec[3] = strcmp(t[2], "point") ? 0.0f : 1.0f;
    return NULL;
  }
  if (!strcmp(c, "reset")) {                   /* everything goes; the pipelines stay */
    for (int i = 0; i < S.nmesh; i++) if (S.mesh[i].used) mesh_free(&S.mesh[i]);
    free(S.mesh); free(S.mat); free(S.node); free(S.view);
    S.mesh = NULL; S.mat = NULL; S.node = NULL; S.view = NULL;
    S.nmesh = S.nmat = S.nnode = S.nview = 0;
    defaults();
    return NULL;
  }
  return "unknown command";
}

const char* ood3d_exec(const char* batch) {
  S.out[0] = 0; S.outlen = 0;
  if (!S.ready) { out_add("ERR 0 init: the renderer is not set up\n"); return S.out; }
  size_t len = strlen(batch);
  char* buf = (char*)malloc(len + 1);
  static char* tok[MAXTOK + 1];
  if (!buf) { out_add("ERR 0 exec: out of memory\n"); return S.out; }
  memcpy(buf, batch, len + 1);
  int lineno = 0;
  char* line = buf;
  while (line) {
    char* nl = strchr(line, '\n');
    if (nl) *nl = 0;
    lineno++;
    char** tv = tok; int n; char** heap = NULL;
    int count = 0;                             /* count first: a mesh line can hold many thousand values */
    for (char* p = line; *p; p++) if (!is_sp(*p) && (p == line || is_sp(p[-1]))) count++;
    if (count > MAXTOK) {
      heap = (char**)malloc((size_t)count * sizeof(char*));
      if (!heap) { char m[96]; snprintf(m, sizeof m, "ERR %d exec: out of memory\n", lineno); out_add(m); line = nl ? nl + 1 : NULL; continue; }
      tv = heap;
    }
    n = tokens(line, tv, count);
    if (n > 0 && tv[0][0] != '#') {
      const char* e = run(tv, n);
      if (e) { char m[256]; snprintf(m, sizeof m, "ERR %d %.24s: %s\n", lineno, tv[0], e); out_add(m); }
    }
    free(heap);
    line = nl ? nl + 1 : NULL;
  }
  free(buf);
  return S.out;
}

/*============================================================ drawing ======*/

static void view_proj(const View* v, int w, int h, float* proj) {
  float aspect = h > 0 ? (float)w / (float)h : 1.0f;
  if (v->proj == PROJ_RAW) memcpy(proj, v->rawproj, 16 * sizeof(float));
  else if (v->proj == PROJ_ORTHO) m_ortho(proj, v->oh, aspect, v->znear, v->zfar);
  else m_persp(proj, v->fovy, aspect, v->znear, v->zfar);
}

static int draw(int vp, int w, int h, sg_swapchain sc) {
  if (!S.ready || w < 1 || h < 1) return 0;
  View* v = view_get(vp);
  if (!v) return 0;
  float proj[16], pv[16], inv[16];
  view_proj(v, w, h, proj);
  m_mul(pv, proj, v->view);
  float eye[4] = { 0, 0, 0, 1 };
  if (m_inv(inv, v->view)) { eye[0] = inv[12]; eye[1] = inv[13]; eye[2] = inv[14]; }

  sc.width = w; sc.height = h; sc.sample_count = 1;
  sc.color_format = SG_PIXELFORMAT_RGBA8; sc.depth_format = SG_PIXELFORMAT_DEPTH_STENCIL;
  sg_pass pass;
  memset(&pass, 0, sizeof pass);
  pass.action.colors[0].load_action = SG_LOADACTION_CLEAR;
  pass.action.colors[0].clear_value = (sg_color){ v->clear[0], v->clear[1], v->clear[2], v->clear[3] };
  pass.action.depth.load_action = SG_LOADACTION_CLEAR;
  pass.action.depth.clear_value = 1.0f;
  pass.swapchain = sc;
  sg_begin_pass(&pass);

  FsParams fp;
  memset(&fp, 0, sizeof fp);
  memcpy(fp.ambient, S.ambient, sizeof fp.ambient);
  memcpy(fp.eye, eye, sizeof fp.eye);
  for (int i = 0; i < MAXLIGHTS; i++) { memcpy(fp.lcol[i], S.light[i].col, 16); memcpy(fp.lvec[i], S.light[i].vec, 16); }

  for (int pass_k = 0; pass_k < 2; pass_k++) {          /* opaque first, then see-through */
    for (int i = 1; i < S.nnode; i++) {
      Node* nd = &S.node[i];
      if (!nd->used || !nd->vis) continue;
      Mesh* m = FIND(S.mesh, S.nmesh, nd->mesh);
      Mat* mt = FIND(S.mat, S.nmat, nd->mat);
      if (!m) continue;
      static const Mat grey = { 1, MAT_LIT, { 0.7f, 0.7f, 0.7f, 1.0f }, 32.0f };
      if (!mt) mt = (Mat*)&grey;
      if ((mt->col[3] < 1.0f) != (pass_k == 1)) continue;
      int wire = mt->kind == MAT_WIRE;
      sg_apply_pipeline(wire ? S.pip_line : S.pip_tri);
      sg_bindings b;
      memset(&b, 0, sizeof b);
      b.vertex_buffers[0] = m->vb;
      b.index_buffer = wire ? m->lb : m->ib;
      sg_apply_bindings(&b);
      VsParams vp_;
      m_mul(vp_.mvp, pv, nd->m);
      memcpy(vp_.model, nd->m, sizeof vp_.model);
      sg_apply_uniforms(0, &SG_RANGE(vp_));
      memcpy(fp.color, mt->col, sizeof fp.color);
      fp.params[0] = mt->shin; fp.params[1] = mt->kind == MAT_LIT ? 1.0f : 0.0f;
      sg_apply_uniforms(1, &SG_RANGE(fp));
      sg_draw(0, wire ? m->nl : m->ni, 1);
    }
  }
  sg_end_pass();
  sg_commit();
  return 1;
}

#if defined(SOKOL_D3D11)
int ood3d_render_d3d11(int vp, int w, int h, const void* rtv, const void* dsv) {
  sg_swapchain sc; memset(&sc, 0, sizeof sc);
  sc.d3d11.render_view = rtv; sc.d3d11.depth_stencil_view = dsv;
  return draw(vp, w, h, sc);
}
#else
int ood3d_render(int vp, int w, int h, uint32_t fbo) {
  sg_swapchain sc; memset(&sc, 0, sizeof sc);
  sc.gl.framebuffer = fbo;
  return draw(vp, w, h, sc);
}
#endif

/*============================================================ picking ======*/

/* Segment o + t*d, t in [0,1], against a box.  Narrows *t0..*t1. */
static int seg_box(const float* o, const float* d, const float* bmin, const float* bmax, float* t0, float* t1) {
  for (int k = 0; k < 3; k++) {
    if (fabsf(d[k]) < 1e-12f) { if (o[k] < bmin[k] || o[k] > bmax[k]) return 0; continue; }
    float a = (bmin[k] - o[k]) / d[k], b = (bmax[k] - o[k]) / d[k];
    if (a > b) { float x = a; a = b; b = x; }
    if (a > *t0) *t0 = a;
    if (b < *t1) *t1 = b;
    if (*t0 > *t1) return 0;
  }
  return 1;
}

/* Moller-Trumbore, both faces.  Answers t, or -1. */
static float seg_tri(const float* o, const float* d, const float* p0, const float* p1, const float* p2) {
  float e1[3] = { p1[0]-p0[0], p1[1]-p0[1], p1[2]-p0[2] }, e2[3] = { p2[0]-p0[0], p2[1]-p0[1], p2[2]-p0[2] };
  float p[3]; v_cross(p, d, e2);
  float det = e1[0]*p[0] + e1[1]*p[1] + e1[2]*p[2];
  if (fabsf(det) < 1e-12f) return -1.0f;
  float inv = 1.0f / det;
  float s[3] = { o[0]-p0[0], o[1]-p0[1], o[2]-p0[2] };
  float u = (s[0]*p[0] + s[1]*p[1] + s[2]*p[2]) * inv;
  if (u < 0.0f || u > 1.0f) return -1.0f;
  float q[3]; v_cross(q, s, e1);
  float vv = (d[0]*q[0] + d[1]*q[1] + d[2]*q[2]) * inv;
  if (vv < 0.0f || u + vv > 1.0f) return -1.0f;
  return (e2[0]*q[0] + e2[1]*q[1] + e2[2]*q[2]) * inv;
}

const char* ood3d_pick(int vp, float x, float y, int w, int h) {
  S.out[0] = 0; S.outlen = 0;
  View* v = S.ready ? view_get(vp) : NULL;
  if (!v || w < 1 || h < 1) { out_add("0"); return S.out; }
  float proj[16], pv[16], ipv[16];
  view_proj(v, w, h, proj);
  m_mul(pv, proj, v->view);
  if (!m_inv(ipv, pv)) { out_add("0"); return S.out; }
  float nx = 2.0f * x / (float)w - 1.0f, ny = 1.0f - 2.0f * y / (float)h;
  float a[4], b[4];
  m_xform(a, ipv, nx, ny, -1.0f, 1.0f);
  m_xform(b, ipv, nx, ny, 1.0f, 1.0f);
  for (int k = 0; k < 3; k++) { a[k] /= a[3]; b[k] /= b[3]; }
  float best = 2.0f; int hit = 0;
  for (int i = 1; i < S.nnode; i++) {
    Node* nd = &S.node[i];
    if (!nd->used || !nd->vis) continue;
    Mesh* m = FIND(S.mesh, S.nmesh, nd->mesh);
    float im[16];
    if (!m || !m_inv(im, nd->m)) continue;
    float o[4], e[4];                          /* the same segment in the node's own space: t is shared */
    m_xform(o, im, a[0], a[1], a[2], 1.0f);
    m_xform(e, im, b[0], b[1], b[2], 1.0f);
    float d[3] = { e[0]-o[0], e[1]-o[1], e[2]-o[2] };
    float t0 = 0.0f, t1 = best;
    if (!seg_box(o, d, m->bmin, m->bmax, &t0, &t1)) continue;
    for (int k = 0; k < m->ni; k += 3) {
      float t = seg_tri(o, d, m->pos + m->idx[k]*3, m->pos + m->idx[k+1]*3, m->pos + m->idx[k+2]*3);
      if (t >= 0.0f && t < best) { best = t; hit = i; }
    }
  }
  if (!hit) { out_add("0"); return S.out; }
  char r[128];
  snprintf(r, sizeof r, "%d %.4f %.4f %.4f", hit,
           a[0] + best * (b[0] - a[0]), a[1] + best * (b[1] - a[1]), a[2] + best * (b[2] - a[2]));
  out_add(r);
  return S.out;
}

/*============================================================ misc =========*/

const char* ood3d_stats(void) {
  int c[4] = { 0, 0, 0, 0 };
  for (int i = 0; i < S.nmesh; i++) c[0] += S.mesh[i].used;
  for (int i = 0; i < S.nmat; i++)  c[1] += S.mat[i].used;
  for (int i = 0; i < S.nnode; i++) c[2] += S.node[i].used;
  for (int i = 0; i < S.nview; i++) c[3] += S.view[i].used;
  snprintf(S.out, sizeof S.out, "meshes %d mats %d nodes %d views %d", c[0], c[1], c[2], c[3]);
  S.outlen = (int)strlen(S.out);
  return S.out;
}

const char* ood3d_lastlog(void) { return S.log; }
const char* ood3d_version(void) { return OOD3D_VERSION; }

void ood3d_shutdown(void) {
  if (!S.ready) return;
  const char* r = "reset"; ood3d_exec(r);
  sg_shutdown();
  memset(&S, 0, sizeof S);
}
