/* Rexxmas Foreign Runtime acceleration (v0.7).
   Architecture/invitation Tom Dyer; code Muse (Meta Muse).

   Estate pattern: accelerator when present, native ooRexx/JS
   fallback always, provider reported, never required. The
   engine runs identically with no Foreign Runtime present.

   What is accelerated, and why only this (measured 22 Dec 2026,
   see README Performance): FFI call overhead is 10-48 us
   depending on arity, versus ~0.15 us for native Rexx string
   operations, and libm double returns are truncated to 9
   significant digits. So scalar Math, strlen/memmem and small
   copies stay in ooRexx (faster and exact); bulk digest goes
   to OpenSSL through the Foreign Runtime, where one call
   replaces seconds of interpreted SHA.

   Discovery, in order:
     1. REXXMAS_NO_FOREIGN=1 (or any non-empty, non-"0" value)
        disables acceleration entirely.
     2. REXXMAS_FOREIGN_DIR: directory holding foreign.cls.
     3. vendor/foreign relative to the package root (the parent
        of src/), as shipped in the v0.7 zip.
     4. Each REXX_PATH entry holding foreign.cls.
   foreign.cls itself requires the foreign_runtime native
   library, so the host must have its directory on
   LD_LIBRARY_PATH (or the library installed system-wide);
   without that, loading fails cleanly and the fallback runs.
   The shipped libforeign_runtime.so is x86-64 Linux; on other
   platforms supply a matching build via REXXMAS_FOREIGN_DIR.

   Security: only the fixed bridge definition shipped in
   src/bridge/ is loaded, naming only libcrypto sonames. No
   library path or symbol ever comes from JS. All lengths are
   validated in Rexx before every foreign call (the runtime
   does no bounds checking). */

::class JSForeign public
::constant module_version "0.9-dev1"
::constant module_lastChanged "2026-12-22"

::method instance class unguarded
  expose singleton
  if \var("singleton") then singleton = .JSForeign~new
  return singleton

::method init unguarded
  expose loaded attempted disabled foreignClass cryptoLib ,
    foreignVersion foreignDir errorText inBuffer inCapacity ,
    outBuffers
  loaded = 0
  attempted = 0
  disabled = 0
  foreignClass = .nil
  cryptoLib = .nil
  foreignVersion = ""
  foreignDir = ""
  errorText = ""
  inBuffer = .nil
  inCapacity = 0
  outBuffers = .directory~new

/* Directory holding this file (src/), from the package name. */
::method srcDir class unguarded
  parse source . . prog
  slash = lastpos("/", prog)
  if slash = 0 then slash = lastpos("\", prog)
  if slash = 0 then return ""
  return left(prog, slash - 1)

::method fileExists class unguarded
  use strict arg path
  return .stream~new(path)~query("EXISTS") \== ""

::method candidateDirs class unguarded
  dirs = .array~new
  envDir = value("REXXMAS_FOREIGN_DIR",, "ENVIRONMENT")
  if envDir \== "" then dirs~append(envDir)
  src = .JSForeign~srcDir
  if src \== "" then do
    slash = lastpos("/", src)
    if slash > 0 then dirs~append(left(src, slash - 1)"/vendor/foreign")
    dirs~append(src"/../vendor/foreign")
  end
  dirs~append("vendor/foreign")
  rexxPath = value("REXX_PATH",, "ENVIRONMENT")
  do entry over rexxPath~makeArray(":")
    if entry \== "" then dirs~append(entry)
  end
  return dirs

/* Attempt to load once. Returns 1 when OpenSSL digest is
   available through the Foreign Runtime, else 0. Never raises:
   every failure is recorded for accelerationInfo and the
   caller falls back. Guarded on the singleton so concurrent
   engines/continuations serialise the load. */
::method ensureLoaded
  expose loaded attempted disabled foreignClass cryptoLib ,
    foreignVersion foreignDir errorText
  if attempted then return loaded
  attempted = 1
  noForeign = value("REXXMAS_NO_FOREIGN",, "ENVIRONMENT")
  if noForeign \== "" then do
    if noForeign \== "0" then do
      disabled = 1
      errorText = "disabled by REXXMAS_NO_FOREIGN"
      return 0
    end
  end
  signal on syntax name loadFailed
  do dir over .JSForeign~candidateDirs
    path = dir"/foreign.cls"
    if \.JSForeign~fileExists(path) then iterate
    pkg = .context~package~loadPackage(path)
    foreignClass = pkg~findPublicClass("foreign")
    if foreignClass~identityHash == .nil~identityHash then iterate
    foreignVersion = foreignClass~runtimeInfo~runtimeVersion
    foreignDir = dir
    leave
  end
  if foreignClass~identityHash == .nil~identityHash then do
    errorText = "foreign.cls not found (set REXXMAS_FOREIGN_DIR)"
    return 0
  end
  bridge = .JSForeign~srcDir"/bridge/libcrypto.bridge.json"
  cryptoLib = foreignClass~load(bridge)
  /* Verify against a known vector before trusting the path:
     SHA-256("abc") starts ba7816bf. A wrong symbol, wrong
     signature or broken runtime must fail closed here, not
     produce wrong digests later. */
  probe = self~digestRaw("SHA-256", "abc")
  if probe~identityHash == .nil~identityHash then do
    errorText = "libcrypto digest probe failed"
    cryptoLib = .nil
    return 0
  end
  if left(probe, 4) \== "BA7816BF"x then do
    errorText = "libcrypto digest probe mismatch"
    cryptoLib = .nil
    return 0
  end
  loaded = 1
  return 1
  loadFailed:
  cond = condition("O")
  errorText = "foreign load failed: "cond["CODE"] cond["MESSAGE"]
  foreignClass = .nil
  cryptoLib = .nil
  loaded = 0
  return 0

::method digestSize class unguarded
  use strict arg name
  select
    when name == "SHA-1" then return 20
    when name == "SHA-256" then return 32
    when name == "SHA-384" then return 48
    when name == "SHA-512" then return 64
    otherwise return 0
  end

/* Raw digest of a Rexx byte string. Returns the digest bytes
   as a Rexx string, or .nil when acceleration is unavailable
   or the algorithm is unknown. Guarded: buffers are shared. */
::method digest
  use strict arg name, bytes
  if \self~ensureLoaded then return .nil
  return self~digestRaw(name, bytes)

::method digestRaw
  expose foreignClass cryptoLib inBuffer inCapacity outBuffers
  use strict arg name, bytes
  size = .JSForeign~digestSize(name)
  if size = 0 then return .nil
  if cryptoLib~identityHash == .nil~identityHash then do
    /* ensureLoaded probe path: cryptoLib is set before probing,
       so this only happens if called out of order. */
    return .nil
  end
  signal on syntax name digestFailed
  need = max(length(bytes), 1)
  if need > inCapacity then do
    if inBuffer~identityHash \== .nil~identityHash then inBuffer~close
    inCapacity = need * 2
    inBuffer = foreignClass~buffer(inCapacity)
  end
  if length(bytes) > 0 then do
    dummy = inBuffer~putBytes(0, bytes)
  end
  outBuffer = outBuffers[size]
  if outBuffer~identityHash == .nil~identityHash then do
    outBuffer = foreignClass~buffer(size)
    outBuffers[size] = outBuffer
  end
  select
    when name == "SHA-1" then ,
      cryptoLib~sha1(inBuffer, length(bytes), outBuffer)
    when name == "SHA-256" then ,
      cryptoLib~sha256(inBuffer, length(bytes), outBuffer)
    when name == "SHA-384" then ,
      cryptoLib~sha384(inBuffer, length(bytes), outBuffer)
    otherwise ,
      cryptoLib~sha512(inBuffer, length(bytes), outBuffer)
  end
  return outBuffer~getBytes(0, size)
  digestFailed:
  return .nil

::method digestBytes class unguarded
  use strict arg name, bytes
  return .JSForeign~instance~digest(name, bytes)

/* Provider report. Triggers the one-time load attempt so the
   answer is definitive, not "not tried yet". */
::method accelerationInfo class unguarded
  inst = .JSForeign~instance
  loaded = inst~ensureLoaded
  return inst~infoDirectory(loaded)

::method infoDirectory
  expose disabled foreignVersion foreignDir errorText
  use strict arg loaded
  info = .directory~new
  info["disabled"] = disabled
  info["foreignPresent"] = loaded
  info["foreignVersion"] = foreignVersion
  info["foreignDir"] = foreignDir
  info["error"] = errorText
  features = .directory~new
  if loaded then features["digest"] = "foreign:libcrypto"
  else features["digest"] = "fallback:js"
  features["base64"] = "oorexx:string"
  features["textCodec"] = "oorexx:bulk-string"
  features["math"] = "oorexx:series"
  features["stringSearch"] = "oorexx:pos"
  features["typedArrayIndices"] = "oorexx:index-hook"
  info["features"] = features
  return info
