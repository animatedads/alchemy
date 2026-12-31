/* UmiProfile.cls -- the memory a µMI guest starts from, composed by the parent: the size of its heap and the native libraries
 * injected into it.  rexxos_grid_emulator v0.1-dev66 to dev68.
 *
 * Architecture: Tom Dyer (injected, specially compiled libraries, 15 Dec 2026; "they'll need to be slightly bigger umi's",
 * 24 Dec 2026; no crypto written in Rexx, it comes through the library slot, 24 Dec 2026).  The library rules follow ChatGPT's
 * ROM2 design (rexxos_micro_mi docs/dev25-rom-elf-slots.md): a closed module, its relocations resolved by the parent before
 * the guest runs.  Coding: Claude (Opus 5.6), grid chat.
 *
 * A guest's RAM is a file QEMU maps privately (share=off, readonly): one file serves every guest of the same shape, and a
 * guest pays only for the pages it writes.  So size and libraries belong in that file:
 *
 *   0x0400000  the guest image, as its owner built it, byte for byte
 *   0x2500000  libraries, relocated here for this address, page-aligned, up to 0x27FE000: 3 MiB less two pages for all of
 *              them (the guest refuses a library above 0x2800000)
 *   0x27FE000  the library table and names (one page)
 *   0x27FF000  the configuration record, UMICFG01, seven little-endian 64-bit fields after the tag:
 *                +8 RAM bytes   +16 heap address (0: the guest's own)   +24 heap bytes
 *                +32 number of libraries   +40 address of the table   +48 0   +56 0
 *   0x2800000  the heap, up to the end of RAM
 *
 * The table is an array of umi::StaticLibrary {name, symbols, count}, 24 bytes each: entry 0 is left empty for the guest's
 * own library (rxregexp; the guest keeps a table of its own and copies the rest), entries 1 to n are the injected ones; each symbols pointer names one umi::StaticSymbol {name,
 * address}: RexxGetPackage.  So the guest needs no loader: it binds the table with the call it makes today.
 * A page of zeros at 0x27FF000 means: as built.
 *
 * What it does not do: it does not judge what a library's machine code does.  The parent admits a library by its SHA-256
 * (UmiProvision~library) and by its form (below); inside the guest it has the guest's own rights, no more.
 */
::class UmiProfile public
::method module_version class
  return "0.1-dev70"
::method module_lastChanged class
  return "2026-12-30"
::constant AREA 38797312              /* 0x2500000 */
::constant TABLE 41934848             /* 0x27FE000 */
::constant RECORD 41938944            /* 0x27FF000 */
::constant TOP 41943040               /* 0x2800000: the end of the Standard 40 MiB, where a larger heap begins */
::constant PAGE 4096
::constant HEAP_MIN 17                /* MiB; 16 is the guest's own heap: no record field needed */
::constant HEAP_MAX 896               /* the guest maps 1 GiB; of which the image and the libraries take 40 MiB */
::constant OVERHEAD 16                /* MiB allowed for QEMU itself and the banks, beside the guest's RAM */
::constant FIRMWARE 2097152           /* dev68: a PC firmware (boot=kernel) keeps its tables at the top of memory: on 40 MiB, over the record
                                         at 0x27FF000.  2 MiB more, and they lie above it.  Under a larger heap they lie in the heap, not yet used */
::constant OWN_HEAP 16                /* MiB of the image a guest with a larger heap never writes: its built-in heap */

/* heap: MiB, 0 = the guest's own; libs: .array of directories name, bytes, sha.  Gives a directory: file, ram (MiB), text */
::method compose class
  expose made
  use strict arg base, baseSha, folder, heap, libs
  numeric digits 24
  if \var("MADE") then made=.directory~new
  key=heap
  do l over libs; key=key l["name"] l["sha"]; end
  key=umiProfileSha(baseSha key)
  id=folder key
  if made~hasIndex(id) then if SysFileExists(made[id]["file"]) then return made[id]
  /* lay the libraries */
  need=0; do l over libs; l["elf"]=umiElf(l["name"], l["bytes"]); need+=l["elf"]["size"]; end
  heapAt=0; heapBytes=0; top=self~TOP; at=self~AREA
  if need>self~TABLE-self~AREA then raise syntax 93.900 array("µMI profile: the libraries need" (need+1023)%1024 "KiB; a guest has" (self~TABLE-self~AREA)%1024 "KiB for them")
  if heap>0 then do; heapAt=top; heapBytes=heap*1048576; end
  else top+=self~FIRMWARE
  ram=(top+heapBytes)/1048576
  if ram>1024 then raise syntax 93.900 array("µMI profile:" ram "MiB is more than the 1 GiB the guest maps")
  call SysMkDir folder
  file=folder"/guest-ram-"key~left(32)".bin"; tmp=file"."SysQueryProcess("PID")".tmp"
  address system "umask 077; cp --sparse=always --" umiProfileQuote(base) umiProfileQuote(tmp) "&& truncate -s" top+heapBytes umiProfileQuote(tmp) with output stem o. error stem e.
  if rc<>0 then raise syntax 93.900 array("µMI profile: cannot make" file)
  s=.stream~new(tmp); ignore=s~open("both")
  /* the space must be the zeros the guest's owner left there: an image that has grown into it is not one we may add to */
  used=self~TOP-self~AREA
  if s~charin(self~AREA+1, used)\==copies("00"x, used) then do; s~close; call SysFileDelete tmp; raise syntax 93.900 array("µMI profile: the guest image uses the memory from 0x2500000: this layout is not for it"); end
  if libs~items>0 | heap>0 then do
    names=self~TABLE+24*17; syms=names+16*17; text=syms
    tab=copies("00"x, 24); sym=copies("00"x, 16); str="RexxGetPackage" || "00"x; entryName=text; text+=str~length
    k=0
    do l over libs
      k+=1; e=l["elf"]
      ignore=s~charout(umiElfPlace(e, at), at+1)
      if text+l["name"]~length+1>self~RECORD then raise syntax 93.900 array("µMI profile: the library names do not fit one page")
      tab||=le8(text)||le8(names+16*k)||le8(1); sym||=le8(entryName)||le8(at+e["entry"])
      str||=l["name"]||"00"x; text+=l["name"]~length+1
      l["at"]=at; at+=e["size"]
    end
    if libs~items>0 then do
      ignore=s~charout(tab, self~TABLE+1); ignore=s~charout(sym, names+1); ignore=s~charout(str, syms+1)
    end
    ignore=s~charout("UMICFG01" || le8(top+heapBytes) || le8(heapAt) || le8(heapBytes) || le8(libs~items) || le8(self~TABLE), self~RECORD+1)
  end
  s~close
  /* whole or absent, over what an earlier process left: a guest that runs from the old file keeps it until it ends */
  address system "mv -f --" umiProfileQuote(tmp) umiProfileQuote(file) with output stem o. error stem e.
  if rc<>0 then raise syntax 93.900 array("µMI profile: cannot place" file)
  d=.directory~new; d["file"]=file; d["ram"]=ram; d["heap"]=heap; d["need"]=ram+self~OVERHEAD-(heap>0)*self~OWN_HEAP
  d["text"]=ram "MiB," (heap>0)~?(heap, 16) "MiB heap"
  do l over libs; d["text"]=d["text"]"," l["name"] l["sha"]~left(12) "at 0x"l["at"]~d2x; l~remove("elf"); end
  made[id]=d
  return d
::method forget class
  expose made
  drop made

/* MiB of memory this host could give a new guest: MemAvailable, and no more than what the cgroup has left (its file cache
   counts as free: the kernel gives it back).  GRID_UMI_FREE_MB: the number to believe instead (tests). */
::method available class
  numeric digits 24
  a=value("GRID_UMI_FREE_MB",,"ENVIRONMENT"); if datatype(a, "W") then return a
  a=-1
  do l over self~text("/proc/meminfo"); parse var l w n .; if w=="MemAvailable:" & datatype(n, "W") then a=n%1024; end
  m=self~text("/sys/fs/cgroup/memory.max"); u=self~text("/sys/fs/cgroup/memory.current")
  if m~items>0 & u~items>0 then if datatype(m[1], "W") & datatype(u[1], "W") then do
    left=m[1]-u[1]
    do l over self~text("/sys/fs/cgroup/memory.stat"); parse var l w n .; if (w=="inactive_file" | w=="active_file") & datatype(n, "W") then left+=n; end
    left=max(0, left%1048576); if a<0 | left<a then a=left
  end
  return a
/* the lines of a file of /proc or /sys.  Such a file says it is empty (LINES gives 0, CHARIN nothing), so it is opened
   without a buffer and read until a line is empty. */
::method text class private
  use strict arg f
  t=.array~new
  if \SysFileExists(f) then return t
  s=.stream~new(f)
  if s~open("read shared nobuffer")\=="READY:" then return t
  do 1000; l=s~linein; if l=="" then leave; t~append(l); end
  s~close
  return t

/* A library a guest may be given: ELF64, x86-64, a shared object that needs nothing.  No import, no needed library, no
   initialiser, no thread storage, no program interpreter, no entry point; only relative relocations, each in writable memory;
   it exports RexxGetPackage, a function.  Anything else is refused by name, before a guest starts. */
::routine umiElf
  use strict arg name, b
  numeric digits 24
  if b~length<64 | b~left(7)\=="7f454c46020101"x then call no name, "not a 64-bit little-endian ELF file"
  if u(b, 16, 2)\=3 | u(b, 18, 2)\=62 | u(b, 20, 4)\=1 then call no name, "not an x86-64 shared object"
  if u(b, 24, 8)\=0 then call no name, "has an entry point"
  ph=u(b, 32, 8); pn=u(b, 56, 2)
  if u(b, 54, 2)\=56 | pn<1 | pn>16 | ph+pn*56>b~length then call no name, "bad program headers"
  segs=.array~new; dyn=.nil; last=0
  do k=0 to pn-1
    p=ph+k*56; t=u(b, p, 4); f=u(b, p+4, 4); o=u(b, p+8, 8); a=u(b, p+16, 8); fs=u(b, p+32, 8); ms=u(b, p+40, 8)
    select
      when t=1 then do
        if fs>ms | o+fs>b~length | a<last | a+ms>67108864 | (a-o)//4096\=0 then call no name, "bad load segment"
        if bitand(d2c(f), "03"x)=="03"x then call no name, "a segment both writable and executable"
        segs~append(.array~of(a, ms, o, fs, f)); last=a+ms
      end
      when t=2 then dyn=.array~of(a, fs)
      when wordpos(t, "0 4 6 1685382480 1685382481 1685382482 1685382483")>0 then nop     /* note, phdr, eh_frame, stack, relro, property */
      when t=7 then call no name, "uses thread storage"
      otherwise call no name, "has a program header of type" t~d2x
    end
  end
  if segs~items=0 | dyn==.nil then call no name, "no load segment or no dynamic section"
  size=(last+4095)%4096*4096
  m=.mutableBuffer~new(copies("00"x, size))
  do g over segs; if g[4]>0 then m~overlay(b~substr(g[3]+1, g[4]), g[1]+1); end
  im=m~string
  rela=0; relasz=0; sym=0; str=0; strsz=0; hash=0
  do p=dyn[1] by 16 while p<dyn[1]+dyn[2]
    t=u(im, p, 8); v=u(im, p+8, 8)
    select
      when t=0 then leave
      when t=1 then call no name, "needs another library"
      when t=4 then hash=v
      when t=5 then str=v
      when t=6 then sym=v
      when t=7 then rela=v
      when t=8 then relasz=v
      when t=10 then strsz=v
      when wordpos(t, "3 9 11 14 16 24 30 1879047929 1879048185 1879047925 1879048187")>0 then nop
      when wordpos(t, "2 20 23")>0 then call no name, "imports through a linkage table"
      when wordpos(t, "12 13 25 26 32 33")>0 then call no name, "has initialisers or finalisers"
      otherwise call no name, "has a dynamic entry of type" t
    end
  end
  if sym=0 | str=0 | hash=0 | hash+8>size | str+strsz>size | rela+relasz>size | relasz//24\=0 then call no name, "bad dynamic section"
  n=u(im, hash+4, 4); if n<2 | n>4096 | sym+n*24>size then call no name, "bad symbol table"
  entry=-1
  do k=1 to n-1
    p=sym+k*24; if u(im, p+6, 2)=0 then call no name, "imports" z(im, str+u(im, p, 4))
    if z(im, str+u(im, p, 4))=="RexxGetPackage" & bitand(im~substr(p+5, 1), "0f"x)=="02"x then entry=u(im, p+8, 8)
  end
  if entry<0 then call no name, "does not export RexxGetPackage"
  ok=.false; do g over segs; if entry>=g[1] & entry<g[1]+g[2] & bitand(d2c(g[5]), "01"x)=="01"x then ok=.true; end
  if \ok then call no name, "RexxGetPackage is not in executable memory"
  rel=.array~new
  do p=rela by 24 while p<rela+relasz
    if u(im, p+8, 8)\=8 then call no name, "has a relocation of type" u(im, p+8, 4)", not relative"
    o=u(im, p, 8); a=u(im, p+16, 8)
    ok=.false; do g over segs; if o>=g[1] & o+8<=g[1]+g[2] & bitand(d2c(g[5]), "02"x)=="02"x then ok=.true; end
    if \ok | a>=size then call no name, "relocates outside its writable memory"
    rel~append(.array~of(o, a))
  end
  d=.directory~new; d["size"]=size; d["image"]=im; d["entry"]=entry; d["rel"]=rel
  return d
no: raise syntax 93.900 array("provision: library" arg(1)":" arg(2)"; not injected")
u: procedure; use arg b, at, n; numeric digits 24; return b~substr(at+1, n)~reverse~c2x~x2d
z: procedure; use arg b, at; return b~substr(at+1, min(250, b~length-at))~makeArray("00"x)[1]

::routine umiElfPlace              /* the library's memory, for one address */
  use strict arg e, at
  numeric digits 24
  m=.mutableBuffer~new(e["image"])
  do r over e["rel"]; m~overlay(le8(at+r[2]), r[1]+1); end
  return m~string
::routine le8
  use strict arg n
  numeric digits 24
  return n~d2x~right(16, "0")~x2c~reverse
::routine umiProfileSha
  use strict arg t
  return .CryptoHash~hashString(t, "SHA256")~lower
::routine umiProfileQuote
  use strict arg s
  return "'"s~changeStr("'", "'\''")"'"
::requires "crypto.cls"
