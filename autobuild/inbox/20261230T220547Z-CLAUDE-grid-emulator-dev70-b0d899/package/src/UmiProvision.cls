/* UmiProvision.cls -- what a µMI generation is given before it starts: its injected libraries, its file slots and its
 * log slots.  rexxos_grid_emulator v0.1-dev32.
 *
 * Architecture: Tom Dyer (15 Dec 2026: "I added injection of specially compiled external libraries as a requirement.
 * In the emulator we will use normal libraries to load I suspect.  I have also specified the log and file slots, as
 * the file system is very tightly specified.").  Slot and log layouts follow ChatGPT's native µMI (lane
 * rexxos-micro-mi): file slots dev20 (REQ-00011699: an immutable input catalogue, predeclared bounded writable work and
 * output slots, at most 64 mutable, a provision manifest the parent owns) and log slots dev21 (REQ-00011707:
 * RuntimeEvents and RuntimeErrors per generation, JobOutput and JobErrors per attempt, 4 x 16 KiB).  The emulator stands
 * in for them; it does not define them.  Coding: Claude (Opus 5.5).
 *
 * The parent builds a provision, the parent installs it into the generation's folder before the guest starts:
 *   p=.UmiProvision~new
 *   p~library("umimath", "/path/libumimath.so", sha)   -- refused unless the file's SHA-256 is sha
 *   p~input("rates", ratesText)                        -- read-only to the guest
 *   p~work("scratch", 65536); p~output("result", 1048576)
 *   h~provide(p)                                       -- every generation from the next start gets it, fresh
 * What the emulator cannot do (said, so nobody relies on it): its guest is an ordinary ooRexx process, so the slot API
 * and the LOAD check of ::REQUIRES ... LIBRARY are rules the stand-in keeps, not walls.  In ChatGPT's µMI there is no
 * file system and no library but the injected ones; here the network namespace is the only wall.
 */
::class UmiProvision public
::constant NAME_MAX 64
::constant SLOT_MAX 16777216          /* one slot: 16 MiB */
::constant TOTAL_MAX 67108864         /* every slot together: 64 MiB */
::constant MUTABLE_MAX 64             /* ChatGPT dev20: at most 64 writable slots */
::constant LIB_MAX 67108864           /* one library: 64 MiB */
::constant LIB_COUNT_MAX 16
/* the stand-in guest's own image: libraries its interpreter carries in every generation (umi-guest.rex and UmiHost.cls
   need rxunixsys).  A package may name these without injection; any other library must be injected.  What ChatGPT's
   native image carries is ChatGPT's to say (asked, REQ-00011729). */
::constant IMAGE_LIBRARIES "rxunixsys"
::method module_version class
  return "0.1-dev66"
::method module_lastChanged class
  return "2026-12-24"
::method init
  expose libs slots order total mutable heap
  heap=0; libs=.directory~new; slots=.directory~new; order=.array~new; total=0; mutable=0

/* dev32: a provision from scenario text (bin/grid-emulator.rex: JOB ... umiprovide=FILE), paths already absolute:
     heap <MiB> | lib <name> <path> <sha256> | input <name> <path> | work <name> <capacity> | output <name> <capacity> */
::method fromText class
  use strict arg text
  p=self~new
  do l over text~makeArray("0a"x)
    parse var l w a b c .
    select
      when w=="" | w~left(1)=="#" then nop
      when w=="heap" then p~heap(a)
      when w=="lib" then p~library(a, b, c)
      when w=="input" then do
        if \SysFileExists(b) then raise syntax 93.900 array("provision: input" a": no file" b)
        p~input(a, charin(b, 1, stream(b, "c", "query size"))); call stream b, "c", "close"
      end
      when w=="work" then p~work(a, b)
      when w=="output" then p~output(a, b)
      otherwise raise syntax 93.900 array("provision: line" provCut(l, 64) "is not heap, lib, input, work or output")
    end
  end
  return p
/* dev66: how much memory the guest's ooRexx may use, in MiB: 16 is what every guest has; more, up to 896, is a larger guest.
   One template per size, shared by all guests of that size; a guest pays for the pages it writes.  The stand-in guest, an
   ordinary process, takes no notice. */
::method heap
  expose heap
  if arg()=0 then return heap
  use strict arg n
  if \provCanonical(n) | n<16 | n>896 then raise syntax 93.900 array("provision: heap" provCut(n, 24) "is not 16 to 896 MiB")
  heap=n; if heap=16 then heap=0
  return self
::method libraryList        /* dev66: each a directory: name bytes sha size, in name order */
  expose libs
  a=.array~new
  do n over self~libraries; d=libs[n]~copy; d["name"]=n; a~append(d); end
  return a
::method library
  expose libs
  use strict arg name, path, sha
  /* ChatGPT (REQ-00011737): the exact, case-sensitive registered name, ASCII letters, digits, '_', '-', '.', at most
     249; no extension inferred, no directory searched.  The stand-in's ooRexx loader on Linux opens lib<name>.so, so
     that is the one file name installed; the native guest registers the name itself. */
  if \umiSlotName(name, "_-.", 249) then raise syntax 93.900 array("provision: library name" provCut(name, 64) "is not 1-249 letters, digits, '_', '-' or '.'")
  if libs~hasIndex(name) then raise syntax 93.900 array("provision: library" name "named twice")
  if libs~items>=self~LIB_COUNT_MAX then raise syntax 93.900 array("provision: more than" self~LIB_COUNT_MAX "libraries")
  if sha~length\=64 | sha~verify("0123456789abcdef")>0 then raise syntax 93.900 array("provision: library" name": the SHA-256 is not 64 lower-case hex digits")
  if \SysFileExists(path) then raise syntax 93.900 array("provision: library" name": no file" path)
  size=stream(path, "c", "query size")
  if \datatype(size, "W") | size=0 | size>self~LIB_MAX then raise syntax 93.900 array("provision: library" name": size" size "is not 1 to" self~LIB_MAX "bytes")
  bytes=charin(path, 1, size); call stream path, "c", "close"      /* the bytes hashed are the bytes installed */
  if provSha(bytes)\==sha then raise syntax 93.900 array("provision: library" name": the file does not match its SHA-256; not injected")
  d=.directory~new; d["bytes"]=bytes; d["sha"]=sha; d["size"]=size
  libs[name]=d
  return self
::method input
  use strict arg name, bytes, cap=(arg(2)~length)
  return self~slot(name, "INPUT", cap, bytes~string)
::method work
  use strict arg name, cap
  return self~slot(name, "WORK", cap, "")
::method output
  use strict arg name, cap
  return self~slot(name, "OUTPUT", cap, "")
::method slot private
  expose slots order total mutable
  use strict arg name, kind, cap, bytes
  /* dev34: ChatGPT's slot names (native transport v1): '/'-separated segments of letters, digits, '_', '.', '-', no
     empty, '.' or '..' segment, 1-249 bytes in all */
  if \umiSlotPath(name) then raise syntax 93.900 array("provision: slot name" provCut(name, 64) "is not segments of letters, digits, '_', '.' or '-' joined by '/', 1-249 bytes")
  if slots~hasIndex(name) then raise syntax 93.900 array("provision: slot" name "declared twice")
  if \provCanonical(cap) | cap>self~SLOT_MAX then raise syntax 93.900 array("provision: slot" name": capacity" provCut(cap, 24) "is not 0 to" self~SLOT_MAX)
  if bytes~length>cap then raise syntax 93.900 array("provision: input" name "is" bytes~length "bytes, its slot" cap)
  if total+cap>self~TOTAL_MAX then raise syntax 93.900 array("provision: slots would hold" total+cap "bytes, more than" self~TOTAL_MAX)
  if kind\=="INPUT" then do
    if mutable>=self~MUTABLE_MAX then raise syntax 93.900 array("provision: more than" self~MUTABLE_MAX "writable slots")
    mutable+=1
  end
  d=.directory~new; d["kind"]=kind; d["cap"]=cap; d["bytes"]=bytes; d["sha"]=""
  if kind=="INPUT" then d["sha"]=provSha(bytes)
  slots[name]=d; order~append(name); total+=cap
  return self
::method kindOf
  expose slots
  use strict arg name
  if \slots~hasIndex(name) then return ""
  return slots[name]["kind"]
::method capOf
  expose slots
  use strict arg name
  return slots[name]["cap"]
::method slotList           /* dev34: in declared order, each a directory: name kind cap bytes */
  expose slots order
  a=.array~new
  do n over order; d=slots[n]~copy; d["name"]=n; a~append(d); end
  return a
::method hasLibraries       /* dev34 */
  expose libs
  return libs~items>0
::method outputs
  expose slots order
  a=.array~new
  do n over order; if slots[n]["kind"]=="OUTPUT" then a~append(n); end
  return a
::method libraries
  expose libs
  return libs~allIndexes~sortWith(.CaselessComparator~new)

/* the manifest the guest reads: ASCII, LF, one entry a line, fields by position.  Libraries are named, sized and
   hashed; inputs carry their length and hash; writable slots their capacity. */
::method manifest
  expose libs slots order
  t=.mutablebuffer~new("v=1"||"0a"x)
  do n over self~libraries; t~append("lib" n libs[n]["size"] libs[n]["sha"]||"0a"x); end
  do n over order
    d=slots[n]
    if d["kind"]=="INPUT" then t~append("slot" n "INPUT" d["cap"] d["bytes"]~length d["sha"]||"0a"x)
    else t~append("slot" n d["kind"] d["cap"]||"0a"x)
  end
  return t~string

/* into the generation's folder, before its guest starts: lib.<gen>/lib<name>.so, slot.<gen>/<name>, provision.<gen>.
   The library folder is returned: the guest's LD_LIBRARY_PATH starts with it. */
::method install
  expose libs slots order
  use strict arg dir, gen
  ld=dir"/lib."gen; sd=dir"/slot."gen
  call SysMkDir ld; call SysMkDir sd
  do n over libs~allIndexes
    f=ld"/lib"n".so"; s=.stream~new(f); ignore=s~open("write replace"); ignore=s~charout(libs[n]["bytes"]); ignore=s~close
  end
  do n over order
    if n~pos("/")>0 then address system "mkdir -p '"sd"/"n~left(n~lastPos("/")-1)"'"     /* dev34: segments */
    f=sd"/"n; s=.stream~new(f); ignore=s~open("write replace"); ignore=s~charout(slots[n]["bytes"]); ignore=s~close
    if slots[n]["kind"]=="INPUT" then address system "chmod 0444 '"f"'"
  end
  call provPublish dir"/provision."gen, self~manifest
  return ld

/* ---- log slots: four rings per generation, 16 KiB each (ChatGPT dev21) ----
   log.<gen>.<Name>: a 64-byte header "v=1 total=<n>" padded with spaces, LF; then 16384 bytes of ring.  total counts
   every byte ever written; the text is the last min(total, 16384) of them, oldest first.  The guest writes; the parent
   reads after a RUN or after the guest is dead, as hostile text: exact size, a header it can parse, printable ASCII and
   LF only (anything else becomes '?'). */
::class UmiLogRing public
::constant CAP 16384
::constant HEADER 64
::method names class
  return .array~of("RuntimeEvents", "RuntimeErrors", "JobOutput", "JobErrors")
::method init
  expose file total
  use strict arg file
  total=0
  s=.stream~new(file); ignore=s~open("write replace")
  ignore=s~charout(self~headerText(0) || copies(" ", self~CAP)); ignore=s~close
::method headerText private
  use strict arg n
  return ("v=1 total="n)~left(self~HEADER-1) || "0a"x
::method write
  expose file total
  use strict arg text
  text=text~string~translate(" ", "0d"x)
  do while text~verify(xrange("20"x, "7e"x)||"0a"x)>0; text=text~overlay("?", text~verify(xrange("20"x, "7e"x)||"0a"x)); end
  if text~right(1)\=="0a"x then text=text||"0a"x
  if text~length>self~CAP then text=text~right(self~CAP)          /* only the last CAP bytes could survive anyway */
  s=.stream~new(file); ignore=s~open("write")
  do while text\==""
    at=total//self~CAP; room=self~CAP-at
    piece=text~left(min(room, text~length)); text=text~substr(piece~length+1)
    ignore=s~charout(piece, self~HEADER+at+1)
    total+=piece~length
  end
  ignore=s~charout(self~headerText(total), 1)
  ignore=s~close
::method read class
  use strict arg file
  r=.directory~new; r["text"]=""; r["total"]=0; r["lost"]=0; r["torn"]=""
  if \SysFileExists(file) then do; r["torn"]="absent"; return r; end
  size=stream(file, "c", "query size")
  if size\==self~HEADER+self~CAP then do; r["torn"]="size" size", not" self~HEADER+self~CAP; return r; end
  all=charin(file, 1, size); call stream file, "c", "close"             /* the one snapshot */
  parse value all~left(self~HEADER-1) with v tot .
  parse var tot "total=" n
  if v\=="v=1" | tot~left(6)\=="total=" | \provCanonical(n) | n~length>15 then do; r["torn"]="header unreadable"; return r; end
  data=all~substr(self~HEADER+1)
  if n<=self~CAP then text=data~left(n)
  else do; at=n//self~CAP; text=data~substr(at+1)||data~left(at); end
  do while text~verify(xrange("20"x, "7e"x)||"0a"x)>0; text=text~overlay("?", text~verify(xrange("20"x, "7e"x)||"0a"x)); end
  r["text"]=text; r["total"]=n; r["lost"]=max(0, n-self~CAP)
  return r

::routine umiSlotPath public
  use strict arg n
  if n~length=0 | n~length>249 | n~left(1)=="/" | n~right(1)=="/" then return .false
  do s over n~makeArray("/")
    if s=="" | s=="." | s==".." then return .false
    if s~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.-")>0 then return .false
  end
  return .true
::routine umiSlotName public
  use strict arg n, extra, most=64
  if n~length=0 | n~length>most then return .false
  if n~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"extra)>0 then return .false
  return n~left(1)\=="." & n~left(1)\=="-"
/* the generation's own folders go with its files (umiScrub) */
::routine umiScrubTrees public
  use strict arg dir
  call SysFileTree dir"/*", "d.", "DO"
  do i=1 to d.0
    n=filespec("name", d.i)
    if n~left(4)\=="lib." & n~left(5)\=="slot." then iterate
    address system "chmod -R u+w '"d.i"' && rm -rf -- '"d.i"'"
  end
  call SysFileTree dir"/*", "f.", "FO"
  do i=1 to f.0
    n=filespec("name", f.i)
    if n~left(4)=="log." | n~left(10)=="provision." then call SysFileDelete f.i
  end
/* the few wire rules UmiHost also keeps, here so the two files need not require each other (ooRexx refuses a cycle) */
::routine provSha
  use strict arg bytes
  return .CryptoHash~hashString(bytes, "SHA256")~lower
::routine provCut
  use strict arg s, n
  return s~substr(1, min(n, s~length))
::routine provCanonical
  use strict arg n
  if n=="" | n~length>20 | n~verify("0123456789")>0 then return .false
  return n=="0" | n~left(1)\=="0"
::routine provPublish        /* whole or absent: written under a temporary name, renamed */
  use strict arg file, text
  tmp=file".tmp"
  call SysFileDelete tmp
  s=.stream~new(tmp); ignore=s~open("write replace"); ignore=s~charout(text); ignore=s~close
  if \.File~new(tmp)~renameTo(.File~new(file)) then raise syntax 93.900 array("µMI provision publish failed:" file)
::requires "crypto.cls"
