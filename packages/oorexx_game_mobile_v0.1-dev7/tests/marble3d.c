/* marble3d.c IN OUT.ppm -- draws Marble's commands with ood3d's real core (GLES3 through EGL, no display).
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6); ood3d: Claude (Opus 5.5).  CPL 1.0. */
#include <stdio.h>
#include <stdlib.h>
#include <EGL/egl.h>
#include <GLES3/gl3.h>
#include "ood3d.h"
enum { W = 480, H = 480 };
int main(int n, char **a) {
  EGLDisplay d = eglGetDisplay(EGL_DEFAULT_DISPLAY); EGLConfig cfg; EGLint k; GLuint fbo, rb[2];
  EGLint ca[] = { EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT, EGL_SURFACE_TYPE, EGL_PBUFFER_BIT, EGL_NONE };
  EGLint xa[] = { EGL_CONTEXT_MAJOR_VERSION, 3, EGL_NONE };
  if (n < 3 || !eglInitialize(d, 0, 0)) { printf("FAIL no EGL\n"); return 2; }
  eglChooseConfig(d, ca, &cfg, 1, &k); eglBindAPI(EGL_OPENGL_ES_API);
  eglMakeCurrent(d, EGL_NO_SURFACE, EGL_NO_SURFACE, eglCreateContext(d, cfg, EGL_NO_CONTEXT, xa));
  glGenFramebuffers(1, &fbo); glBindFramebuffer(GL_FRAMEBUFFER, fbo); glGenRenderbuffers(2, rb);
  glBindRenderbuffer(GL_RENDERBUFFER, rb[0]); glRenderbufferStorage(GL_RENDERBUFFER, GL_RGBA8, W, H);
  glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, rb[0]);
  glBindRenderbuffer(GL_RENDERBUFFER, rb[1]); glRenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH24_STENCIL8, W, H);
  glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_STENCIL_ATTACHMENT, GL_RENDERBUFFER, rb[1]);
  if (!ood3d_init()) { printf("FAIL %s\n", ood3d_lastlog()); return 2; }
  static char text[1 << 20]; FILE *f = fopen(a[1], "rb"); text[fread(text, 1, sizeof text - 1, f)] = 0; fclose(f);
  const char *r = ood3d_exec(text);
  if (*r) { printf("FAIL refused: %s\n", r); return 1; }     /* (the answer's buffer is used again by the next call) */
  printf("%s\n", ood3d_stats());
  static unsigned char px[W * H * 4];
  ood3d_render(1, W, H, fbo); glBindFramebuffer(GL_FRAMEBUFFER, fbo); glReadPixels(0, 0, W, H, GL_RGBA, GL_UNSIGNED_BYTE, px);
  f = fopen(a[2], "wb"); fprintf(f, "P6\n%d %d\n255\n", W, H);
  for (int y = H - 1; y >= 0; y--) for (int x = 0; x < W; x++) fwrite(px + (y * W + x) * 4, 1, 3, f);
  fclose(f); return 0;
}
