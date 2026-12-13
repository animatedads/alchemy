# oorexxwasm 0.2.5 in the Alchemy estate

This directory is the npm package `oorexxwasm` 0.2.5 by Josep Maria Blasco
(ooRexx 5.3.0, trunk r13591, compiled to WebAssembly for Node.js), unchanged.
Licence: Common Public License 1.0 (CPLv1.0.txt, as shipped).
Upstream: https://github.com/JosepMariaBlasco/oorexxwasm and npm.

Why it is here: Autobuild takes test dependencies from this repository, never
from the network. Packages that must be qualified on ooRexx/WASM (first:
oorexx_crypto_wasm) use it as `${REPO_ROOT}/packages/oorexxwasm_v0.2.5`.

Verification:
* npm tarball oorexxwasm-0.2.5.tgz: sha1 4f3d8384d8b6a0e5cb45856529db1e6bbdabf42c
  (matches the registry's dist.shasum), integrity
  sha512-4tj2IWbKff18hsKmgk3P/On4AY6S6jeVfv/b01/dAd82cj6i6afU1+OLdfXCkvvD1k+nIsZXY7PosbcsrjipiQ==,
  sha256 d2604a2dcfbe8c19ebbb3eb4d373a52ac69a67a8254d9523738c827627f7741d.
* Files are the tarball's `package/` directory byte for byte. Added by the
  estate, and not part of the npm package: this file, integration.json,
  tests/smoke.rex, MANIFEST.sha256.

Known issue: `.js~bytes` drops every byte from the first 00 byte (reported to
Josep Maria Blasco, 13 Dec 2026). See spheres/oorexx_crypto_wasm_gopher_sphere.

Run a program: `node bin/rexx.js prog.rex` (the launcher puts lib/ on PATH).
Packaged for the estate by Claude (Opus 5.5); architecture: Tom Dyer.
