/* AsmElf.cls - a linked ELF file as a program for the machine.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *   program=.AsmElf~read(bytes)                 as the system starts it, at the entry of the file
 *   program=.AsmElf~read(bytes,"name")          one function, called like a C function
 *   program~chip                                the chip it is for
 * The file may come from a stranger: every offset, size and count is checked before it is used, and
 * what this machine does not take is refused by name.  Nothing in the file is ever executed here. */
::requires "AsmMachineCore.cls"
::requires "AsmAssembler.cls"
::options digits 45

::class AsmElf public
::constant module_version "0.1-dev56"
::constant module_lastChanged "2026-12-29"
::constant fileLimit 67108864              /* 64 MB */
::constant memoryLimit 16777216            /* 16 MB, all segments together */
::constant symbolLimit 100000
::method isElf class
  use arg bytes
  return bytes~left(4)=="7F454C46"x
::method read class
  use arg bytes,start=""
  return self~new(bytes)~program(start)
::method init
  expose bytes size wide big
  use arg bytes
  size=bytes~length; wide=.false; big=.false
::method bad private
  use arg text,hint=""
  call fault "BAD_ELF",text,hint
::method number private                    /* n bytes at an offset, inside the file or refused */
  expose bytes size big
  use arg at,n,what
  if at<0 | at+n>size then self~bad(what "at offset" at "is outside the file, which has" size "bytes","The file is damaged or cut short.")
  v=bytes~substr(at+1,n)
  if \big then v=v~reverse
  return c2d(v)
::method program
  expose bytes size wide big
  use arg start=""
  if bytes~left(4)\=="7F454C46"x then self~bad("this is not an ELF file: it does not start with 7F 45 4C 46")
  if size>self~fileLimit then call fault "DOES_NOT_FIT","the file has" size "bytes; at most" self~fileLimit "are read"
  if size<52 then self~bad("the file has only" size "bytes, less than an ELF header")
  c=c2d(bytes~subchar(5)); d=c2d(bytes~subchar(6))
  if c\=1 & c\=2 then self~bad("the class byte is" c", not 1 (32 bits) or 2 (64 bits)")
  if d\=1 & d\=2 then self~bad("the byte order is" d", not 1 (little) or 2 (big)")
  if bytes~subchar(7)\=="01"x then self~bad("the ELF version is" c2d(bytes~subchar(7))", not 1")
  wide=(c=2); big=(d=2); w=4+4*wide
  if wide & size<64 then self~bad("the file has only" size "bytes, less than a 64-bit ELF header")
  type=self~number(16,2,"the file type"); machine=self~number(18,2,"the machine")
  if type=1 then call fault "NOT_LINKED","this is an object file (.o), not a program: its addresses are not decided yet","Link it: gcc -static -no-pie, or ld."
  if type\=2 & type\=3 then self~bad("the file type is" type", not a program","Type 4 is a core dump.")
  entry=self~number(24,w,"the entry"); phoff=self~number(24+w,w,"the program header offset"); shoff=self~number(24+2*w,w,"the section header offset")
  at=24+3*w; flags=self~number(at,4,"the flags"); ehsize=self~number(at+4,2,"the header size")
  phentsize=self~number(at+6,2,"the program header size"); phnum=self~number(at+8,2,"the program header count")
  shentsize=self~number(at+10,2,"the section header size"); shnum=self~number(at+12,2,"the section count")
  chip=self~chipFor(machine,flags)
  if ehsize\=52+12*wide then self~bad("the ELF header says it has" ehsize "bytes, not" 52+12*wide)
  if phnum=0 then self~bad("there are no program headers, so nothing says what to load")
  if phnum>128 then self~bad("there are" phnum "program headers; 128 are the most that make sense")
  if phentsize\=32+24*wide then self~bad("a program header has" phentsize "bytes, not" 32+24*wide)
  if phoff+phnum*phentsize>size then self~bad("the program headers end at offset" phoff+phnum*phentsize", outside the file, which has" size "bytes","The file is damaged or cut short.")
  p=.AsmProgram~new; p~chip=chip; top=256**w
  if chip="m68000" then top=16777216          /* 24 address lines */
  avr=(machine=83)
  if avr then do; chip=self~avrChip(chip,shoff,shentsize,shnum); p~chip=chip; top=x2d("820000"); end
  arm=.false
  if machine=40 then arm=self~cortexM(phoff,phentsize,phnum,shoff,shentsize,shnum)
  if arm then do; chip="stm32f103cb"; p~chip=chip; end
  total=0; loads=.array~new
  do i=0 to phnum-1
    h=phoff+i*phentsize; pt=self~number(h,4,"a program header")
    select
      when pt=2 | pt=3 then call fault "NOT_LINKED","this program is dynamically linked: it needs a loader and shared libraries","Link it with -static -no-pie."
      when pt=7 then if start=="" & chip\=="ppc64" then call fault "NOT_MODELLED","this program uses thread-local storage, as programs with a C library do","Start one of its functions with --entry NAME, for example --entry main, or link without the library."
      else iterate
      when pt\=1 then iterate
      otherwise nop
    end
    if wide then parse value self~fields(h,"4 4 8 8 8 8 8 8") with . pf po pv pa_ pfs pms pa
    else parse value self~fields(h,"4 4 4 4 4 4 4 4") with . po pv pa_ pfs pms pf pa
    what="segment" i
    if pms=0 then do
      if pfs>0 then self~bad(what "has" pfs "bytes in the file and none in memory")
      iterate
    end
    if pfs>pms then self~bad(what "has" pfs "bytes in the file and only" pms "in memory")
    if po+pfs>size then self~bad(what "ends at offset" po+pfs", outside the file, which has" size "bytes","The file is damaged or cut short.")
    if po<=phoff & phoff+phnum*phentsize<=po+pfs then p~headers=.array~of(pv+phoff-po,phentsize,phnum)       /* the program headers are loaded with this segment */
    space=""; from=pv                            /* where it is loaded; on an AVR data travel in the flash and are copied by the program */
    if arm then if pv>=x2d("20000000") & pv<x2d("40000000") then do
      if pms>1048576 then call fault "DOES_NOT_FIT","the variables need" pms "bytes; no chip of this family has so much RAM"
      p~segments~append(.AsmSegment~new(pv,pms,"","variables","","",""))
      if pfs=0 then iterate
      from=pa_; pms=pfs                        /* their first values wait in the flash; the program copies them */
    end
    if avr then do
      space="FLASH"
      if pv>=x2d("810000") then do; space="EEPROM"; from=pv-x2d("810000"); end
      else if pv>=x2d("800000") then do
        if pv+pms>x2d("810000") then self~bad(what "ends outside the data memory")
        p~segments~append(.AsmSegment~new(pv-x2d("800000"),pms,"","variables","","","DATA"))
        if pfs=0 then iterate
        from=pa_; pms=pfs
      end
      else from=pa_
    end
    if pv+pms>top then self~bad(what "ends at 0x"d2x(pv+pms-1)", past the last address of the chip, 0x"d2x(top-1))
    if pa>1 then if x2b(d2x(pa))~countstr("1")\=1 then self~bad(what "wants an alignment of" pa", which is not a power of 2")
    if pa>1 then if pv//pa\=po//pa then self~bad(what "is not placed as its alignment demands")
    total=total+pms
    if total>self~memoryLimit then call fault "DOES_NOT_FIT","the program needs" total "bytes of memory or more; at most" self~memoryLimit "are given"
    do o over loads
      if o[3]==space then if from<o[1]+o[2] then if o[1]<from+pms then self~bad(what "lies over an earlier segment, at 0x"d2x(max(from,o[1])))
    end
    loads~append(.array~of(from,pms,space))
    perm=""
    if pf//8>3 then perm="r"
    if pf//4>1 then perm=perm"w"
    if pf//2 then do; if perm~pos("r")=0 then perm="r"perm; perm=perm"x"; end
    if perm=="" then perm="-"
    if avr then if space=="FLASH" & pv>=x2d("800000") then perm="r"
    if arm then if pv>=x2d("20000000") then perm="r"; else perm=perm~changestr("w","")
    p~segments~append(.AsmSegment~new(from,pms,perm,"segment" i,bytes~substr(po+1,pfs)||copies("00"x,pms-pfs),copies("1",pms),space))
  end
  if loads~items=0 then self~bad("there is no segment to load")
  self~names(p,shoff,shentsize,shnum)
  if start=="" then do
    p~entry=entry; p~entryName="_start"; p~startsProcess=.true; what="the entry"
  end
  else do
    a=.nil
    do f over p~functions; if f[1]==start then do; a=f[2]; leave; end; end
    if a==.nil then do
      h="The file has no names; it was stripped."
      if p~functions~items>0 then do
        h="Functions:"; k=0
        do f over p~functions while k<12; h=h f[1]; k=k+1; end
        if p~functions~items>12 then h=h "and" p~functions~items-12 "more"
      end
      call fault "UNDEFINED_LABEL","there is no function" start "in this file",h
    end
    p~entry=a; p~entryName=start; what="the function" start
  end
  a=p~entry
  if machine=40 then a=a-a//2
  ok=.false
  do s over p~segments
    if a>=s~base then if a<s~base+s~size then if s~space=="" | s~space=="FLASH" then ok=(s~perm~pos("x")>0)
  end
  if \ok then self~bad(what "is at 0x"d2x(p~entry)", which is not in an executable segment")
  return p
::method fields private                    /* numbers that follow each other, as one string */
  use arg at,sizes
  t=""
  do n over sizes~makearray(" "); t=t self~number(at,n,"a program header"); at=at+n; end
  return t~strip
::method chipFor private
  expose wide big
  use arg machine,flags
  select
    when machine=62 then do
      if \wide then call fault "NOT_ON_THIS_CHIP","this is an x32 program; the x86-64 module takes 64-bit programs"
      chip="x86-64"
    end
    when machine=4 then chip="m68000"
    when machine=21 then do
      if \big then call fault "NOT_ON_THIS_CHIP","this is a little-endian PowerPC program; the ppc64 module is big-endian","Compile for powerpc64, not powerpc64le."
      if flags//4\=2 then call fault "NOT_ON_THIS_CHIP","this PowerPC program follows the ELF V1 ABI, with function descriptors; the ppc64 module reads ELF V2","Compile with -mabi=elfv2."
      chip="ppc64"
    end
    when machine=40 then do
      if big then call fault "NOT_ON_THIS_CHIP","this is a big-endian ARM program; the ARM module is little-endian"
      chip="armv4t"
    end
    when machine=243 then do
      if wide then call fault "NOT_ON_THIS_CHIP","this is an RV64 program; the RISC-V modules have 32 bits","Compile with -march=rv32imac -mabi=ilp32."
      chip="riscv32"
      if flags%8//2 then chip="ch32v003"       /* RVE: 16 registers */
    end
    when machine=83 then do
      chip="avr" flags//128
    end
    otherwise
      names="3 Intel 386,183 ARM AArch64,8 MIPS,20 PowerPC,21 PowerPC 64,22 IBM S/390,2 SPARC,43 SPARC V9,42 SuperH,94 Xtensa,105 MSP430,220 Z80,258 LoongArch,247 BPF,50 Itanium"
      name="machine number" machine
      do n over names~makearray(","); if n~word(1)=machine then name=n~subword(2); end
      call fault "UNKNOWN_CHIP","this program is for" name", and there is no module for that chip that reads ELF files","ELF files are read for x86-64, m68000, riscv32, ch32v003, armv4t, ppc64 (ELF V2), the STM32F103 and the ATmega chips."
  end
  if big\=(chip="m68000" | chip="ppc64") then self~bad("the byte order is not that of" chip)
  if wide\=(chip="x86-64" | chip="ppc64") then self~bad("the class is not that of" chip)
  return chip
::method avrChip private                   /* the linker leaves the name of the chip in a note; else the family decides */
  expose bytes size
  use arg family,shoff,shentsize,shnum
  known="atmega328p atmega2560"
  if shoff>0 & shoff+shnum*shentsize<=size & shentsize=40 then do i=0 to shnum-1
    h=shoff+i*shentsize
    if self~number(h+4,4,"a section type")\=7 then iterate
    o=self~number(h+16,4,"a section offset"); n=self~number(h+20,4,"a section size")
    if o+n>size | n>4096 then iterate
    t=bytes~substr(o+1,n); p=t~pos("atmega")+t~pos("attiny")
    if p=0 then iterate
    z=t~pos("00"x,p); if z=0 then self~bad("the note with the name of the chip has no end")
    name=t~substr(p,z-p)~translate(copies("?",33),xrange("00"x,"20"x))
    if name=="atmega328" then name="atmega328p"
    if wordpos(name,known)=0 then call fault "UNKNOWN_CHIP","this program is for the" name", and there is no .soc file for that chip","There are:" known
    return name
  end
  select case family~word(2)
    when 5 then return "atmega328p"
    when 6 then return "atmega2560"
    otherwise call fault "UNKNOWN_CHIP","this program is for the AVR architecture" family~word(2)", and there is no .soc file for such a chip","There are:" known
  end
::method cortexM private                   /* an ARM program for a microcontroller: it lies in the flash at 08000000 */
  use arg phoff,each,n,shoff,shentsize,shnum
  do i=0 to n-1
    h=phoff+i*each
    if self~number(h,4,"a program header")=1 then do; a=self~number(h+12,4,"a program header"); if a>=x2d("08000000") & a<x2d("09000000") then return .true; end
  end
  if shoff=0 | shentsize\=40 then return .false
  do i=0 to shnum-1                           /* what the compiler wrote about the chip: tag 7 is the profile */
    h=shoff+i*shentsize
    if h+40>self~size then return .false
    if self~number(h+4,4,"a section type")\=1879048195 then iterate
    o=self~number(h+16,4,"a section offset"); m=self~number(h+20,4,"a section size")
    if o+m>self~size | m<16 | m>4096 then return .false
    e=o+m; at=o+16
    do while at<e-1
      t=self~number(at,1,"a tag"); at=at+1
      if t=7 then do
        if self~number(at,1,"a tag")=77 then call fault "NOT_ON_THIS_CHIP","this program is for a Cortex-M, and it is not linked for the flash of an STM32 at 0x08000000","Link it with -T examples/stm32f103.ld."
        return .false
      end
      if t=4 | t=5 | t=67 then do while at<e; c=self~number(at,1,"a tag"); at=at+1; if c=0 then leave; end
      else do; do while at<e; c=self~number(at,1,"a tag"); at=at+1; if c<128 then leave; end; end
    end
    return .false
  end
  return .false
::method size private
  expose size
  return size
::method names private                     /* functions and data by name, from the symbol table */
  expose bytes size wide big
  use arg p,shoff,shentsize,shnum
  if shoff=0 | shnum=0 then return
  w=4+4*wide
  if shentsize\=40+24*wide then self~bad("a section header has" shentsize "bytes, not" 40+24*wide)
  if shoff+shnum*shentsize>size then self~bad("the section headers end at offset" shoff+shnum*shentsize", outside the file, which has" size "bytes","The file is damaged or cut short. A program without section headers would be accepted.")
  do i=0 to shnum-1
    h=shoff+i*shentsize
    if self~number(h+4,4,"a section type")\=2 then iterate
    at=h+8+2*w; so=self~number(at,w,"a section offset"); ss=self~number(at+w,w,"a section size"); link=self~number(at+2*w,4,"a section link")
    each=self~number(h+shentsize-w,w,"an entry size")
    if each\=16+8*wide then self~bad("a symbol has" each "bytes, not" 16+8*wide)
    if so+ss>size | ss//each\=0 then self~bad("the symbol table does not fit in the file")
    if ss%each>self~symbolLimit then call fault "DOES_NOT_FIT","there are" ss%each "symbols; at most" self~symbolLimit "are read","Strip the file: every name is optional."
    if link>=shnum then self~bad("the names of the symbols are in section" link", which does not exist")
    at=shoff+link*shentsize+8+2*w; to=self~number(at,w,"the string table offset"); ts=self~number(at+w,w,"the string table size")
    if to+ts>size then self~bad("the names of the symbols are outside the file")
    text=bytes~substr(to+1,ts)
    do k=1 to ss%each-1
      e=so+k*each; n=self~number(e,4,"a symbol")
      if wide then do; info=self~number(e+4,1,"a symbol"); section=self~number(e+6,2,"a symbol"); v=self~number(e+8,8,"a symbol"); long=self~number(e+16,8,"a symbol"); end
      else do; info=self~number(e+12,1,"a symbol"); section=self~number(e+14,2,"a symbol"); v=self~number(e+4,4,"a symbol"); long=self~number(e+8,4,"a symbol"); end
      t=info//16
      if t>2 | section=0 | section>=65280 then iterate
      if n>=ts then self~bad("the name of symbol" k "is outside the table of names")
      z=text~pos("00"x,n+1)
      if z=0 then self~bad("the name of symbol" k "has no end")
      name=text~substr(n+1,z-n-1)
      if name=="" | name~length>200 | name~left(1)="$" | name~left(2)=".L" then iterate
      if name~verify(xrange("21"x,"7E"x))>0 then iterate
      if p~symbols[name]\==.nil then name=name"@"d2x(v)
      a=v
      if p~chip="armv4t" | p~chip~left(5)=="stm32" then if t=2 then a=v-v//2
      s=""
      if p~chip~left(6)=="atmega" then do
        s="FLASH"
        if a>=x2d("810000") then do; a=a-x2d("810000"); s="EEPROM"; end
        else if a>=x2d("800000") then do; a=a-x2d("800000"); s="DATA"; end
      end
      p~symbols[name]=a; p~spaces[name]=s
      if p~chip~left(5)=="stm32" then v=v-v//2
      if t=2 then p~functions~append(.array~of(name,v,long))
    end
  end
