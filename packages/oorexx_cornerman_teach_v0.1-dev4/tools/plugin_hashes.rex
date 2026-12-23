/* plugin_hashes.rex -- writes the sha256 of every file the Cornerman registry loads into cornerman.plugin.json
 * (contract 2.1 "package"), or checks them (TP01). Progress goes through oorexx_logging (CmTeachLog).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 21 Dec 2026. Package oorexx_cornerman_teach v0.1-dev2.
 * Usage: rexx tests/with_crypto.rex tools/plugin_hashes.rex write|check                                  */
numeric digits 20
parse arg mode .
if mode \== "write" & mode \== "check" then do
  say "usage: plugin_hashes.rex write|check"
  return 2
end
parse source . . me
dir = filespec("location", me)
dir = dir~left(dir~length - 1)
dir = filespec("location", dir)
log = .CmTeachLog~new("", .true)
mf = dir || "cornerman.plugin.json"
s = .stream~new(mf)
m = .CmTeachJson~parse(s~charIn(1, s~chars))
s~close
loaded = .array~of("CmTeachSurface.cls", "CmTeachMcp.cls", "CmTeachStore.cls", "CmTeachJson.cls", "CmTeachSpace.cls")
files = .Array~new
bad = 0
do f over loaded
  t = .stream~new(dir || f)
  h = .SHA256~new(t~charIn(1, t~chars))~digest~lower
  t~close
  e = .Directory~new
  e["path"] = f
  e["sha256"] = h
  files~append(e)
  if mode == "check" then do
    want = ""
    do x over m["package"]["files"]
      if x["path"] == f then want = x["sha256"]
    end
    if want == h then log~info(.TeachTool~new, "teach", "PASS" f h~left(16))
    else do
      log~info(.TeachTool~new, "teach", "FAIL" f "is" h~left(16) "manifest has" want~left(16))
      bad = bad + 1
    end
  end
  else log~info(.TeachTool~new, "teach", f h~left(16))
end
if mode == "check" then return (bad > 0)
m["package"]["files"] = files
s = .stream~new(mf)
s~open("write replace")
s~charOut(.CmTeachJson~pretty(m) || "0a"x)
s~close
log~info(.TeachTool~new, "teach", "manifest written:" loaded~items "files")
return 0
::class TeachTool
::requires "CmTeachJson.cls"
::requires "CmTeachLog.cls"
