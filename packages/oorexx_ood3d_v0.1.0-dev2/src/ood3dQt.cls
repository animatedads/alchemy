/* ood3dQt.cls -- the routine of ood3d's Qt6 host (library ood3dqt, native/ood3d_qt.cpp).
 * Ood3DHost loads this file only on ooDialog's Qt6 renderer, so ooDialog/WASM never
 * looks for the library.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
 * Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.  CPL 1.0 (file LICENSE). */
::routine ood3dqt_call public external "LIBRARY ood3dqt ood3dqt_call"
