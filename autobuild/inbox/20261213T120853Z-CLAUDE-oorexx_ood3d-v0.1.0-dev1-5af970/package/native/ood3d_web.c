/*----------------------------------------------------------------------------*/
/* ood3d_web.c -- WASM host glue: a WebGL2 context on a canvas of the page.  */
/* Build with Emscripten and -DSOKOL_GLES3 (see tools/ood3dbuild.rex).        */
/*                                                                            */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.5).                          */
/* Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.  CPL 1.0.          */
/*----------------------------------------------------------------------------*/
#include <emscripten/emscripten.h>
#include <emscripten/html5.h>
#include "ood3d.h"

static EMSCRIPTEN_WEBGL_CONTEXT_HANDLE ctx;

/* selector: the CSS selector of the (hidden) canvas the page made for drawing. */
EMSCRIPTEN_KEEPALIVE int ood3d_web_init(const char* selector) {
  EmscriptenWebGLContextAttributes a;
  emscripten_webgl_init_context_attributes(&a);
  a.majorVersion = 2; a.minorVersion = 0;
  a.depth = 1; a.stencil = 1; a.antialias = 1;
  a.alpha = 1; a.premultipliedAlpha = 0;
  a.preserveDrawingBuffer = 0;                 /* the page copies each frame at once */
  ctx = emscripten_webgl_create_context(selector, &a);
  if (ctx <= 0) return 0;
  if (emscripten_webgl_make_context_current(ctx) != EMSCRIPTEN_RESULT_SUCCESS) return 0;
  return ood3d_init();
}
