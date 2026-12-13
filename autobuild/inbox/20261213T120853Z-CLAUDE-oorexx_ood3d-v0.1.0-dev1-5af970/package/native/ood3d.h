/*----------------------------------------------------------------------------*/
/* ood3d.h -- ooDialog 3D renderer core, public C interface.                 */
/*                                                                            */
/* One C source, three backends chosen at build time:                         */
/*   SOKOL_D3D11  Windows (child window over an ooDialog control)             */
/*   SOKOL_GLCORE Linux, inside the Qt6 renderer's GL widget                  */
/*   SOKOL_GLES3  WASM (WebGL2) and the headless Linux test                   */
/*                                                                            */
/* The scene is owned by ooRexx.  ooRexx sends text batches of commands      */
/* (see ood3d_exec); the core keeps GPU copies plus the CPU positions it     */
/* needs for picking.  Matrices are column-major, OpenGL clip conventions,   */
/* on every backend.                                                          */
/*                                                                            */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.5).                          */
/* Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.  CPL 1.0.          */
/* sokol_gfx.h / sokol_shape.h: Andre Weissflog, zlib licence (separate).    */
/*----------------------------------------------------------------------------*/
#ifndef OOD3D_H
#define OOD3D_H
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define OOD3D_VERSION "0.1.0"

/* GL backends: call with the context current.  D3D11: use ood3d_init_d3d11. */
int         ood3d_init(void);
#if defined(SOKOL_D3D11)
int         ood3d_init_d3d11(const void* device, const void* device_context);
#endif

/* Run a batch of commands, one per line.  Answers "" when every line was
   accepted, otherwise one "ERR <line> <command>: <reason>" line per fault.
   The answer stays valid until the next call into the core. */
const char* ood3d_exec(const char* batch);

/* Draw viewport vp's camera over the whole scene, into a target w x h.
   GL: into framebuffer object fbo (0 = the default framebuffer). */
#if defined(SOKOL_D3D11)
int         ood3d_render_d3d11(int vp, int w, int h, const void* rtv, const void* dsv);
#else
int         ood3d_render(int vp, int w, int h, uint32_t fbo);
#endif

/* Pick at pixel (x, y), top-left origin, of a w x h view of viewport vp.
   Answers "<node> <wx> <wy> <wz>" for the nearest visible node hit, "0" for none. */
const char* ood3d_pick(int vp, float x, float y, int w, int h);

/* Counts for tests and the progress log: "meshes N mats N nodes N views N". */
const char* ood3d_stats(void);
/* The last sokol log line, "" if none. */
const char* ood3d_lastlog(void);
const char* ood3d_version(void);
void        ood3d_shutdown(void);

#ifdef __cplusplus
}
#endif
#endif
