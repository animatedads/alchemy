/* BrowserFiles.cls - the folders between Cornerman's plugin store, the
   browser host and its workers. Architecture: Tom Dyer. Code: Claude
   (Opus 5.6), 23 Dec 2026, lane cornerman-browser.

   spool/<worker>/in/<order>.json      host -> worker
   spool/<worker>/out/<order>.json     worker -> host
   spool/<worker>/busy                 the order in hand
   spool/<worker>/pending/<id>.json    what waits for a person
   spool/<worker>/decided/<id>         yes or no, from bin/approve.rex
   A file appears whole: it is written under another name and renamed.    */
::class BrowserFiles public
::method module_version class
  return "0.1-dev8"
::method module_lastChanged class
  return "2026-12-24"
::method read class
  use strict arg file
  if \.File~new(file)~isFile then return .nil          /* a pipe would never answer */
  s = .stream~new(file)
  if s~open("read") \== "READY:" then return .nil
  t = ""
  if s~chars > 0 then t = s~charIn(1, s~chars)
  s~close
  return t
/* a file of /proc: it says that it is empty, and is not */
::method readProc class
  use strict arg file
  if \.File~new(file)~exists then return .nil
  s = .stream~new(file)
  if s~open("read") \== "READY:" then return .nil
  t = ""
  do while s~state == "READY" & t~length < 2000000
    t = t || s~charIn(, 4096)
  end
  s~close
  if t == "" then return .nil
  return t
::method write class
  use strict arg file, text
  tmp = file || ".tmp"
  call SysFileDelete tmp
  s = .stream~new(tmp)
  if s~open("write replace") \== "READY:" then return 0
  s~charOut(text)
  s~close
  call SysFileDelete file              /* SysFileMove does not replace a file */
  return SysFileMove(tmp, file) = 0
::method remove class
  use strict arg file
  return SysFileDelete(file) = 0
::method makeDir class
  use strict arg dir
  if SysIsFileDirectory(dir) then return 1
  /* 448 is 0700: only the owner */
  parent = dir~left(max(0, dir~lastPos("/") - 1))
  if parent \== "" then if \self~makeDir(parent) then return 0
  if SysMkDir(dir, 448) \= 0 then return SysIsFileDirectory(dir)
  return 1
::method list class
  /* names in a folder that end so, oldest name first */
  use strict arg dir, ending
  call SysFileTree dir || "/*" || ending, "found.", "FO"
  out = .array~new
  do i = 1 to found.0
    out~append(found.i~substr(found.i~lastPos("/") + 1))
  end
  return out~sort
::method folders class
  use strict arg dir
  call SysFileTree dir || "/*", "found.", "DO"
  out = .array~new
  do i = 1 to found.0
    out~append(found.i~substr(found.i~lastPos("/") + 1))
  end
  return out~sort
::method safeName class
  use strict arg name
  if name == "" | name~length > 64 then return 0
  return name~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-") = 0

/* SHA-256 through the estate's crypto package, by OpenSSL and Foreign
   Runtime when that is there and by crypto's own ooRexx otherwise. */
::method digest class
  expose provider
  use strict arg text
  if \var("provider") then provider = self~installProvider
  return .SHA256~new(text)~digest~lower
::method cryptoProvider class
  expose provider
  if \var("provider") then provider = self~installProvider
  return provider
::method installProvider class private
  file = .SHA256~package~name
  dir = file~left(file~lastPos("/") - 1)
  bridge = dir~left(dir~lastPos("/")) || "native/openssl_direct.bridge.json"
  if \.File~new(bridge)~exists then return "ooRexx"
  signal on syntax name notThere
  dummy = .CryptoForeignRuntimeInstaller~install(bridge)
  if .SHA256~new("abc")~digest~lower~left(16) \== "ba7816bf8f01cfea" then return "WRONG"
  return "Foreign Runtime"
  notThere:
  return "ooRexx"

/* An entry of Cornerman's CmPluginStore (CornermanPlugins.cls, dev23 to
   dev30): CMSTORE/1 <key in hex> <time>, a line feed, the value. */
::method readEntry class
  use strict arg file
  t = self~read(file)
  if t~identityHash == .nil~identityHash then return .nil
  parse var t head "0a"x value
  parse var head magic key .
  if magic \== "CMSTORE/1" | key == "" | \key~datatype("X") then return .nil
  return .array~of(key~x2c, value)
::method removeEntry class
  use strict arg dir, key
  return self~remove(dir || "/" || self~digest(key) || ".e")
::method writeEntry class
  use strict arg dir, key, value
  if \self~makeDir(dir) then return 0
  when = .DateTime~new~toTimeZone(0)~isoDate~left(19) || "Z"
  return self~write(dir || "/" || self~digest(key) || ".e", "CMSTORE/1" key~c2x when || "0a"x || value)
::requires "rxunixsys" LIBRARY
::requires "crypto.cls"
::requires "CryptoForeignRuntimeProvider.cls"
