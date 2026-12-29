/* As400Ifs.cls - stream files: directories with names, under FOLDER/IFS of the host.  open, read, write, lseek and close for programs, and a few commands.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A path never leaves FOLDER/IFS: it is taken apart, . and .. are worked out here, and each part has to be a plain name.  Upper and lower case are the
 * same name, as in IBM's root file system.  Every file is taken for UTF-8 (CCSID 1208): the host keeps no CCSID beside it.
 * Authority: everybody may read; to change or remove a file one is its owner or has *ALLOBJ.  The numbers of the flags are those of IBM's fcntl.h. */
::requires "As400Core.cls"
::requires "As400Database.cls"

::class As400Ifs public inherit As400Module
::method init
  expose root system
  use strict arg system
  root = system~root"/IFS"; if \SysIsFileDirectory(root) then do; call SysMkDir root; call SysMkDir root"/home"; call SysMkDir root"/tmp"; end
/* /home/tom/../x -> .Array of the names; or an escape */
::method partsOf private
  use strict arg path, job
  p = path~strip; if p == "" then call as400Escape "CPFA0A9", "The path has no name."; if p~left(1) \== "/" then p = "/home/"job~user~name~lower"/"p
  out = .array~new
  do n over p~makeArray("/")
    if n == "" | n == "." then iterate; if n == ".." then do; if out~items > 0 then out~delete(out~items); iterate; end
    if n~length > 255 | n~verify(xrange("00"x, "1F"x) || "7F"x || "\*?"'"', "M") > 0 then call as400Escape "CPFA0A9", "'"n"' is no name of a file here."; out~append(n)
  end
  if out~items > 0 then if wordPos(out[1]~upper, "QSYS.LIB QDLS QOPENSYS QNTC QFILESVR.400") > 0 then call as400Escape "ALC0099", "/"out[1] "is another file system, which programs cannot open as stream files here."
  return out
::method hostOf private                    /* the parts -> .Array(the path of the host, is it there?).  What is there is found in any case of letters */
  expose root
  use strict arg parts
  at = root; here = .true
  do n over parts
    if here then do; hit = ""; if SysIsFile(at"/"n) | SysIsFileDirectory(at"/"n) then hit = n; else do x over self~names(at); if x~upper == n~upper then do; hit = x; leave; end; end; if hit == "" then here = .false; else n = hit; end
    at = at"/"n
  end
  return .array~of(at, here)
::method names                             /* what a directory of the host has, by name */
  use strict arg at
  call SysFileTree at"/*", "N.", "BO"; out = .array~new; do i = 1 to n.0; out~append(n.i~substr(at~length + 2)); end; return out~sort
::method find                              /* -> .Array(host path, exists, the path as people write it); the directory over it has to be there */
  use strict arg path, job
  p = self~partsOf(path, job); if p~items > 1 then do; q = p~copy; q~delete(q~items); d = self~hostOf(q); if \d[2] | \SysIsFileDirectory(d[1]) then call as400Escape "CPFA0A9", "The directory /"q~makeString("L", "/") "is not there."; end
  h = self~hostOf(p); return .array~of(h[1], h[2], "/"p~makeString("L", "/"))
/* ---- owners and modes: a line for each file, USER MODE /PATH, from the root of the stream files on: the folder can be moved ---- */
::method records private
  expose root records
  if \var("RECORDS") then do; records = .directory~new; if SysIsFile(root".owners") then do; s = .stream~new(root".owners"); do l over s~arrayIn; parse var l u m p; records[p] = .array~of(u, m); end; s~close; end; end; return records
::method keepRecords private
  expose root
  d = self~records; s = .stream~new(root".owners"); s~open("write replace"); do p over d~allIndexes~sort; s~lineOut(d[p][1] d[p][2] p); end; s~close
::method keyOf private
  expose root
  use strict arg h
  return h[1]~substr(root~length + 1)
::method ownerOf
  use strict arg h
  o = self~records[self~keyOf(h)]; if o == .nil then return "QSYS"; return o[1]
::method mine                              /* may this job change it?  or CPFA09C */
  use strict arg h, job
  if self~ownerOf(h) \== job~user~name then if \job~has("*ALLOBJ") then call as400Escape "CPFA09C", "User" job~user~name "is not authorized to change" h[3]"."
::method owned                             /* a new one */
  use strict arg h, job, mode = ""
  if mode == "" then mode = word("0644 0755", 1 + SysIsFileDirectory(h[1])); self~records[self~keyOf(h)] = .array~of(job~user~name, mode); self~keepRecords
::method gone
  use strict arg h
  self~records~remove(self~keyOf(h)); self~keepRecords
/* ---- the bytes ---- */
::method bytesOf
  use strict arg h
  s = .stream~new(h[1]); s~open("read"); n = s~chars; t = ""; if n > 0 then t = s~charIn(1, n); s~close; return t
::method keep
  use strict arg h, bytes
  s = .stream~new(h[1]); s~open("write replace"); s~charOut(bytes); s~close

/* the descriptors of a job, and the procedures that use them */
::class As400Descriptors public inherit As400Module
::constant RDONLY 1
::constant WRONLY 2
::constant RDWR 4
::constant CREAT 8
::constant EXCL 16
::constant CCSID 32
::constant TRUNC 64
::constant APPEND 256
::constant CODEPAGE 8388608
::constant TEXTDATA 16777216
::constant TEXTCREAT 33554432
::method knows class
  use arg name
  return wordPos(name, "open read write lseek close") > 0
::method init
  expose job open
  use strict arg job
  open = .array~new
::method files                             /* what is open: number -> its path */
  expose open
  d = .array~new; do i over open~allIndexes; d~append(i - 1 open[i]["PATH"][3]); end; return d
/* parameters: the bytes of the value that comes back, when the prototype has one, and those of each parameter.  What goes wrong is -1, and a line in the job log says why */
::method call
  expose job
  use arg name, parts
  a = .directory~new; p = parts~copy; want = word("1 3 3 3 2", wordPos(name, "close read write lseek open")); has = p~items > want | name == "open"; f = 1 + has
  signal on syntax name wrong; n = self~send("do_"name, p, f); if has then p[1] = n~d2c(4); a["PARAMETERS"] = p; return a
wrong:
  m = as400Caught(condition("O")); job~send(.As400Message~new("*DIAG", m~id, name":" m~text)); if m~id~left(3) \== "CPF" then do; a["PARAMETERS"] = parts; a["ID"] = m~id; a["TEXT"] = m~text; a["DATA"] = m~data; return a; end
  p = parts~copy; if has then p[1] = "FFFFFFFF"x; a["PARAMETERS"] = p; return a
::method descriptor private
  expose open
  use strict arg bytes
  n = bytes~c2d(4); if n < 0 then f = .nil; else f = open[n + 1]; if f == .nil then call as400Escape "CPFA0D4", "The number" n "is no open file."; return f
::method do_open
  expose job open
  use strict arg p, f
  path = p[f]; z = path~pos("00"x); if z > 0 then path = path~left(z - 1); path = as400Text037(path); g = p[f + 1]~c2d(4)
  known = self~RDONLY + self~WRONLY + self~RDWR + self~CREAT + self~EXCL + self~CCSID + self~TRUNC + self~APPEND + self~CODEPAGE + self~TEXTDATA + self~TEXTCREAT
  if g < 0 | self~both(g, known) \= g then call as400Escape "ALC0099", "open:" g "has a flag that is not modelled."
  do x over .array~of(self~CCSID, self~CODEPAGE, self~TEXTCREAT); if self~both(g, x) > 0 then call as400Escape "ALC0099", "open: O_CCSID, O_CODEPAGE and O_TEXT_CREAT are not modelled: every stream file here is UTF-8 (1208), and O_TEXTDATA translates it."; end
  ways = (self~both(g, 1) > 0) + (self~both(g, 2) > 0) + (self~both(g, 4) > 0); if ways \= 1 then call as400Escape "CPFA0D5", "open wants one of O_RDONLY, O_WRONLY and O_RDWR, and got" g"."
  i = job~system~streams; h = i~find(path, job); writes = self~both(g, 6) > 0
  if h[2] then do
    if SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A0", h[3] "is a directory."; if self~both(g, 8) > 0 & self~both(g, 16) > 0 then call as400Escape "CPFA0A0", h[3] "is there already."
    if writes then i~mine(h, job); if self~both(g, 64) > 0 then do; if \writes then call as400Escape "CPFA0D5", "O_TRUNC wants a file that is open for writing."; i~keep(h, ""); end
  end
  else do; if self~both(g, 8) = 0 then call as400Escape "CPFA0A9", h[3] "is not there."; i~keep(h, ""); i~owned(h, job); end
  d = .directory~new; d["PATH"] = h; d["PLACE"] = 0; d["READS"] = self~both(g, 5) > 0; d["WRITES"] = writes; d["TEXT"] = self~both(g, self~TEXTDATA) > 0; d["APPEND"] = self~both(g, 256) > 0
  k = 1; do while open[k] \== .nil; k += 1; end; open[k] = d; return k - 1
::method both private                      /* the bits that two numbers have in common */
  use strict arg a, b
  return a~d2c(8)~bitAnd(b~d2c(8))~c2d
::method do_read                           /* the bytes as they stand; with O_TEXTDATA in the characters of the job */
  expose job
  use strict arg p, f
  d = self~descriptor(p[f]); if \d["READS"] then call as400Escape "CPFA0D4", d["PATH"][3] "is not open for reading."; n = p[f + 2]~c2d; if n > p[f + 1]~length then call as400Escape "MCH0601", "read:" n "bytes do not go into a field of" p[f + 1]~length"."
  t = job~system~streams~bytesOf(d["PATH"]); if d["TEXT"] then t = as400To037(t); t = t~substr(min(d["PLACE"], t~length) + 1); t = t~left(min(n, t~length)); d["PLACE"] += t~length
  p[f + 1] = t || p[f + 1]~substr(t~length + 1); return t~length
::method do_write
  expose job
  use strict arg p, f
  d = self~descriptor(p[f]); if \d["WRITES"] then call as400Escape "CPFA0D4", d["PATH"][3] "is not open for writing."; n = p[f + 2]~c2d; if n > p[f + 1]~length then call as400Escape "MCH0601", "write:" n "bytes are more than the field has," p[f + 1]~length"."
  i = job~system~streams; t = i~bytesOf(d["PATH"]); if d["TEXT"] then t = as400To037(t); if d["APPEND"] then d["PLACE"] = t~length
  t = t~left(d["PLACE"], "00"x) || p[f + 1]~left(n) || t~substr(d["PLACE"] + n + 1); d["PLACE"] += n; if d["TEXT"] then t = as400From037(t); i~keep(d["PATH"], t); return n
::method do_lseek
  expose job
  use strict arg p, f
  d = self~descriptor(p[f]); n = p[f + 1]~c2d(4); from = p[f + 2]~c2d(4); t = job~system~streams~bytesOf(d["PATH"]); if d["TEXT"] then t = as400To037(t)
  select case from; when 0 then nop; when 1 then n += d["PLACE"]; when 2 then n += t~length; otherwise call as400Escape "CPFA0D5", "lseek counts from 0, 1 or 2, not from" from"."; end
  if n < 0 then call as400Escape "CPFA0D5", "lseek: that is before the beginning."; d["PLACE"] = n; return n
::method do_close
  expose open
  use strict arg p, f
  ignore = self~descriptor(p[f]); open~remove(p[f]~c2d(4) + 1); return 0

/* ---- the commands ---- */
::class As400IfsCommands public mixinclass Object
::method do_crtdir
  use strict arg job, p
  i = self~system~streams; h = i~find(p["DIR"], job); if h[2] then call as400Escape "CPFA0A0", h[3] "is there already."; if SysMkDir(h[1]) \= 0 then call as400Escape "CPFA0A9", h[3] "cannot be made."; i~owned(h, job); job~complete("Directory" h[3] "is created.")
::method do_rmvdir
  use strict arg job, p
  i = self~system~streams; h = i~find(p["DIR"], job); if \h[2] | \SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A9", "There is no directory" h[3]"."; i~mine(h, job)
  if i~names(h[1])~items > 0 then call as400Escape "CPFA0A0", h[3] "is not empty."; if h[3] == "/" then call as400Escape "CPFA09C", "/ stays."; call SysRmDir h[1]; i~gone(h); job~complete("Directory" h[3] "is removed.")
::method do_rmvlnk
  use strict arg job, p
  i = self~system~streams; h = i~find(p["OBJLNK"], job); if \h[2] | SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A9", "There is no file" h[3]"."; i~mine(h, job); call SysFileDelete h[1]; i~gone(h); job~complete("File" h[3] "is removed.")
::method do_wrklnk
  use strict arg job, p
  i = self~system~streams; o = p["OBJ"]; if o == "*" then o = "/"; if o~right(2) == "/*" then o = o~left(o~length - 1); h = i~find(o, job); if \h[2] then call as400Escape "CPFA0A9", h[3] "is not there."
  if \SysIsFileDirectory(h[1]) then do; job~show("*STMF" i~bytesOf(h)~length~right(10) "bytes  " i~ownerOf(h)~left(10) h[3]); return; end; job~show("Directory" h[3]); n = i~names(h[1]); if n~items = 0 then job~show("  (nothing)")
  do x over n; k = .array~of(h[1]"/" || x, .true, x); if SysIsFileDirectory(k[1]) then job~show("  *DIR " " "~copies(17) || "  " i~ownerOf(k)~left(10) x); else job~show("  *STMF" i~bytesOf(k)~length~right(10) "bytes  " i~ownerOf(k)~left(10) x); end
::method memberAt private                  /* /QSYS.LIB/LIB.LIB/FILE.FILE/MBR.MBR -> .Array(source file, member) */
  use strict arg job, path, rights
  parse upper value path~strip with "/QSYS.LIB/" l ".LIB/" f ".FILE/" m ".MBR" rest; if l == "" | f == "" | m == "" | rest \== "" then call as400Escape "CPD0084", "A member is /QSYS.LIB/LIB.LIB/FILE.FILE/MEMBER.MBR, not" path"."
  f = job~locate(f, "*FILE", l, rights); if \f~isA(.As400SourceFile) then call as400Escape "ALC0099", f~qualified "is no source file: stream files go to and from source members here."; return .array~of(f, m)
::method do_cpyfrmstmf
  use strict arg job, p
  i = self~system~streams; h = i~find(p["FROMSTMF"], job); if \h[2] | SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A9", "There is no file" h[3]"."; x = self~memberAt(job, p["TOMBR"], "*OBJOPR *ADD *UPD"); f = x[1]; old = f~member(x[2])
  if old \== .nil & p["MBROPT"] == "*NONE" then call as400Escape "CPFA0A0", "Member" x[2] "is in" f~qualified "already: MBROPT(*REPLACE) or (*ADD)."
  l = i~bytesOf(h)~changeStr("0D"x, "")~makeArray("0A"x); if old \== .nil & p["MBROPT"] == "*ADD" then do; all = old~copy; all~appendAll(l); l = all; end; f~put(as400Name(x[2]), l); job~complete(l~items "lines are in member" x[2] "of" f~qualified".")
::method do_cpytostmf
  use strict arg job, p
  x = self~memberAt(job, p["FROMMBR"], "*USE"); l = x[1]~member(x[2]); if l == .nil then call as400Escape "CPF9815", "There is no member" x[2] "in" x[1]~qualified"."; i = self~system~streams; h = i~find(p["TOSTMF"], job); t = ""
  if h[2] then do; if SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A0", h[3] "is a directory."; if p["STMFOPT"] == "*NONE" then call as400Escape "CPFA0A0", h[3] "is there already: STMFOPT(*REPLACE) or (*ADD)."; i~mine(h, job); if p["STMFOPT"] == "*ADD" then t = i~bytesOf(h); end
  b = .mutableBuffer~new(t); do y over l; b~append(y~strip("T"), "0A"x); end; i~keep(h, b~string); if \h[2] then i~owned(h, job); job~complete(l~items "lines are in" h[3]".")

/* ---- characters: UTF-8 and EBCDIC 037.  A character that 037 does not have becomes X'3F', the substitute ---- */
::routine as400To037 public
  use strict arg t
  if t~verify(xrange("00"x, "7F"x)) > 0 then do                                /* two bytes for A0 to FF; more is not in 037 */
    b = .mutableBuffer~new; i = 1; n = t~length
    do while i <= n
      c = t~subChar(i); if c << "80"x then do; j = t~verify(xrange("00"x, "7F"x), , i); if j = 0 then j = n + 1; b~append(t~substr(i, j - i)); i = j; iterate; end
      if (c == "C2"x | c == "C3"x) & i < n then do; b~append(d2c((c2d(c) - 192) * 64 + c2d(t~subChar(i + 1)) - 128)); i += 2; iterate; end
      b~append("1A"x); i += 1; do while i <= n; if t~subChar(i) << "80"x | t~subChar(i) >>= "C0"x then leave; i += 1; end
    end
    t = b~string
  end
  return t~translate(x2c(as400Latin()), xrange("00"x, "FF"x))
::routine as400From037 public              /* -> UTF-8 */
  use strict arg t
  t = t~translate(x2c(as400Latin(.true)), xrange("00"x, "FF"x)); if t~verify(xrange("00"x, "7F"x)) = 0 then return t
  b = .mutableBuffer~new; do i = 1 to t~length; c = t~subChar(i); n = c2d(c); if n < 128 then b~append(c); else b~append(d2c(192 + n % 64), d2c(128 + n // 64)); end; return b~string
::routine as400Text037 public              /* the characters of a name */
  use strict arg t
  return as400From037(t)
::routine as400Latin                       /* Latin-1 -> 037; or back */
  use strict arg back = .false
  if back then return "000102039C09867F978D8E0B0C0D0E0F101112139D8508871819928F1C1D1E1F80818283840A171B88898A8B8C050607909116939495960498999A9B14159E1A" || ,
  "20A0E2E4E0E1E3E5E7F1A22E3C282B7C26E9EAEBE8EDEEEFECDF21242A293BAC2D2FC2C4C0C1C3C5C7D1A62C255F3E3FF8C9CACBC8CDCECFCC603A2340273D22" || ,
  "D8616263646566676869ABBBF0FDFEB1B06A6B6C6D6E6F707172AABAE6B8C6A4B57E737475767778797AA1BFD0DDDEAE5EA3A5B7A9A7B6BCBDBE5B5DAFA8B4D7" || ,
  "7B414243444546474849ADF4F6F2F3F57D4A4B4C4D4E4F505152B9FBFCF9FAFF5CF7535455565758595AB2D4D6D2D3D530313233343536373839B3DBDCD9DA9F"
  return "00010203372D2E2F1605250B0C0D0E0F101112133C3D322618193F271C1D1E1F405A7F7B5B6C507D4D5D5C4E6B604B61F0F1F2F3F4F5F6F7F8F97A5E4C7E6E6F" || ,
  "7CC1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9BAE0BBB06D79818283848586878889919293949596979899A2A3A4A5A6A7A8A9C04FD0A107" || ,
  "202122232415061728292A2B2C090A1B30311A333435360838393A3B04143EFF41AA4AB19FB26AB5BDB49A8A5FCAAFBC908FEAFABEA0B6B39DDA9B8BB7B8B9AB" || ,
  "6465626663679E687471727378757677AC69EDEEEBEFECBF80FDFEFBFCADAE594445424643479C4854515253585556578C49CDCECBCFCCE170DDDEDBDC8D8EDF"
