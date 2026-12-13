/* CgwWorkspace.cls -- the CORNERMAN service's working folder and its one Cornerman call (witness v0.1-dev4).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), Cornerman chat, 12 Dec 2026.
 * Granted on the SERVICE line (grant=CgwWorkspace.cls): it runs outside the MI security manager, as the emulator's
 * grant= allows and logs.  Why: Cornerman (a package this one requires) works on a store folder of files, and a
 * service is not told its MI root (GridWorld has read, write and send only), so its scratch folder cannot be put
 * inside the root.  The scratch folder holds working copies for one request and is removed before the reply; the
 * durable state is only in the Storage Fabric, through world.  No shell command, no retry, no recovery logic. */
::class CgwWorkspace public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-13"

/* ---- one Cornerman call: used by handle, and by the fidelity check over an ordinary store (GW24) ---- */
::method run class
  use strict arg req, store, scratch
  hold = value("CGW_HOLD", , "ENVIRONMENT")
  cm = value("CGW_CM", , "ENVIRONMENT")
  bridge = value("CGW_BRIDGE", , "ENVIRONMENT")
  clock = .ShClock~new
  clock~fixed = .DateTime~fromIsoDate(req~time || ".000000")
  /* a vault is required by the broker; this one holds nothing and is made fresh in the scratch folder */
  vault = .ShKeyVault~new(scratch"vault.key", copies("5a", 32))
  b = .ShCornermanBroker~new(store, hold, cm, vault, .ShRecordedTransport~new, clock, bridge, scratch"logs")
  /* dev6 (GW42): with CGW_IDKEY set (a scratch test key), Cornerman dispatches outside calls (ASYNC) and takes its
     identifiers from this request's RID; the tenant's test provider key lives in this request's scratch vault only */
  idKey = value("CGW_IDKEY", , "ENVIRONMENT")
  if idKey \== "" then do
    b~opinionMode = "ASYNC"
    b~idSource = .ShRequestIds~new(idKey, req~rid)
    vault~store(req~tenant, "xai", value("CGW_TESTKEY", , "ENVIRONMENT"), "1.00", "10.00")
  end
  select
    when req~op == "OPINION.CONFIRM" then r = b~confirm(req~args["quoteId"], req~tenant, "user@example.test")
    when req~op == "OPINION.RECEIVE" then r = b~receive(req~args["quoteId"], req~tenant, req~args["requestSha"], req~args["status"], req~args["body"])
    otherwise r = b~dispatch("SLEEPERHOLD." || req~op, req~args, req~tenant)
  end
  out = .directory~new
  out~sends = .array~new
  extra = ""
  if req~op == "OPINION.SEND" & r~ok then if r~code == "DISPATCHED" then do
    out~sends~append(.array~of("PROVIDER." || r~value["provider"], r~value["body"]))
    extra = " requestSha=" || r~value["requestSha256"]
  end
  v = ""
  /* a result that names a file names it inside this request's scratch folder: the folder is not part of the answer */
  if r~ok then v = .CgwWorkspace~canonical(r~value)~changeStr(store, "<store>/")~changeStr(scratch, "<scratch>/")
  verdict = ""
  if r~ok then if r~value~isA(.Directory) then if r~value~hasIndex("verdict") then verdict = " verdict=" || r~value["verdict"]
  out~reply = req~op "ok=" || (r~ok = 1) "code=" || r~code || verdict || extra "value=" || .CgwWorkspace~sha(v)~left(16)
  return out

::method parse class
  use strict arg request
  d = .directory~new
  d~args = .directory~new
  d~rid = ""
  do w over request~makeArray(" ")
    if w = "" then iterate
    parse var w k "=" v
    v = .CgwWorkspace~unescape(v)
    select
      when k == "T" then d~time = v
      when k == "RID" then d~rid = v
      when k == "TENANT" then d~tenant = v
      when k == "OP" then d~op = v~upper
      otherwise d~args[k] = v
    end
  end
  return d

::method unescape class
  use strict arg v
  out = ""
  do while v~pos("%") > 0
    parse var v head "%" +1 hex +2 v
    out = out || head || hex~x2c
  end
  return out || v

::method canonical class
  /* a canonical string of a result value: directory keys sorted; arrays in order; strings as they are */
  use strict arg v
  select
    when v~isA(.String) then return "s" || v~length || ":" || v
    when v~isA(.Directory) | v~isA(.StringTable) | v~isA(.Table) then do
      out = "{"
      do k over v~allIndexes~sort
        out = out || k || "=" || .CgwWorkspace~canonical(v[k]) || ";"
      end
      return out || "}"
    end
    when v~isA(.Array) then do
      out = "["
      do i = 1 to v~items
        out = out || .CgwWorkspace~canonical(v[i]) || ","
      end
      return out || "]"
    end
    otherwise return "o:" || v~class~id
  end

::method sha class
  use strict arg data
  return .CryptoHash~hashString(data, "SHA256")~lower

::method scratchFolder class
  base = value("CGW_SCRATCH", , "ENVIRONMENT")
  if base == "" then base = "/tmp/"
  if base~right(1) \== "/" then base = base"/"
  f = SysTempFileName(base"cgws-?????????")
  call SysMkDir f
  call SysMkDir f"/store"
  call SysMkDir f"/logs"
  return f"/"

::method putFile class
  use strict arg root, path, data
  parts = path~makeArray("/")
  dir = root
  do i = 1 to parts~items - 1
    dir = dir || parts[i] || "/"
    call SysMkDir dir
  end
  s = .stream~new(root || path)
  s~open("write replace")
  s~charOut(data)
  s~close

::method listFiles class
  /* path (relative to root) -> bytes, for every file under root */
  use strict arg root
  out = .directory~new
  call SysFileTree root"*", "f.", "FSO"
  do i = 1 to f.0
    p = f.i
    s = .stream~new(p)
    s~open("read")
    data = s~charIn(1, s~chars)
    s~close
    if data == .nil then data = ""
    out[p~substr(root~length + 1)] = data
  end
  return out

::method removeFolder class
  /* this request's own scratch folder only: its files, then its folders deepest first */
  use strict arg root
  call SysFileTree root"*", "f.", "FSO"
  do i = 1 to f.0
    call SysFileDelete f.i
  end
  call SysFileTree root"*", "d.", "DSO"
  dirs = .array~new
  do i = 1 to d.0
    dirs~append(d.i)
  end
  do while dirs~items > 0
    longest = 1
    do i = 2 to dirs~items
      if dirs[i]~length > dirs[longest]~length then longest = i
    end
    call SysRmDir dirs[longest]
    dirs~delete(longest)
  end
  call SysRmDir root~left(root~length - 1)


::requires "CornermanService.cls"
::requires "crypto.cls"
