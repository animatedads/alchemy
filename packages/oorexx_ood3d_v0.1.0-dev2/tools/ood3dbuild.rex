/* ood3dbuild.rex -- build dist/ for ood3d.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).
 * Copyright Tom Dyer, Alchemy Project, Rasen Falcon 2026.  CPL 1.0 (file LICENSE).
 *
 * usage, from the package directory:
 *   rexx tools/ood3dbuild.rex [wasm] [native] [all]      (default: all)
 *
 *   wasm    compile native/ood3d.c + native/ood3d_web.c with Emscripten (WebGL2) into
 *           build/ood3d-wasm.js (one file: the .wasm is inside it), then write
 *           dist/ood3d.cls = src/ood3d.cls with the page host and the module as its
 *           resource ood3djs.  Emscripten is taken from $EMSDK, else ~/emsdk.
 *   qt      build native/CMakeLists.txt (libood3dqt.so, the Linux host for ooDialog's Qt6
 *           renderer) into build/qt.  Needs Qt6 (Gui, Widgets), OpenGL and ooRexx's headers:
 *           OOREXX_PREFIX, else /usr.
 *   native  compile the headless core test (Mesa GLES3 through EGL) to build/t_core_egl
 *           and run it.  Needs gcc, EGL and GLESv2.
 *
 * Every step is logged.  The answer is 0 when every step passed. */
parse arg targets
if targets = "" then targets = "all"
if wordpos("all", targets) > 0 then targets = "wasm qt native"
sokol = value("OOD3D_SOKOL", , "ENVIRONMENT")
if sokol = "" then sokol = "vendor/sokol"
call log "sokol from" sokol
if \sysFileExists(sokol"/sokol_gfx.h") then do
  call log "FAIL: no sokol_gfx.h in" sokol "(set OOD3D_SOKOL to the sokol checkout)"
  return 1
end
call sysMkDir "build"
call sysMkDir "dist"
failed = 0
if wordpos("wasm", targets) > 0 then failed = failed + buildWasm(sokol)
if wordpos("qt", targets) > 0 then failed = failed + buildQt()
if wordpos("native", targets) > 0 then failed = failed + buildNative(sokol)
if failed = 0 then call log "done: every step passed"
else call log "done:" failed "step(s) FAILED"
return failed

buildWasm: procedure
  use arg sokol
  emsdk = value("EMSDK", , "ENVIRONMENT")
  if emsdk = "" then emsdk = value("HOME", , "ENVIRONMENT")"/emsdk"
  if \sysFileExists(emsdk"/emsdk_env.sh") then do
    call log "FAIL wasm: no emsdk_env.sh in" emsdk
    return 1
  end
  exports = "_ood3d_web_init,_ood3d_exec,_ood3d_render,_ood3d_pick,_ood3d_stats,_ood3d_lastlog,_ood3d_version,_malloc,_free"
  flags = "-O2 -std=c99 -DSOKOL_GLES3 -Inative -I"sokol "-I"sokol"/util"
  flags = flags "-sMODULARIZE=1 -sEXPORT_NAME=Ood3dModule -sSINGLE_FILE=1 -sENVIRONMENT=web"
  flags = flags "-sMIN_WEBGL_VERSION=2 -sMAX_WEBGL_VERSION=2 -sALLOW_MEMORY_GROWTH=1 -sFILESYSTEM=0"
  flags = flags "-sEXPORTED_FUNCTIONS="exports
  flags = flags "-sEXPORTED_RUNTIME_METHODS=UTF8ToString,stringToUTF8,lengthBytesUTF8"
  cmd = "emcc" flags "native/ood3d.c native/ood3d_web.c -o build/ood3d-wasm.js"
  call log "wasm: emcc --version"
  address system 'bash -c "source' emsdk'/emsdk_env.sh >/dev/null 2>&1 && emcc --version | head -1"'
  call log "wasm:" cmd
  address system 'bash -c "source' emsdk'/emsdk_env.sh >/dev/null 2>&1 &&' cmd '"'
  if rc \= 0 then do
    call log "FAIL wasm: emcc rc" rc
    return 1
  end
  call log "wasm: build/ood3d-wasm.js is" stream("build/ood3d-wasm.js", "C", "QUERY SIZE") "bytes"
  return embed()

embed: procedure                   -- dist/ood3d.cls: the template, the page host, the module
  host = readLines("web/ood3d-web.js")
  module = readLines("build/ood3d-wasm.js")
  tmpl = readLines("src/ood3d.cls")
  out = .stream~new("dist/ood3d.cls")
  out~open("WRITE REPLACE")
  placed = 0
  do line over tmpl
    if line == "@@OOD3DJS@@" then do
      placed = placed + 1
      do l over host
        out~lineout(l)
      end
      do l over module
        out~lineout(l)
      end
    end
    else out~lineout(line)
  end
  out~close
  if placed \= 1 then do
    call log "FAIL embed: the template has" placed "@@OOD3DJS@@ lines, not 1"
    return 1
  end
  call log "embed: dist/ood3d.cls is" stream("dist/ood3d.cls", "C", "QUERY SIZE") "bytes"
  scene = readLines("src/ood3dScene.cls")
  out = .stream~new("dist/ood3dScene.cls")
  out~open("WRITE REPLACE")
  do line over scene
    out~lineout(line)
  end
  out~close
  call log "embed: copied src/ood3dScene.cls to dist/"
  qtLines = readLines("src/ood3dQt.cls")
  out = .stream~new("dist/ood3dQt.cls")
  out~open("WRITE REPLACE")
  do line over qtLines
    out~lineout(line)
  end
  out~close
  call log "embed: copied src/ood3dQt.cls to dist/"
  return 0

buildQt: procedure
  prefix = value("OOREXX_PREFIX", , "ENVIRONMENT")
  if prefix = "" then prefix = "/usr"
  cmd = "cmake -S native -B build/qt -DOOREXX_PREFIX="prefix
  call log "qt:" cmd
  address system cmd
  if rc \= 0 then do
    call log "FAIL qt: cmake rc" rc
    return 1
  end
  call log "qt: cmake --build build/qt"
  address system "cmake --build build/qt"
  if rc \= 0 then do
    call log "FAIL qt: build rc" rc
    return 1
  end
  call log "qt: build/qt/libood3dqt.so is" stream("build/qt/libood3dqt.so", "C", "QUERY SIZE") "bytes"
  return 0

buildNative: procedure
  use arg sokol
  flags = "-std=c99 -O1 -w -DSOKOL_GLES3 -D_POSIX_C_SOURCE=200809L -Inative -I"sokol
  cmd = "gcc" flags "native/ood3d.c tests/t_core_egl.c -o build/t_core_egl -lEGL -lGLESv2 -lm"
  call log "native:" cmd
  address system cmd
  if rc \= 0 then do
    call log "FAIL native: gcc rc" rc
    return 1
  end
  call log "native: running build/t_core_egl"
  address system "cd tests && ../build/t_core_egl"
  if rc \= 0 then do
    call log "FAIL native: t_core_egl rc" rc
    return 1
  end
  return 0

readLines: procedure
  use arg name
  s = .stream~new(name)
  s~open("READ")
  lines = s~arrayIn
  s~close
  return lines

log: procedure
  say "ood3dbuild:" time() arg(1)
  return
