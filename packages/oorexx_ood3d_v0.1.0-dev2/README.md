# ood3d v0.1.0-dev2: 3D viewports for ooDialog

Architecture: Tom Dyer. Code: Claude (Opus 5.5). Lane `oodialog-3d` on Rasen Falcon.
Licence: CPL 1.0 (file `LICENSE`), the licence of ooDialog. The renderer includes
`sokol_gfx.h` and `sokol_shape.h` by Andre Weissflog under the zlib licence (see `NOTICE.md`).

## What it is

One C renderer core and one ooRexx API for 3D views in ooDialog programs, on
Windows, Linux and the browser:

| Platform | Backend | Host | State |
|---|---|---|---|
| ooDialog/WASM (browser) | WebGL2 | `web/ood3d-web.js`: a 2D canvas over a control; one hidden WebGL2 canvas draws every view | built by `tools/ood3dbuild.rex wasm` (needs Emscripten) |
| Linux, ooDialog Qt6 renderer | GL 4.1 core | `native/ood3d_qt.cpp` (`libood3dqt.so`): one offscreen GL context; a plain QWidget over the control shows each frame. oodqt is not changed | built by `tools/ood3dbuild.rex qt`; t3d01 passes on Qt 6.4 under Xvfb (Mesa) |
| Windows, upstream ooDialog | D3D11 | a child window over the control | next; not testable here |

The scene belongs to ooRexx. `OodScene3D` (`src/ood3dScene.cls`, no ooDialog needed)
keeps the ids and queues every change as one line of the command language below.
`OodViewport3D` (`src/ood3d.cls`) lays a view over any control and, on `present`, sends
the queued lines as one batch and draws. The core keeps GPU copies and the CPU positions
it needs for picking, nothing else.

```rexx
scene = .OodScene3D~new
red   = scene~material("lit", 0.9, 0.1, 0.1)
crate = scene~node(scene~box(1, 1, 1), red)
scene~place(crate, 0, 0, 0, 0, 30, 0)          -- x y z, rotation about X Y Z in degrees
view  = .OodViewport3D~new(scene)
view~showOn(self~newStatic(IDC_VIEW))          -- in initDialog: any control of the dialog
view~lookAt(0, 2, 6)
say view~present                               -- "" or ERR lines
hit = view~pick(self~newStatic(IDC_VIEW), x, y)  -- .nil, or an OodPick3D: node x y z
```

Several views of one scene: `scene~present(front, top, side)` sends the changes once and
draws each. The mouse goes to the control under the view, so ooDialog's own mouse
connections give the x and y for `pick`.

## Scope of version 1 (frozen, standing rule REQ-00011313)

In: meshes (given data; box, sphere, plane, cylinder, torus), materials unlit, lit
(Blinn-Phong) and wire, directional and point lights (4) plus ambient, perspective,
orthographic or given matrices, picking, several views of one scene, see-through colours.
Next within v1: sprite/billboard, text, glTF 2.0 loading.
Not in v1: shadows, post-processing, skeletal animation, particles, user shaders,
physically based materials, WebGPU. A change is asked for on lane `oodialog-3d`,
naming the program that needs it now.

## The command language (one line each; `#` starts a comment)

| Command | Meaning |
|---|---|
| `box ID W H D` · `sphere ID R [SLICES STACKS]` · `plane ID W D` · `cylinder ID R H [SLICES]` · `torus ID R RING [SIDES RINGS]` | built-in meshes |
| `mesh ID NV NI x y z nx ny nz ... i ...` | a mesh: NV vertices of six numbers, NI triangle indices |
| `mat ID unlit\|lit\|wire R G B [A [SHININESS]]` | colour parts 0 to 1; A below 1 is drawn after the solid things |
| `node ID MESH MAT` | one mesh drawn with one material |
| `trs ID tx ty tz rx ry rz sx sy sz` | scale, rotate about X then Y then Z (degrees), move |
| `xform ID m0 ... m15` | a model matrix, column-major |
| `show ID 1\|0` · `del node\|mesh\|mat ID` · `reset` | |
| `lookat VP ex ey ez tx ty tz [ux uy uz]` · `persp VP FOVY NEAR FAR` · `ortho VP HEIGHT NEAR FAR` | camera of viewport VP |
| `viewm VP m0..m15` · `projm VP m0..m15` | camera matrices from Maths (OpenGL clip conventions) |
| `clear VP R G B [A]` · `ambient R G B` · `light N dir\|point R G B X Y Z` · `light N off` | |

A batch answers `""`, or one `ERR <line> <command>: <reason>` line per refused line; the
other lines still take effect.

## Files

`native/ood3d_qt.cpp`, `native/CMakeLists.txt`, `src/ood3dQt.cls` the Qt6 host (the .cls is loaded only on
Qt, because ooRexx resolves an external library when the file loads) ·
`native/ood3d.h`, `native/ood3d.c` the core (backend chosen at build: `SOKOL_GLES3`,
`SOKOL_GLCORE`, `SOKOL_D3D11`) · `native/ood3d_web.c` WebGL2 context for WASM ·
`web/ood3d-web.js` the page host (`window.__ood3d`) · `src/ood3d.cls`,
`src/ood3dScene.cls` the ooRexx API · `tools/ood3dbuild.rex` the build ·
`vendor/sokol` sokol at commit `ca779ed` · `tests/t_core_egl.c` headless core test on
Mesa GLES3 · `tests/ood/t3d01_views.*` browser test for the port's `tools/oodtest.py` ·
`scene-test.rex` headless test of the scene class · `qualification/` evidence.

## Build and test

```
rexx scene-test.rex
rexx tools/ood3dbuild.rex native
rexx tools/ood3dbuild.rex wasm
rexx tools/ood3dbuild.rex qt
```

On Qt, with the Qt6 kit's harness (it stages the program with ooDialog's files; `--tree` adds ood3d's):
`rexx tools/oodqt_test.rex --platform xcb --tree <ood3d>/src <ood3d>/tests/ood/t3d01_views.rex`
with `libood3dqt.so` beside `liboodqt.so` on `LD_LIBRARY_PATH`.

`wasm` writes `dist/ood3d.cls` (the Rexx classes, the page host and the module in one
file) and `dist/ood3dScene.cls`. Put both beside a program, with ooDialog/WASM's files.
To run the browser test from an ooDialog/WASM checkout:
`python3 tools/oodtest.py --tree <ood3d>/dist <ood3d>/tests/ood/t3d01_views.rex`.

## How the Qt6 host finds a control

The Rexx side asks oodqt for the control's global rectangle (`.oodn~op(control, "rect")`) and its
dialog's title. The host walks the top-level widgets with that title, newest first, and takes the
outermost widget whose `mapToGlobal` rectangle is the same. The same Qt call is used on both sides,
in the same process, so it also holds on Wayland. Only public Qt is used.

## How the browser host finds a control

It reads, never changes, the ooDialog/WASM page runtime: `__ood.dialogs.get(key).ctrls.get(id).el`,
with key and id from `.oodn~target(control)`. The one change it makes is to give a static
element `position: relative` so the view can lie over it. A contract op in the port
(`g3d.attach`) would replace this reading; it is asked for on the port's lane.
