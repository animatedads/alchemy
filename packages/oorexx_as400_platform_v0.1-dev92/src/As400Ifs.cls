/* As400Ifs.cls - stream files: directories with names, under FOLDER/IFS of the host.  open, read, write, lseek and close for programs, and a few commands.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A path never leaves FOLDER/IFS: it is taken apart, . and .. are worked out here, and each part has to be a plain name.  Upper and lower case are the
 * same name, as in IBM's root file system.  Every file is taken for UTF-8 (CCSID 1208): the host keeps no CCSID beside it.
 * Authority, by owner and mode: a file by its own (read, write); each directory on the way to it has to be open to the user (execute), and to make or
 * remove a name in a directory needs write and execute there.  *ALLOBJ may everything.  The numbers of the flags are those of IBM's fcntl.h. */
::requires "As400Core.cls"
::requires "As400Characters.cls"
::requires "As400Database.cls"

::class As400Ifs public inherit As400Module
::method init
  expose root system
  use strict arg system
  root = system~root"/IFS"; if \SysIsFileDirectory(root) then do; call SysMkDir root; call SysMkDir root"/home"; call SysMkDir root"/tmp"; end
/* /home/tom/../x -> .Array of the names; or an escape */
::method partsOf private
  use strict arg path, job
  p = path~strip; if p == "" then call as400Escape "CPFA0A9", "The path has no name."; if p~left(1) \== "/" then p = "/home/"job~user~name"/"p
  out = .array~new
  do n over p~makeArray("/")
    if n == "" | n == "." then iterate; if n == ".." then do; if out~items > 0 then out~delete(out~items); iterate; end
    if n~length > 255 | n~verify(xrange("00"x, "1F"x) || "7F"x || "\*?"'"', "M") > 0 then call as400Escape "CPFA0A9", "'"n"' is no name of a file here."; out~append(n)
  end
  if out~items > 0 then if wordPos(out[1]~upper, "QSYS.LIB QDLS QNTC QFILESVR.400") > 0 then call as400Escape "ALC0099", "/"out[1] "is another file system, which programs cannot open as stream files here."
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
::method find                              /* -> .Array(host path, exists, the path as people write it); the directory over it has to be there, and every one on the way open to the user */
  expose root
  use strict arg path, job
  p = self~partsOf(path, job); if job \== .nil then if \job~has("*ALLOBJ") then do; way = .array~new; h = .array~of(root, .true, "/")
    do n over p
      if \self~may(h, job, 1) then call as400Escape "CPFA09C", "User" job~user~name "is not authorized to directory" h[3]"."; way~append(n); x = self~hostOf(way); if \x[2] | \SysIsFileDirectory(x[1]) then leave; h = .array~of(x[1], .true, "/"way~makeString("L", "/"))
    end
  end
  if p~items > 1 then do; q = p~copy; q~delete(q~items); d = self~hostOf(q); if \d[2] | \SysIsFileDirectory(d[1]) then call as400Escape "CPFA0A9", "The directory /"q~makeString("L", "/") "is not there."; end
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
::method modeOf                            /* 0644; its last digit is what everybody may */
  use strict arg h
  o = self~records[self~keyOf(h)]; if o \== .nil then return o[2]; k = self~keyOf(h)~strip("T", "/")~lower; if k == "" | k == "/home" | k == "/tmp" then return "0777"      /* open to everybody, as the machine is delivered */
  return word("0644 0755", 1 + SysIsFileDirectory(h[1]))
::method may                               /* 4 read, 2 write, 1 execute: its owner by the second digit, others by the last; *ALLOBJ always */
  use strict arg h, job, what
  if job~has("*ALLOBJ") then return .true; m = self~modeOf(h); d = m~right(1); if self~ownerOf(h) == job~user~name then d = m~substr(2, 1); return d % what // 2 = 1
::method mine                              /* may this job change it?  or CPFA09C */
  use strict arg h, job
  if \self~may(h, job, 2) then call as400Escape "CPFA09C", "User" job~user~name "is not authorized to change" h[3]"."
::method makes                             /* may this job make or remove the name in its directory?  or CPFA09C */
  use strict arg h, job
  if job~has("*ALLOBJ") | h[3] == "/" then return; d = h[3]~left(max(1, h[3]~lastPos("/") - 1)); g = .array~of(h[1]~left(h[1]~lastPos("/") - 1), .true, d)
  if \self~may(g, job, 2) | \self~may(g, job, 1) then call as400Escape "CPFA09C", "User" job~user~name "is not authorized to change directory" d"."
::method drops                             /* may this job remove it?  What is there is asked too, as IBM i asks for *OBJEXIST */
  use strict arg h, job
  self~makes(h, job); self~mine(h, job)
::method owned                             /* a new one */
  use strict arg h, job, mode = ""
  if mode == "" then mode = word("0644 0755", 1 + SysIsFileDirectory(h[1])); self~records[self~keyOf(h)] = .array~of(job~user~name, mode); self~keepRecords
::method gone
  use strict arg h
  self~records~remove(self~keyOf(h)); self~keepRecords
::method record                            /* owner and mode, as PASE has them */
  use strict arg h, owner, mode
  k = self~keyOf(h); o = self~records[k]; if o \== .nil then if o[1] == owner & o[2] == mode then return; self~records[k] = .array~of(owner, mode); self~keepRecords
::method every                             /* all of them: .Array of .Array(host path, .true, path), directories before what is in them */
  expose root
  call SysFileTree root"/*", "F.", "BSO"; out = .array~new; do i = 1 to f.0; out~append(f.i~substr(root~length + 1)); end
  all = .array~new; do x over out~sort; all~append(.array~of(root || x, .true, x)); end; return all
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
  mode = ""; if p~hasIndex(f + 2) then do; m = p[f + 2]~c2d; mode = "0" || (m % 64 // 8) || (m % 8 // 8) || (m // 8); end
  i = job~system~streams; h = i~find(path, job); writes = self~both(g, 6) > 0
  if h[2] then do
    if SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A0", h[3] "is a directory."; if self~both(g, 8) > 0 & self~both(g, 16) > 0 then call as400Escape "CPFA0A0", h[3] "is there already."
    if writes then i~mine(h, job); if self~both(g, 64) > 0 then do; if \writes then call as400Escape "CPFA0D5", "O_TRUNC wants a file that is open for writing."; i~keep(h, ""); end
  end
  else do; if self~both(g, 8) = 0 then call as400Escape "CPFA0A9", h[3] "is not there."; i~makes(h, job); i~keep(h, ""); i~owned(h, job, mode); end
  if self~both(g, 5) > 0 & h[2] then if \i~may(h, job, 4) then call as400Escape "CPFA09C", "User" job~user~name "is not authorized to read" h[3]"."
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
::method inLibraries private               /* /QSYS.LIB/... */
  use strict arg path
  u = path~strip~upper~strip("T", "/"); return u == "/QSYS.LIB" | u~abbrev("/QSYS.LIB/")
::method notThere private
  call as400Escape "CPFA0A2", "A directory of /QSYS.LIB is a library or a file:" arg(1)"."
::method do_mkdir
  use strict arg job, p
  self~do_crtdir(job, p)
::method do_dsplnk
  use strict arg job, p
  self~do_wrklnk(job, p)
::method do_dspf
  use strict arg job, p
  o = p["STMF"]; if self~inLibraries(o) then do; if o~upper~right(4) \== ".MBR" then call as400Escape "CPFA0A2", o "is an object of a library, not a stream of bytes."; x = self~memberAt(job, o, "*OBJOPR *READ"); l = x[1]~member(x[2]); if l == .nil then call as400Escape "CPFA0A9", "Object" o "is not found."; job~show(l); return; end
  i = self~system~streams; h = i~find(o, job); if \h[2] then call as400Escape "CPFA0A9", "Object" h[3] "is not found."; if SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A2", h[3] "is a directory: WRKLNK."; if \i~may(h, job, 4) then call as400Escape "CPFA09C", "User" job~user~name "is not authorized to read" h[3]"."
  job~show(i~bytesOf(h)~changeStr("0D"x, "")~strip("T", "0A"x)~makeArray("0A"x))
::method libraryLinks private              /* what WRKLNK shows of /QSYS.LIB */
  use strict arg job, path
  parse upper value path~strip~strip("T", "/") with "/QSYS.LIB" . "/" l "/" f "/" m; s = self~system; job~show("Directory" path~upper)
  if l == "" then do; do x over s~libraries; job~show("  *LIB  " x~name".LIB"); end; return; end
  if l~right(4) \== ".LIB" then call as400Escape "CPFA0A9", "Object" path "is not found."; b = s~library(l~left(l~length - 4)); if b == .nil then call as400Escape "CPFA0A9", "Object" path "is not found."; b~require(job, "*USE")
  if f == "" then do; do o over b~objects; job~show("  "o~type~left(8) o~name"."o~type~substr(2)); end; return; end
  o = .nil; k = f~lastPos("."); if k > 1 then o = b~find(f~left(k - 1), "*"f~substr(k + 1)); if o == .nil then call as400Escape "CPFA0A9", "Object" path "is not found."
  if m == "" & o~isA(.As400SourceFile) then do; o~require(job, "*OBJOPR"); do n over o~members; job~show("  *MBR    " n".MBR"); end; return; end; job~show("  "o~type~left(8) f)
::method do_crtdir
  use strict arg job, p
  if self~inLibraries(p["DIR"]) then self~notThere("CRTLIB, CRTSRCPF")
  i = self~system~streams; h = i~find(p["DIR"], job); if h[2] then call as400Escape "CPFA0A0", h[3] "is there already."; i~makes(h, job); if SysMkDir(h[1]) \= 0 then call as400Escape "CPFA0A9", h[3] "cannot be made."; i~owned(h, job); job~complete("Directory" h[3] "is created.")
::method do_rmvdir
  use strict arg job, p
  if self~inLibraries(p["DIR"]) then self~notThere("DLTLIB, DLTF")
  i = self~system~streams; h = i~find(p["DIR"], job); if \h[2] | \SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A9", "There is no directory" h[3]"."; i~drops(h, job)
  if i~names(h[1])~items > 0 then call as400Escape "CPFA0AC", h[3] "is not empty."; if h[3] == "/" then call as400Escape "CPFA09C", "/ stays."; call SysRmDir h[1]; i~gone(h); job~complete("Directory" h[3] "is removed.")
::method do_rmvlnk
  use strict arg job, p
  if self~inLibraries(p["OBJLNK"]) then do
    if p["OBJLNK"]~upper~right(4) \== ".MBR" then call as400Escape "CPFA0A2", "Only a member of a source file can be removed as a link in /QSYS.LIB; an object has its own command."
    x = self~memberAt(job, p["OBJLNK"], "*OBJOPR *DLT"); if x[1]~member(x[2]) == .nil then call as400Escape "CPFA0A9", "Object" p["OBJLNK"] "is not found."; x[1]~drop(x[2]); job~complete("Member" x[2] "is removed."); return
  end
  i = self~system~streams; h = i~find(p["OBJLNK"], job); if \h[2] | SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A9", "There is no file" h[3]"."; i~drops(h, job); call SysFileDelete h[1]; i~gone(h); job~complete("File" h[3] "is removed.")
::method do_wrklnk
  use strict arg job, p
  if self~inLibraries(p["OBJ"]) then do; self~libraryLinks(job, p["OBJ"]); return; end
  i = self~system~streams; o = p["OBJ"]; if o == "*" then o = "/"; if o~right(2) == "/*" then o = o~left(o~length - 1); h = i~find(o, job); if \h[2] then call as400Escape "CPFA0A9", h[3] "is not there."
  if \SysIsFileDirectory(h[1]) then do; job~show("*STMF" i~bytesOf(h)~length~right(10) "bytes  " i~ownerOf(h)~left(10) h[3]); return; end; if \i~may(h, job, 4) then call as400Escape "CPFA09C", "User" job~user~name "is not authorized to read directory" h[3]"."; job~show("Directory" h[3]); n = i~names(h[1]); if n~items = 0 then job~show("  (nothing)")
  do x over n; k = .array~of(h[1]"/" || x, .true, x); if SysIsFileDirectory(k[1]) then job~show("  *DIR " " "~copies(17) || "  " i~ownerOf(k)~left(10) x); else job~show("  *STMF" i~bytesOf(k)~length~right(10) "bytes  " i~ownerOf(k)~left(10) x); end
::method memberAt private                  /* /QSYS.LIB/LIB.LIB/FILE.FILE/MBR.MBR -> .Array(source file, member) */
  use strict arg job, path, rights
  parse upper value path~strip with "/QSYS.LIB/" l ".LIB/" f ".FILE/" m ".MBR" rest; if l == "" | f == "" | m == "" | rest \== "" then call as400Escape "CPD0084", "A member is /QSYS.LIB/LIB.LIB/FILE.FILE/MEMBER.MBR, not" path"."
  signal on syntax name none; f = job~locate(f, "*FILE", l, rights); signal off syntax; if \f~isA(.As400SourceFile) then call as400Escape "ALC0099", f~qualified "is no source file: stream files go to and from source members here."; return .array~of(f, m)
none: c = as400Caught(condition("O")); if wordPos(c~id, "CPF9801 CPF9810 CPF2110") > 0 then call as400Escape "CPFA0A9", "Object" path "is not found."; raise syntax 93.900 array(c)
::method do_cpyfrmstmf
  use strict arg job, p
  i = self~system~streams; h = i~find(p["FROMSTMF"], job); if \h[2] | SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A9", "There is no file" h[3]"."; x = self~memberAt(job, p["TOMBR"], "*OBJOPR *ADD *UPD"); f = x[1]; old = f~member(x[2])
  if old \== .nil & p["MBROPT"] == "*NONE" then call as400Escape "CPFA0A0", "Member" x[2] "is in" f~qualified "already: MBROPT(*REPLACE) or (*ADD)."
  l = i~bytesOf(h)~changeStr("0D"x, "")~makeArray("0A"x); if old \== .nil & p["MBROPT"] == "*ADD" then do; all = old~copy; all~appendAll(l); l = all; end; f~put(as400Name(x[2]), l); job~complete(l~items "lines are in member" x[2] "of" f~qualified".")
::method do_cpytostmf
  use strict arg job, p
  x = self~memberAt(job, p["FROMMBR"], "*USE"); l = x[1]~member(x[2]); if l == .nil then call as400Escape "CPF9815", "There is no member" x[2] "in" x[1]~qualified"."; i = self~system~streams; h = i~find(p["TOSTMF"], job); t = ""
  if h[2] then do; if SysIsFileDirectory(h[1]) then call as400Escape "CPFA0A0", h[3] "is a directory."; if p["STMFOPT"] == "*NONE" then call as400Escape "CPFA0A0", h[3] "is there already: STMFOPT(*REPLACE) or (*ADD)."; i~mine(h, job); if p["STMFOPT"] == "*ADD" then t = i~bytesOf(h); end
  if \h[2] then i~makes(h, job); b = .mutableBuffer~new(t); do y over l; b~append(y~strip("T"), "0A"x); end; i~keep(h, b~string); if \h[2] then i~owned(h, job); job~complete(l~items "lines are in" h[3]".")
