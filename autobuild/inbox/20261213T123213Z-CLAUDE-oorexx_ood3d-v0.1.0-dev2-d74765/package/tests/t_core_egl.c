/* t_core_egl.c -- ood3d core, headless, on Mesa GLES3 through EGL (no display).
   Draws into an offscreen framebuffer, reads the pixels, checks picks.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  CPL 1.0. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES3/gl3.h>
#include "ood3d.h"

static int pass = 0, fail = 0;
#define CHECK(cond, what) do { if (cond) { pass++; printf("PASS %s\n", what); } \
                               else { fail++; printf("FAIL %s\n", what); } } while (0)

enum { W = 240, H = 160 };
static GLuint fbo;
static unsigned char px[W * H * 4];

static void grab(int vp, const char* ppm) {
  ood3d_render(vp, W, H, fbo);
  glBindFramebuffer(GL_FRAMEBUFFER, fbo);
  glReadPixels(0, 0, W, H, GL_RGBA, GL_UNSIGNED_BYTE, px);
  if (ppm) {
    FILE* f = fopen(ppm, "wb");
    fprintf(f, "P6\n%d %d\n255\n", W, H);
    for (int y = H - 1; y >= 0; y--) for (int x = 0; x < W; x++) fwrite(px + (y * W + x) * 4, 1, 3, f);
    fclose(f);
  }
}
/* pixel at (x, y) with y counted from the top, as the pick call counts */
static const unsigned char* at(int x, int y) { return px + ((H - 1 - y) * W + x) * 4; }
static int reddish(const unsigned char* p)  { return p[0] > 100 && p[0] > p[1] + 50 && p[0] > p[2] + 50; }
static int bluish(const unsigned char* p)   { return p[2] > 100 && p[2] > p[0] + 50 && p[2] > p[1] + 50; }
static int white(const unsigned char* p)    { return p[0] > 240 && p[1] > 240 && p[2] > 240; }
static int greenish(const unsigned char* p) { return p[1] > 100 && p[1] > p[0] + 50 && p[1] > p[2] + 50; }

int main(void) {
  EGLDisplay d = eglGetDisplay(EGL_DEFAULT_DISPLAY);
  EGLint maj, min;
  if (!eglInitialize(d, &maj, &min)) { printf("FAIL eglInitialize\n"); return 2; }
  EGLint ca[] = { EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_SURFACE_TYPE, EGL_PBUFFER_BIT, EGL_NONE };
  EGLConfig cfg; EGLint ncfg;
  eglChooseConfig(d, ca, &cfg, 1, &ncfg);
  eglBindAPI(EGL_OPENGL_ES_API);
  EGLint xa[] = { EGL_CONTEXT_MAJOR_VERSION, 3, EGL_NONE };
  EGLContext ctx = eglCreateContext(d, cfg, EGL_NO_CONTEXT, xa);
  if (!ctx || !eglMakeCurrent(d, EGL_NO_SURFACE, EGL_NO_SURFACE, ctx)) { printf("FAIL no GLES3 context\n"); return 2; }
  printf("GL: %s | %s\n", glGetString(GL_VERSION), glGetString(GL_RENDERER));

  GLuint rb[2];
  glGenFramebuffers(1, &fbo); glBindFramebuffer(GL_FRAMEBUFFER, fbo);
  glGenRenderbuffers(2, rb);
  glBindRenderbuffer(GL_RENDERBUFFER, rb[0]); glRenderbufferStorage(GL_RENDERBUFFER, GL_RGBA8, W, H);
  glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, rb[0]);
  glBindRenderbuffer(GL_RENDERBUFFER, rb[1]); glRenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH24_STENCIL8, W, H);
  glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_STENCIL_ATTACHMENT, GL_RENDERBUFFER, rb[1]);
  CHECK(glCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE, "offscreen framebuffer complete");

  CHECK(ood3d_init(), "ood3d_init on GLES3");
  if (*ood3d_lastlog()) printf("  log: %s\n", ood3d_lastlog());

  const char* scene =
    "# two objects, white background\n"
    "box 1 1 1 1\n"
    "sphere 2 0.6 32 24\n"
    "mat 1 lit 0.9 0.1 0.1\n"
    "mat 2 lit 0.1 0.2 0.9 1 64\n"
    "node 1 1 1\n"
    "trs 1 -1.2 0 0  0 30 0  1 1 1\n"
    "node 2 2 2\n"
    "trs 2 1.2 0 0  0 0 0  1 1 1\n"
    "lookat 1 0 1 5  0 0 0\n"
    "persp 1 45 0.1 100\n"
    "clear 1 1 1 1\n";
  const char* r = ood3d_exec(scene);
  CHECK(r[0] == 0, "scene batch accepted");
  if (r[0]) printf("  %s", r);
  printf("  %s\n", ood3d_stats());

  r = ood3d_exec("bogus 1\nmat 9 shiny 1 1 1\nmesh 5 3 3 0 0 0 0 0 1\n");
  CHECK(strstr(r, "ERR 1 bogus: unknown command") && strstr(r, "ERR 2 mat") && strstr(r, "ERR 3 mesh"), "faults reported per line");

  grab(1, "out_scene.ppm");
  CHECK(white(at(3, 3)) && white(at(W - 4, H - 4)), "corners show the clear colour");
  CHECK(reddish(at(W * 30 / 100, H / 2)), "the red box is left of centre");
  CHECK(bluish(at(W * 70 / 100, H / 2)), "the blue sphere is right of centre");

  r = ood3d_pick(1, W * 30 / 100, H / 2, W, H);
  CHECK(r[0] == '1' && r[1] == ' ', "pick on the box answers node 1");
  printf("  pick: %s\n", r);
  r = ood3d_pick(1, W * 70 / 100, H / 2, W, H);
  CHECK(r[0] == '2' && r[1] == ' ', "pick on the sphere answers node 2");
  r = ood3d_pick(1, 3, 3, W, H);
  CHECK(!strcmp(r, "0"), "pick on the background answers 0");

  ood3d_exec("show 1 0");
  grab(1, NULL);
  CHECK(white(at(W * 30 / 100, H / 2)), "a hidden node is not drawn");
  CHECK(!strcmp(ood3d_pick(1, W * 30 / 100, H / 2, W, H), "0"), "a hidden node is not picked");
  ood3d_exec("show 1 1");

  /* second viewport over the same scene: straight down, orthographic, green floor */
  r = ood3d_exec("plane 3 12 12\nmat 3 unlit 0.1 0.8 0.1\nnode 3 3 3\ntrs 3 0 -0.7 0 0 0 0 1 1 1\n"
                 "lookat 2 0 10 0.001  0 0 0\northo 2 6 0.1 50\nclear 2 0 0 0\n");
  CHECK(r[0] == 0, "second viewport and floor accepted");
  grab(2, "out_top.ppm");
  CHECK(greenish(at(3, H / 2)), "top view: the floor fills the edge");
  CHECK(reddish(at(W / 2 - (int)(1.2f / 3.0f * H / 2), H / 2)), "top view: the box sits left of centre");
  r = ood3d_pick(2, W / 2 + (int)(1.2f / 3.0f * H / 2), H / 2, W, H);
  CHECK(r[0] == '2' && r[1] == ' ', "top view: pick finds the sphere above the floor");

  /* wire material: lines, not a filled shape */
  ood3d_exec("mat 4 wire 0 0 0\nnode 1 1 4\nclear 1 1 1 1\n");
  grab(1, "out_wire.ppm");
  int dark = 0, total = 0;
  for (int y = H / 2 - 20; y < H / 2 + 20; y++) for (int x = W * 18 / 100; x < W * 42 / 100; x++) { total++; { const unsigned char* q = at(x, y); if (q[0] < 80 && q[1] < 80 && q[2] < 80) dark++; } }
  CHECK(dark > 10 && dark < total / 3, "wire box draws edges only");

  /* a mesh line larger than the token table: 40x40 grid, 1681 vertices, 9600 indices */
  {
    int n = 40, nv = (n + 1) * (n + 1), ni = n * n * 6;
    size_t cap = (size_t)nv * 6 * 16 + (size_t)ni * 8 + 64;
    char* s = malloc(cap); size_t o = 0;
    o += sprintf(s + o, "mesh 7 %d %d", nv, ni);
    for (int z = 0; z <= n; z++) for (int x = 0; x <= n; x++) o += sprintf(s + o, " %g 0 %g 0 1 0", x / (double)n - 0.5, z / (double)n - 0.5);
    for (int z = 0; z < n; z++) for (int x = 0; x < n; x++) {
      int a = z * (n + 1) + x, b = a + 1, c = a + n + 1, d2 = c + 1;
      o += sprintf(s + o, " %d %d %d %d %d %d", a, c, b, b, c, d2);
    }
    r = ood3d_exec(s);
    CHECK(r[0] == 0, "a 19,686-value mesh line is accepted");
    if (r[0]) printf("  %s", r);
    free(s);
  }
  printf("  %s\n", ood3d_stats());

  ood3d_shutdown();
  printf("%d passed, %d failed\n", pass, fail);
  return fail ? 1 : 0;
}
