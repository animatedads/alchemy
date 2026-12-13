/* CornermanGridService.cls -- Cornerman as a resident service of the estate's grid emulator (witness v0.1-dev4).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), Cornerman chat, 12 Dec 2026.  Expectations GW20-GW33 sealed in
 * REQ-00010951 before the code.
 *
 * The contract is the emulator's own (rexxos_grid_emulator dev9/dev10, emu.service and emu.servicestore):
 *   init; attribute state (one string); effects(request) -> NONE | EXTERNAL; handle(request, world).
 * The emulator owns durability, the backup, takeover, fencing and residency.  This class has none of that: no
 * retry, no checkpoint, no failover code, and no shell command (process-mode MIs have none).
 *
 * Cornerman (oorexx_cornerman v0.1-dev20) is used unchanged, through ShCornermanBroker~dispatch.  Its tenant files
 * live in the Storage Fabric as the emulator's named objects, one object per file (hex of the bytes).  The state
 * string is the manifest: one line per file, "object path sha256".  Every file read back is checked against its
 * SHA-256 (GW22).
 *
 * A request is one line:  T=<UTC ISO time> TENANT=<id> OP=<operation> key=value ...
 * Values are percent-encoded (%25 %20 %09 %0A %0D %3D).  The time is the request's own, so a takeover cannot change
 * an answer (GW25).  The reply is the operation, ok, Cornerman's result code and the SHA-256 of a canonical form of
 * Cornerman's result value; it carries no tenant text.
 *
 * Every file and Cornerman call is in CgwWorkspace.cls (granted on the SERVICE line); this class keeps only the
 * contract and its world calls, under the MI security manager.
 * Environment (set by run_tests.sh): CGW_HOLD (oorexx_slam_sleeperhold_v0.3/), CGW_CM (oorexx_cornerman_v0.1-dev20/),
 * CGW_BRIDGE (crypto bridge json), CGW_SCRATCH (a folder for per-request scratch folders).
 */
::class CornermanGridService public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-13"

::method init
  expose manifest
  manifest = ""

::attribute state get
  expose manifest
  return manifest

::attribute state set
  expose manifest
  use strict arg manifest

::method effects
  /* dev6 (GW42): a second opinion's send acts outside, once; every other operation stays inside Cornerman */
  use strict arg request
  if .CgwWorkspace~parse(request)~op == "OPINION.SEND" then return "EXTERNAL"
  return "NONE"

::method handle
  expose manifest
  use strict arg request, world
  req = .CgwWorkspace~parse(request)
  /* the tenant files, from the Storage Fabric, each checked against the manifest before anything is made */
  old = .directory~new
  files = .directory~new
  do line over manifest~makeArray("0a"x)
    if line = "" then iterate
    parse var line obj path sha .
    data = world~read(obj)~x2c
    if .CgwWorkspace~sha(data) \== sha then raise syntax 93.900 array("object" obj "for" path "does not match its SHA-256")
    files[path] = data
    old[path] = obj sha
  end
  scratch = .CgwWorkspace~scratchFolder
  store = scratch"store/"
  do path over files~allIndexes
    .CgwWorkspace~putFile(store, path, files[path])
  end
  out = .CgwWorkspace~run(req, store, scratch)
  /* dev6: what Cornerman dispatched goes out as the request's effect, once; the emulator never sends it again */
  do s over out~sends
    world~send(s[1], s[2])
  end
  reply = out~reply
  /* what changed goes back as objects; the manifest names exactly the files there are now */
  now = .CgwWorkspace~listFiles(store)
  lines = .array~new
  do path over now~allIndexes~sort
    data = now[path]
    sha = .CgwWorkspace~sha(data)
    obj = "f." || .CgwWorkspace~sha(path)~left(40)
    if \old~hasIndex(path) then world~write(obj, data~c2x)
    else if old[path]~word(2) \== sha then world~write(obj, data~c2x)
    lines~append(obj path sha)
  end
  manifest = lines~makeString("L", "0a"x)
  .CgwWorkspace~removeFolder(scratch)
  return reply

::requires "CgwWorkspace.cls"
