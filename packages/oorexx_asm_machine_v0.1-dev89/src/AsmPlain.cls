/* AsmPlain.cls - what the simpler chips have in common, so that each stays small:
 *   BitPattern        a published bit pattern that encodes and decodes
 *   AsmPlainCpu       checked register and memory access, link-register calls
 *   AsmPlainAssembler labels, comments and data directives, one flat program image
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::requires "AsmMachineCore.cls"
::requires "InstructionSet.cls"
::requires "AsmAssembler.cls"
::requires "AsmEnvironment.cls"
::options digits 45

/* Built from cells, highest bit first: "0", "1", or "field.bit". */
::class BitPattern public
::constant module_version "0.1-dev63"
::constant module_lastChanged "2026-12-29"
::attribute mask get                       /* characters */
::attribute match get
::attribute fields get                     /* directory: name -> array of (position, bit) */
::attribute size get                       /* bits */
::method init
  expose mask match fields size base
  use arg cells
  size=cells~items; m=""; v=""; fields=.directory~new; i=0
  do c over cells
    i=i+1
    if c="0" | c="1" then do; m=m"1"; v=v||c; iterate; end
    m=m"0"; v=v"0"
    parse var c name "." bit
    if fields[name]==.nil then fields[name]=.array~new
    fields[name]~append(.array~of(i,bit))
  end
  base=v; mask=x2c(b2x(m)); match=x2c(b2x(v))
::method fromLetters class                 /* 0100ddddss: a letter's bits run downward */
  use arg text
  cells=.array~new
  do i=1 to text~length
    c=text~subchar(i)
    if c="0" | c="1" then cells~append(c)
    else cells~append(c"."||text~substr(i+1)~countstr(c))
  end
  return self~new(cells)
::method fits
  expose mask match
  use arg word
  return bitand(word,mask)==match
::method field                             /* a field out of a string of bits */
  expose fields
  use arg bits,name
  v=0
  do c over fields[name]; v=v+bits~subchar(c[1])*2**c[2]; end
  return v
::method all                               /* every field of a word.  A field whose bits stand side by side, highest first (nearly all), is cut out in one piece (dev63) */
  expose fields runs
  use arg bits
  if \var("runs") then do
    runs=.array~new
    do n over fields~allIndexes
      cells=fields[n]; first=cells[1][1]; len=cells~items; plain=.true
      do j=1 to len; if cells[j][1]\=first+j-1 | cells[j][2]\=len-j then plain=.false; end
      if plain then runs~append(.array~of(n,first,len)); else runs~append(.array~of(n,0,0))
    end
  end
  d=.directory~new
  do j=1 to runs~items
    r=runs[j]
    if r[2]=0 then d[r[1]]=self~field(bits,r[1]); else d[r[1]]=x2d(b2x(bits~substr(r[2],r[3])))
  end
  return d
::method put                               /* field values -> bytes, highest first */
  expose fields base
  use arg values
  b=.mutablebuffer~new(base)
  do n over fields~allIndexes
    v=values[n]
    if v==.nil then v=0
    do c over fields[n]
      p=2**c[2]
      if v>=0 then b~overlay(v%p//2,c[1])
      else b~overlay(1-((-v-1)%p//2),c[1])
    end
  end
  return x2c(b2x(b~string))
::method has
  expose fields
  use arg name
  return fields[name]\==.nil

::class AsmPlainCpu public subclass AsmCpu
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute kx                             /* which bytes of the last value were known */
::method need                              /* a register something is computed from */
  use arg r,why=""
  if self~at("K."r)~pos("0")>0 then self~uninitialised(r||why)
  return self~at(r)
::method put
  use arg r,v,k=""
  if k=="" then k=copies("1",self~registerSize(r))
  self~set(r,v); self~set("K."r,k)
::method copy                              /* a register that is only moved */
  expose kx
  use arg r
  kx=self~at("K."r)
  return self~at(r)
::method load
  expose kx
  use arg a,n=1
  v=c2d(self~memory~read(a,n)~reverse); kx=self~memory~known
  return v
::method loadNeeded
  expose kx
  use arg a,n=1
  v=self~load(a,n)
  if kx~pos("0")>0 then self~uninitialised("the" n "byte(s) at" self~machine~where(a))
  return v
::method store
  use arg a,n,v,k=""
  if k=="" then k=copies("1",n)
  self~memory~write(a,d2c(v,n)~reverse,k~left(n))
::method aligned
  use arg a,n,what
  if a//n\=0 then call fault "ADDRESS_ERROR",what n "bytes at" self~machine~where(a)", which is not a multiple of" n
/* calls whose return address is in a register, not on the stack */
::method enter
  use arg back
  self~pushFrame(back,self~at(self~stackPointer))
::method leave
  use arg found,what
  if \self~checkAbi then return
  f=self~at("FRAMES"); sp=self~at(self~stackPointer)
  if f==.nil then call fault "RETURN_WITHOUT_CALL",what "has nothing to return to","Leave the program through the environment instead ("self~environment~exitAdvice")."
  if found\==f~returnAddress then call fault "BAD_RETURN",what "would jump to" self~machine~where(found)", but the caller's return address is" self~machine~where(f~returnAddress),"A call overwrites the link register. A function that calls another must save it on the stack first and restore it."
  if sp\==f~sp then call fault "BAD_RETURN",what "returns with a stack pointer that is" signed(wrap(sp-f~sp,self~registerSize("")),self~registerSize("")) "bytes away from where it was at entry"
  do s over f~saved
    now=self~register(s[1])
    if now[1]\==s[2] | now[2]\==s[3] then self~machine~note("ABI_REGISTER",s[1] "is not what it was when this code was called (line" f~line"). The calling convention says it must be preserved.")
  end
  self~set("FRAMES",f~parent)
::method jumpedBack                        /* compilers also return with a jump through some other register */
  use arg target
  f=self~at("FRAMES")
  if f==.nil then return .false
  if f~returnAddress\==target then return .false
  self~set("FRAMES",f~parent)
  return .true
::method nameOf                            /* an address in a listing */
  use arg a
  if self~machine\==.nil then if self~machine~program\==.nil then do
    n=self~machine~program~nameOf(a)
    if n\=="" then return n
  end
  return "0x"d2x(a)
/* A service of the environment at a fixed address (CP/M's BDOS, a monitor's print routine).
 * The chip sees one instruction there: do it, then return as the chip returns. */
::method service
  use arg address,op
  if \self~environment~hasMethod("SERVICEAT") then return .nil
  s=self~environment~serviceAt(address)
  if s=="" then return .nil
  i=.AsmInstruction~new(address)
  i~op=op; i~length=0; i~mnemonic=s; i~text="<"s">"; i~operands=.array~of(s)
  return i

::class AsmPlainAssembler public subclass AsmAssembler
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute marks                          /* what starts a comment */
::attribute base                           /* where a program starts without ORG */
::attribute wordBytes                      /* size of .word */
::attribute bigChars
::method init
  expose marks base wordBytes origin
  use arg set,marks,base,wordBytes
  self~init:super(set)
::method hereToken
  return "."
::method fullName                          /* GNU's .L labels are not local to the label before them */
  use arg name
  if name~left(2)==".L" then return name
  return self~fullName:super(name)
::method characters
  use arg s
  return c2d(s~reverse)
::method number
  use arg w
  if w~datatype("W") then return w
  u=w~upper; c=u~left(1); r=u~substr(2)
  if c="$" & r\=="" then if r~datatype("X") then return x2d(r)
  if c="%" & r\=="" then if r~datatype("B") then return x2d(b2x(r))
  if u~left(2)="0X" & u~length>2 then if u~substr(3)~datatype("X") then return x2d(u~substr(3))
  if u~left(2)="0B" & u~length>2 then if u~substr(3)~datatype("B") then return x2d(b2x(u~substr(3)))
  if pos(c,"0123456789")>0 then if u~right(1)="H" then if u~left(u~length-1)~datatype("X") then return x2d(u~left(u~length-1))
  if pos(c,"0123456789$%")>0 then call fault "BAD_NUMBER","'"w"' is not a number","Hexadecimal is 0x1F or $1F, binary is 0b1010."
  return ""
::method plainName private                 /* .word and WORD are one directive, but .b is not B */
  use arg m
  m=m~upper
  if m~left(1)="." then return m~substr(2)
  if wordpos(m,"ORG DB DW DS DEFB DEFW DEFS DEFM EQU SET = ALIGN END BYTE WORD")>0 then return m
  return ""
::method isDirective
  use arg m
  return self~plainName(m)\==""
::method known
  use arg w
  if self~isDirective(w) then return .true
  return self~isInstruction(w~upper)
::method isInstruction
  use arg w
  return self~instructionSet~isKnown(w)
::method parseLine
  expose marks
  use arg l
  t=l~text; quote=.false
  do i=1 to t~length
    c=t~subchar(i)
    if c='"' then quote=\quote
    if quote then iterate
    if c="'" & t~substr(i+2,1)="'" then do; i=i+2; iterate; end
    do m over marks
      if t~substr(i,m~length)==m then do
        t=t~left(i-1)
        leave i
      end
    end
  end
  if t~strip=="" then return
  indented=(t~left(1)=" ")
  t=t~strip
  p=t~pos(":")
  if p>1 then if t~left(p-1)~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.$")=0 then do
    l~label=t~left(p-1); t=t~substr(p+1)~strip
  end
  parse var t w rest
  if l~label=="" then do
    n=rest~word(1)~upper
    if n="=" | n="EQU" | n=".EQU" | w~pos("=")>1 & \self~known(w) then do
      if w~pos("=")>1 then parse var t l~label "=" rest
      else parse var t l~label . rest
      l~label=l~label~strip; w="="
    end
    else if \indented then if \self~known(w) then do
      if rest="" then if self~instructionSet~suggest(w~upper)\=="" then self~doubtful(l~number,w)
      if rest="" | self~known(rest~word(1)) then do
        l~label=w
        parse var rest w rest
      end
    end
  end
  if l~label\=="" then if self~isRegister(l~label) then call fault "BAD_LABEL",l~label "is a register and cannot be a label"
  l~mnemonic=w~upper; l~rest=rest~strip
::method doubtful private
  use arg n,w
  f=.AsmFault~new("LABEL_OR_TYPO",w "alone at the start of a line is a label. If an instruction was meant:" self~instructionSet~suggest(w~upper))
  f~line=n
  self~program~notes~append(f)
::method startPass
  self~section(0,self~base)
::method definesLabel
  use arg l
  return wordpos(self~plainName(l~mnemonic),"= EQU SET ORG")=0 | l~mnemonic=""
::method directive
  expose wordBytes
  use arg l
  m=self~plainName(l~mnemonic); r=l~rest
  l~group="data/rw"
  select
    when m="=" | m="EQU" | m="SET" then do
      if l~label=="" then do
        parse var r name "," r
        l~label=name~strip; l~mnemonic="="; l~rest=r
      end
      v=self~expression~value(r)
      self~define(l~label,v,self~expression~usesLabel,m="SET")
      return ""
    end
    when m="ORG" then do
      v=self~expression~value(r)
      if v=="?" then call fault "BAD_DIRECTIVE","ORG needs an address that is known here"
      self~moveTo(v)
      if l~label\=="" then self~define(l~label,v)
      return ""
    end
    when m="END" then return ""
    when wordpos(m,"BYTE DB DEFB BYT DEFM")>0 then return self~values(r,1)
    when wordpos(m,"HALF HWORD SHORT 2BYTE DW DEFW DBYT ADDR")>0 then return self~values(r,2)
    when m="WORD" then return self~values(r,wordBytes)
    when wordpos(m,"LONG INT 4BYTE DWORD")>0 then return self~values(r,4)
    when m="ASCII" | m="ASCIZ" | m="ASCIIZ" | m="STRING" then do
      z=""
      if m\="ASCII" then z="00"x
      b=""
      do x over self~splitOperands(r); b=b||self~values(x,1)||z; end
      return b
    end
    when wordpos(m,"SPACE ZERO SKIP RES DS DEFS FILL")>0 then do
      parse var r c "," v
      n=self~expression~value(c)
      if n=="?" then call fault "BAD_DIRECTIVE",m "needs a count that is known here"
      if n<0 then call fault "BAD_DIRECTIVE",m "cannot reserve" n
      if v="" & wordpos(m,"RES DS DEFS")>0 then return .AsmReserve~new(n)
      if v="" then v=0
      return copies(self~values(v,1),n)
    end
    when m="COMM" | m="LCOMM" then do            /* a zeroed variable, placed here */
      a=self~splitOperands(r); g=1
      if a~items=3 then g=self~expression~value(a[3])
      pad=(g-self~here//g)//g
      self~define(a[1],self~here+pad)
      return copies("00"x,pad+self~expression~value(a[2]))
    end
    when m="ALIGN" | m="P2ALIGN" | m="BALIGN" | m="EVEN" then do
      parse var r n ","
      if n="" then n=1
      n=self~expression~value(n)
      if m\="BALIGN" & wordBytes=4 then n=2**n
      if m="EVEN" then n=2
      l~group="code/rx"
      return self~filler((n-self~here//n)//n)
    end
    when wordpos(m,"TEXT DATA BSS RODATA SECTION SEGMENT GLOBL GLOBAL EXPORT TYPE SIZE OPTION CPU ARCH FILE IDENT ATTRIBUTE EABI_ATTRIBUTE SYNTAX WEAK LOCAL FNSTART FNEND FPU PROC ENDPROC AREA SETCPU")>0 then return ""
    otherwise call fault "NOT_MODELLED",l~mnemonic "is not supported by this assembler"
  end
::method filler
  use arg n
  return copies("00"x,n)
::method values
  use arg text,n
  b=""; a=self~splitOperands(text)
  if a~items=0 then call fault "BAD_DIRECTIVE","a data directive needs at least one value"
  do x over a
    q=x~left(1)
    if (q='"' | q="'" & x~length>3) & x~right(1)==q then do
      s=x~substr(2,x~length-2)~changestr("\n","0A"x)~changestr("\r","0D"x)~changestr("\t","09"x)~changestr("\0","00"x)
      if n=1 then do; b=b||s; iterate; end
    end
    v=self~low(x)
    if v=="?" then v=0
    m=pow256(n)
    if v<-(m%2) | v>=m then call fault "OUT_OF_RANGE",x "is" v", which does not fit in" n*8 "bits"
    b=b||d2c(wrap(v,n),n)~reverse
  end
  return b
::method low                               /* <x and >x: low and high byte, on the 8-bit chips */
  use arg t
  t=t~strip
  if t~left(1)="<" then f=1
  else if t~left(1)=">" then f=256
  else return self~expression~value(t)
  v=self~expression~value(t~substr(2))
  if v=="?" then return v
  return wrap(v,2)%f//256
::method build
  use arg program
  self~layoutSegments(program)
  do n over .array~of("_start","main","start","START","MAIN")
    if program~symbols[n]\==.nil then do
      program~entry=program~symbols[n]; program~entryName=n
      return
    end
  end
  do l over program~listing
    if l~isCode then do
      program~entry=l~address
      return
    end
  end
  call fault "NO_CODE","there is no instruction in this program"
::method noForm                            /* the operands do not fit any published form */
  use arg l,forms
  t=""
  do f over forms
    x=f~operandText
    if x=="" then x="(no operands)"
    if t~pos(";" x";")=0 then t=t x";"
  end
  call fault "NO_SUCH_FORM","the" self~instructionSet~title~word(1) "chip has no" (l~mnemonic l~rest)~strip,"Published forms:"||t~strip("T",";")
::method ranged                            /* a value for a field, or a refusal */
  use arg v,low,high,what
  if v=="?" then return 0
  if v<low | v>high then call fault "OUT_OF_RANGE",what "is" v", outside" low "to" high
  return v

/* Linux system calls with the registers given by name; numbers as on 32-bit chips */
::class LinuxCalls public subclass AsmEnvironment
::constant module_version "0.1-dev64"
::constant module_lastChanged "2026-12-29"
::attribute door                           /* the files of a host: .nil, or an object that answers open close read write seek remove (see the README, "A door for files") */
::attribute failed get                     /* the last call failed: its result is the error number, and the chip says so in its own way */
::attribute arguments                      /* of a started process: an array of texts, the name of the program first.  Set before the program is loaded */
::attribute strings                        /* its environment: an array of NAME=value */
::attribute userId                         /* the number of its user and group, real and effective */
::attribute processId
::attribute given                          /* what the door gave (random bytes, the time), in the order of the asking: a run that is stepped back and repeated gets the same again */
::method init                              /* regs: number, then the arguments; codes: read write exit exit_group; more: names and numbers of the further calls; word: bytes of a word of the stack, its byte order and the stack pointer, "8B R1" */
  expose regs codes more door failed arguments strings word heapTop maps given
  use arg name,regs,codes,input="",more="",word=""
  self~init:super(name,x2d("7FFF0000"),x2d("7FFFF000"),input)
  door=.nil; failed=.false; arguments=.array~new; strings=.array~new; heapTop=0; maps=x2d("40000000"); given=.array~new
  self~set("BREAK0",-1)                    /* no break yet: only a started process has one */
  self~userId=1000; self~processId=4242
::method frozenOptions                     /* how far memory is mapped goes with a frozen machine */
  expose heapTop maps given
  d=self~frozenOptions:super; d["heapTop"]=heapTop; d["maps"]=maps
  t=""; do g over given; t=t c2x(g); end      /* texts, written so that they can stand in a frozen machine */
  d["given"]=t~strip
  return d
::method restoreOptions
  expose heapTop maps given
  use arg options
  self~restoreOptions:super(options); heapTop=options["heapTop"]; maps=options["maps"]
  given=.array~new; if options["given"]\==.nil then do g over options["given"]~makearray(" "); given~append(x2c(g)); end
/* Something that only the host knows: random bytes, the time.  The door is asked once for each; how many were asked is state
   (GIVEN), and what was answered is kept.  So a run that is stepped back and goes forward again gets the same answers, and
   the door is not asked twice.  what: the method of the door; a: its argument, or .nil. */
::method gift private
  expose door given
  use arg what,a=.nil
  k=self~at("GIVEN"); if k==.nil | k=="" then k=0
  k=k+1; self~set("GIVEN",k)
  if k<=given~items then return given[k]
  if a==.nil then g=door~send(what); else g=door~send(what,a)
  if what=="NOW" then g=g[1] g[2]
  g=g~string; given[k]=g
  return g
::method hostHas private                   /* does a door stand here, and does it answer this? */
  expose door
  use arg what
  if door==.nil then return .false
  return door~hasMethod(what)
::method wordOf private                    /* a number as a word of the stack */
  expose word
  use arg n
  w=d2c(n,word~left(1)); if word~substr(2,1)=="L" then w=w~reverse
  return w
::method text private                      /* the bytes at an address up to the zero byte: a path */
  use arg a,what
  t=""
  do i=0 to 4095
    c=self~memory~read(a+i,1)
    if self~memory~known~pos("0")>0 then self~cpu~uninitialised("the byte at" self~machine~where(a+i) "in" what)
    if c=="00"x then return t
    t=t||c
  end
  call fault "UNMAPPED_ADDRESS",what "has no end in 4096 bytes"
::method doorCall private                  /* a call that only a host with files can answer -> the result, negative: an error number */
  expose regs door
  use arg what
  if door==.nil then call fault "NOT_MODELLED","the system call" what "needs files, and no host has put a door for files into these surroundings","A host sets environment~door; the AS/400 platform does for PASE."
  a1=self~needed(regs[2],4,"the first argument of" what)
  select case what
    when "open" then return door~open(self~text(a1,"the path of open"),self~needed(regs[3],4,"the flags of open"),self~masked(self~needed(regs[4],4,"the mode of open")))
    when "close" then do; if self~at("DIR."a1)\==.nil then self~set("DIR."a1,.nil); return door~close(a1); end
    when "unlink" then return door~remove(self~text(a1,"the path of unlink"))
    when "lseek" then do
      o=self~needed(regs[3],8,"the offset of lseek"); if o>=2**63 then o=o-2**64
      return self~seekTo(a1,o,self~needed(regs[4],4,"the origin of lseek"))
    end
    when "_llseek" then do                 /* the offset in two halves, and the new place written where the fourth argument says: the C library of Power seeks so */
      o=self~needed(regs[3],4,"the upper half of the offset")//4294967296*4294967296+self~needed(regs[4],4,"the lower half of the offset")//4294967296; if o>=2**63 then o=o-2**64
      r=self~seekTo(a1,o,self~needed(regs[6],4,"the origin of _llseek")); if r<0 then return r
      self~memory~write(self~needed(regs[5],4,"the address for the place"),d2c(r,8)); return 0
    end
    /* ---- what a file is, and directories (by Claude (Fable 5.2), 29 December 2026).  The host answers through more methods of the same
       door; one that it does not have is refused by name, so an older host goes on as it did. ---- */
    when "stat", "lstat" then do
      r=self~asked("STATUS",what)~status(self~text(a1,"the path of" what),what=="stat")
      return self~statusTo(r,self~needed(regs[3],4,"the address for the answer of" what))
    end
    when "newfstatat" then do              /* fstatat: a path from the working directory, or the descriptor itself when the path is empty */
      path=self~text(self~needed(regs[3],4,"the path of fstatat"),"the path of fstatat"); flag=self~needed(regs[5],4,"the flags of fstatat")
      to=self~needed(regs[4],4,"the address for the answer of fstatat")
      if path=="" & flag%4096//2=1 then return self~statusTo(self~descriptorStatus(a1),to)      /* AT_EMPTY_PATH */
      if a1\=4294967196 & a1\=18446744073709551516 & path~left(1)\=="/" then return -38     /* only from the working directory (AT_FDCWD): ENOSYS says that this is not here */
      return self~statusTo(self~asked("STATUS",what)~status(path,flag%256//2=0),to)            /* AT_SYMLINK_NOFOLLOW */
    end
    when "fstat" then return self~statusTo(self~descriptorStatus(a1),self~needed(regs[3],4,"the address for the answer of fstat"))
    when "getdents64" then do              /* the entries of an open directory, as many records as the buffer holds */
      to=self~needed(regs[3],4,"the buffer of getdents"); room=self~needed(regs[4],4,"the size of the buffer of getdents")
      list=self~asked("ENTRIES",what)~entries(a1)
      if \list~isA(.Array) then return list                                                   /* a negative error number: no directory */
      at=self~at("DIR."a1); if at==.nil then at=0
      out=""
      do i=at+1 to list~items+2
        if i=1 then e=.array~of(".","d",1); else if i=2 then e=.array~of("..","d",2); else e=list[i-2]
        name=e[1]; size=19+name~length+1; size=size+(8-size//8)//8
        if out~length+size>room then leave
        ino=e[3]; if ino==.nil then ino=i
        out=out||d2c(ino,8)||d2c(i,8)||d2c(size,2)||d2c(wordpos(e[2],"- - - d - - - f - l"),1)||name~left(size-19,"00"x)
        at=i
      end
      if out=="" & at<list~items+2 then return -22                                             /* the buffer holds not one record: EINVAL */
      self~set("DIR."a1,at)
      if out\=="" then self~memory~write(to,out)
      return out~length
    end
    when "getcwd" then do
      to=a1; room=self~needed(regs[3],4,"the size of the buffer of getcwd")
      t=self~asked("CURRENT",what)~current||"00"x
      if t~length>room then return -34                                                         /* ERANGE */
      self~memory~write(to,t); return t~length
    end
    when "chdir" then return self~asked("CHANGE",what)~change(self~text(a1,"the path of chdir"))
    when "access" then return self~asked("ACCESS",what)~access(self~text(a1,"the path of access"),self~needed(regs[3],4,"the mode of access"))
    when "mkdir" then return self~asked("MAKEDIRECTORY",what)~makeDirectory(self~text(a1,"the path of mkdir"),self~masked(self~needed(regs[3],4,"the mode of mkdir")))
    when "rmdir" then return self~asked("REMOVEDIRECTORY",what)~removeDirectory(self~text(a1,"the path of rmdir"))
    when "rename" then return self~asked("RENAME",what)~rename(self~text(a1,"the old path of rename"),self~text(self~needed(regs[3],4,"the new path of rename"),"the new path of rename"))
    /* ---- what is done to a file that is open or has a name (by Claude (Fable 5.2), 29 December 2026) ---- */
    when "chmod" then return self~asked("RIGHTS",what)~rights(self~text(a1,"the path of chmod"),self~needed(regs[3],4,"the rights of chmod")//4096)
    when "fchmod" then return self~asked("RIGHTSOF",what)~rightsOf(a1,self~needed(regs[3],4,"the rights of fchmod")//4096)
    when "truncate" then return self~asked("RESIZE",what)~resize(self~text(a1,"the path of truncate"),self~length(regs[3],what))
    when "ftruncate" then return self~asked("RESIZEOF",what)~resizeOf(a1,self~length(regs[3],what))
    when "dup", "dup2", "dup3" then do     /* a second number for an open file; the two share the place.  Descriptors 0, 1 and 2 are not the host's */
      to=.nil; if what\=="dup" then to=self~needed(regs[3],4,"the new descriptor of" what)
      low=(a1<3); if to\==.nil then if to<3 then low=.true
      if low then call fault "NOT_MODELLED",what "with standard input, output or error: these three stay with the surroundings and cannot be copied or replaced","A program that sends its output to a file this way is not modelled; the shell of the host can do it."
      if to==.nil then return self~asked("DUPLICATE",what)~duplicate(a1)
      if to=a1 then do; if what=="dup3" then return -22; return to; end
      return self~asked("DUPLICATE",what)~duplicate(a1,to)
    end
    when "fsync", "fdatasync" then do      /* what is written is with the host at once */
      if a1<3 then return -22
      r=door~seek(a1,0,1); if r<0 then return r
      return 0
    end
    when "pread64", "pwrite64" then do     /* read or write at a place, and the place of the descriptor stays: three steps through the door */
      n=self~needed(regs[4],4,"the byte count of" what); o=self~length(regs[5],what)
      if o<0 then return -22
      was=door~seek(a1,0,1); if was<0 then return was
      r=door~seek(a1,o,0); if r<0 then return r
      if what=="pread64" then do
        x=door~read(a1,n); r=x[1]
        if r>0 then self~memory~write(self~needed(regs[3],4,"the buffer of pread"),x[2])
      end
      else do
        t=""
        if n>0 then do; a=self~needed(regs[3],4,"the buffer of pwrite"); t=self~memory~read(a,n); p=self~memory~known~pos("0"); if p>0 then self~cpu~uninitialised("the byte at" self~machine~where(a+p-1) "in what pwrite writes"); end
        r=door~write(a1,t)
      end
      ignore=door~seek(a1,was,0); return r
    end
    when "symlink" then return self~asked("MAKELINK",what)~makeLink(self~text(a1,"the target of symlink"),self~text(self~needed(regs[3],4,"the path of symlink"),"the path of symlink"))
    when "link" then return -1             /* EPERM: a file has one name here, as on file systems without hard links */
    when "readlink" then do                /* where a link points; a host without links says that the name is no link */
      if \door~hasMethod("LINK") then return -22
      t=door~link(self~text(a1,"the path of readlink")); if t~left(1)\=="/" then if t~datatype("W") then if t<0 then return t      /* a negative error number */
      room=self~needed(regs[4],4,"the size of the buffer of readlink"); if t~length>room then t=t~left(room)
      if t\=="" then self~memory~write(self~needed(regs[3],4,"the buffer of readlink"),t)
      return t~length
    end
    otherwise call fault "NOT_MODELLED","the system call" what
  end
::method masked private                    /* the rights of a new file or directory without those that umask takes away */
  use arg mode
  u=self~at("UMASK"); if u==.nil | u=="" then u=18
  return c2d(bitand(d2c(mode//4096,2),bitxor(d2c(u,2),"0FFF"x)))
::method length private                    /* a length or an offset of 64 bits, signed */
  use arg r,what
  v=self~needed(r,8,"the length or the place of" what); if v>=2**63 then v=v-2**64
  return v
::method seekTo private                    /* descriptor, offset, origin -> the new place, or a negative error number */
  expose door
  use arg fd,o,origin
  if self~at("DIR."fd)\==.nil then do      /* a directory that is being read: rewinddir and seekdir; the place is an entry number, kept here */
    if o<0 | origin\=0 then return -22
    self~set("DIR."fd,o); return o
  end
  return door~seek(fd,o,origin)
::method asked private                     /* the door, if it answers this; else the program is stopped and told what the host lacks */
  expose door
  use arg method,what
  if \door~hasMethod(method) then call fault "NOT_MODELLED","the system call" what": the door for files of this host has no method" method~lower,"The host answers it by giving its door that method; README, 'What a file is, and directories'."
  return door
::method descriptorStatus private          /* standard input, output and error are pipes here; the others are the host's */
  expose door
  use arg fd
  if fd<3 then return .array~of("p",0,384,self~userId,self~userId,0,fd+3,1)
  return self~asked("STATUSOF","fstat")~statusOf(fd)
/* What the host says of a file -> the record of the Linux kernel for ppc64 (struct stat, 144 bytes) at an address.
   The host gives a negative error number, or an array: kind (f file, d directory, l link, p pipe), size in bytes, the rights as a
   number (0 to 4095), the user, the group, seconds since 1970 of the last change, a number for the file, the count of names. */
::method statusTo private
  use arg r,to
  if \r~isA(.Array) then return r
  kind=wordpos(r[1],"p - - d - - - f - l"); if kind=0 then kind=8
  size=r[2]; when=r[6]; if when==.nil then when=0
  ino=r[7]; if ino==.nil then ino=1; links=r[8]; if links==.nil then links=1
  t=d2c(1,8)||d2c(ino,8)||d2c(links,8)||d2c(kind*4096+r[3]//4096,4)||d2c(r[4],4)||d2c(r[5],4)||d2c(0,4)||d2c(0,8)||d2c(size,8)||d2c(4096,8)||d2c((size+511)%512,8)
  t=t||copies(d2c(when,8)||d2c(0,8),3)||copies("00"x,24)
  self~memory~write(to,t); return 0
::method prepare                           /* a linked program starts with no arguments: argc 0 on its stack */
  expose arguments strings word heapTop door
  use arg program
  if \program~startsProcess then do; self~prepare:super(program); return; end
  self~memory~map(self~stackTop-self~stackSize,self~stackSize,"rw","the stack")
  top=0; do s over program~segments; if s~space=="" then top=max(top,s~base+s~size); end
  heapTop=top+(65536-top//65536)//65536; self~set("BREAK",heapTop); self~set("BREAK0",heapTop); self~set("HEAP",heapTop); self~set("MAPS",x2d("40000000"))       /* the program break begins behind the program, on a page of 64 K */
  if arguments~items=0 & strings~items=0 & (program~headers==.nil | word=="") then do
    self~memory~poke(self~stackTop-32,copies("00"x,32))
    self~cpu~reset(program~entry,self~stackTop-32,"")
    return
  end
  /* the stack of a new process, as Linux builds it: the count, the addresses of the arguments, 0, those of the environment, 0, the auxiliary vector; the texts above */
  if word=="" then call fault "NOT_MODELLED","arguments for a program on this chip","Modelled for ppc64."
  self~set("GIVEN",0)
  if self~hostHas("USERID") then self~userId=door~userId            /* who runs it, where the host says so */
  if self~hostHas("PROCESSID") then self~processId=door~processId
  seed=x2c("A1C4E5D0B2F3A4958677685940312213")                       /* AT_RANDOM: 16 bytes, the same in every run, so that a run can be repeated ... */
  if self~hostHas("RANDOM") then seed=self~gift("RANDOM",16)~left(16,"00"x)      /* ... or those of the host, where its door gives random bytes */
  at=self~stackTop-32; random=at; self~memory~poke(random,seed)
  table=self~wordOf(arguments~items)
  do list over .array~of(arguments,strings)
    do t over list
      t=t||"00"x; at=at-t~length
      if at<self~stackTop-self~stackSize%2 then call fault "BAD_COMMAND","the arguments and the environment take more than half of the stack"
      self~memory~poke(at,t); table=table||self~wordOf(at)
    end
    table=table||self~wordOf(0)
  end
  /* what a C library reads at its start: where the program headers are (it finds its thread-local storage there), the page, who runs it */
  aux=.array~of(6,65536, 9,program~entry, 11,self~userId, 12,self~userId, 13,self~userId, 14,self~userId, 16,0, 23,0, 25,random)
  if program~headers\==.nil then do; aux~append(3); aux~append(program~headers[1]); aux~append(4); aux~append(program~headers[2]); aux~append(5); aux~append(program~headers[3]); end
  do v over aux; table=table||self~wordOf(v); end
  table=table||self~wordOf(0)||self~wordOf(0)
  sp=at-table~length; sp=sp-sp//16
  self~memory~poke(sp,table)
  self~cpu~reset(program~entry,sp,"")
  self~cpu~setRegister(word~word(2),sp)       /* the process finds the count where its stack pointer points */
  if self~cpu~hasMethod("LINUXSTART") then self~cpu~linuxStart(program~entry,sp)      /* and its registers as the kernel leaves them */
/* The calls that a C library makes around the program's own: at its start, for its buffers, at its end.
   Each has one honest answer here; none of them pretends that something happened. */
::method libraryCall private
  expose regs door
  use arg what
  select case what
    when "set_tid_address", "getpid", "gettid" then return self~processId
    when "getuid", "geteuid", "getgid", "getegid" then return self~userId
    /* ---- everyday calls that need no host (by Claude (Fable 5.2), 29 December 2026) ---- */
    when "getppid" then return 1           /* the parent is the first process */
    when "umask" then do                   /* kept as state; open and mkdir take these rights away before the host is asked */
      old=self~at("UMASK"); if old==.nil | old=="" then old=18
      self~set("UMASK",self~needed(regs[2],4,"the mask of umask")//512); return old
    end
    when "nanosleep", "clock_nanosleep" then do      /* a sleep takes no time; the clock of the program moves on by it */
      a=regs[2]; if what=="clock_nanosleep" then a=regs[4]
      a=self~needed(a,4,"the address of the time to sleep"); e=self~memory~read(a,16)
      if self~memory~known~pos("0")>0 then self~cpu~uninitialised("the time to sleep at" self~machine~where(a))
      sec=c2d(e~left(8)); ns=c2d(e~right(8)); if sec>=2**63 | ns>999999999 then return -22
      if what=="clock_nanosleep" then if self~needed(regs[3],4,"the flags of clock_nanosleep")//2=1 then return 0      /* until a time of the clock: it is that time now */
      slept=self~at("SLEPT"); if slept==.nil | slept=="" then slept=0
      self~set("SLEPT",slept+sec*1000000000+ns); return 0
    end
    when "uname" then do                   /* six names of 65 bytes: system, node, release, version, machine, domain; the host may give the first five */
      names=.array~of("Linux","localhost","5.10.0","#1","ppc64")
      if self~hostHas("NAMES") then do; g=door~names; if g~isA(.Array) then do i=1 to min(5,g~items); if g[i]\==.nil then names[i]=g[i]~string; end; end
      t=""; do i=1 to 5; t=t||names[i]~left(64,"00"x)||"00"x; end
      self~memory~write(self~needed(regs[2],4,"the address for uname"),t||"(none)"~left(65,"00"x)); return 0
    end
    when "getrlimit", "ugetrlimit", "prlimit64" then do      /* limits are told, and cannot be set: 1024 open files, a stack of 8 megabytes, no other limit */
      which=regs[2]; to=regs[3]
      if what=="prlimit64" then do
        who=self~needed(regs[2],4,"the process of prlimit"); if who\=0 & who\=self~processId then return -3
        if self~needed(regs[4],8,"the new limit of prlimit")\=0 then return -1      /* EPERM */
        which=regs[3]; to=regs[5]
      end
      which=self~needed(which,4,"the resource of" what); to=self~needed(to,8,"the address for the limit")
      if which>15 then return -22
      if to=0 then return 0
      none=18446744073709551615; soft=none; hard=none
      if which=7 then do; soft=1024; hard=1024; end
      if which=3 then soft=8388608
      self~memory~write(to,d2c(soft,8)||d2c(hard,8)); return 0
    end
    when "ioctl" then return -25           /* ENOTTY: no descriptor is a terminal, so the library buffers its output whole */
    when "mprotect", "madvise" then return 0      /* memory keeps its rights */
    when "rt_sigaction" then do            /* what a program sets for a signal is kept and told back; no signal arrives from outside */
      n=self~needed(regs[2],4,"the signal"); new=self~needed(regs[3],4,"the address of the new action"); old=self~needed(regs[4],4,"the address of the old action")
      if n<1 | n>64 | ((n=9 | n=19) & new\=0) then return -22
      was=self~at("SIG."n); if was==.nil | was=="" then was=copies("00",32) copies("1",32)       /* the default action */
      if new\=0 then do; b=self~memory~read(new,32); self~set("SIG."n,c2x(b) self~memory~known); end
      if old\=0 then self~memory~write(old,x2c(was~word(1)),was~word(2))
      return 0
    end
    when "rt_sigprocmask" then do          /* the mask is kept and told back */
      how=self~needed(regs[2],4,"how the mask changes"); new=self~needed(regs[3],4,"the address of the new mask"); old=self~needed(regs[4],4,"the address of the old mask")
      was=self~at("SIGMASK"); if was==.nil | was=="" then was=copies("00",8)
      if new\=0 then do
        b=self~memory~read(new,8); p=self~memory~known~pos("0"); if p>0 then self~cpu~uninitialised("the byte at" self~machine~where(new+p-1) "of a signal mask")
        select case how
          when 0 then b=bitor(x2c(was),b)
          when 1 then b=bitand(x2c(was),bitxor(b,copies("FF"x,8)))
          when 2 then nop
          otherwise return -22
        end
        self~set("SIGMASK",c2x(b))
      end
      if old\=0 then self~memory~write(old,x2c(was))
      return 0
    end
    when "kill", "tkill", "tgkill" then do /* a signal that the program sends to itself; there is nobody else */
      if what=="tgkill" then do; who=self~needed(regs[3],4,"the thread"); n=self~needed(regs[4],4,"the signal"); end
      else do; who=self~needed(regs[2],4,"the process"); n=self~needed(regs[3],4,"the signal"); end
      if who\=self~processId then return -3      /* ESRCH */
      if n=0 then return 0
      if n<1 | n>64 then return -22
      was=self~at("SIG."n); h=0; if was\==.nil & was\=="" then h=x2d(was~word(1)~left(16))
      if h=1 & n\=9 & n\=19 then return 0      /* ignored */
      if h>1 then call fault "NOT_MODELLED","a signal ("n") for which the program has a handler: no signal is delivered here","Signals with the default action end the program; ignored ones do nothing."
      if wordpos(n,"17 18 23 28")>0 then return 0      /* SIGCHLD, SIGCONT, SIGURG, SIGWINCH: the default is to do nothing */
      if wordpos(n,"19 20 21 22")>0 then call fault "NOT_MODELLED","a signal that stops the process ("n"): there is nobody to continue it"
      self~set("EXIT",128+n); return 0       /* the default action ends the process: the status that a shell shows, 134 for abort() */
    end
    when "fork", "vfork", "clone", "execve", "pipe", "pipe2" then call fault "NOT_MODELLED",what": these surroundings have one process, and it cannot start another or make a pipe to one","system() and popen() of a C library come here."
    when "sched_getaffinity" then do       /* one processor: the first, as the mask of the kernel says it, in one word of the chip */
      n=self~needed(regs[3],4,"the size of the mask"); if n<8 then return -22
      self~memory~write(self~needed(regs[4],4,"the address of the mask"),self~wordOf(1)); return 8
    end
    when "mremap" then return -12          /* ENOMEM: the library then takes new memory and copies */
    when "fcntl" then do                   /* the flags of a descriptor: there is no other program to inherit it */
      c=self~needed(regs[3],4,"the command of fcntl"); if c=1 | c=3 then return 0; if c=2 | c=4 then return 0
      call fault "NOT_MODELLED","fcntl with the command" c,"Modelled: F_GETFD 1, F_SETFD 2, F_GETFL 3, F_SETFL 4."
    end
    when "clock_gettime" then do           /* a clock that depends on nothing outside: 21 June 1988, and a microsecond for each instruction; or the clock of the host */
      t=self~machine~steps; a=self~needed(regs[3],4,"the address of the time")
      slept=self~at("SLEPT"); if slept==.nil | slept=="" then slept=0      /* nanoseconds that the program has slept: a sleep takes no time of the host, and the clock moves on by it */
      if self~hostHas("NOW") then do; g=self~gift("NOW"); ns=g~word(2)+slept; self~memory~write(a,d2c(g~word(1)+ns%1000000000,8)||d2c(ns//1000000000,8)); return 0; end
      ns=t//1000000*1000+slept; self~memory~write(a,d2c(582854400+t%1000000+ns%1000000000,8)||d2c(ns//1000000000,8)); return 0
    end
    when "getrandom" then do               /* bytes that are the same in every run */
      a=self~needed(regs[2],4,"the buffer of getrandom"); n=min(self~needed(regs[3],4,"the count of getrandom"),256); b=""
      if n>0 & self~hostHas("RANDOM") then do      /* the bytes of the host; fewer than asked for is allowed, as Linux allows it */
        b=self~gift("RANDOM",n); if b~length>n then b=b~left(n); if b=="" then return -11
        self~memory~write(a,b); return b~length
      end
      do i=1 to n; b=b||d2c((i*167+89)//256); end
      if n>0 then self~memory~write(a,b); return n
    end
    when "writev", "readv" then do         /* several pieces in one call: each is an address and a count */
      fd=self~needed(regs[2],4,"the file descriptor"); v=self~needed(regs[3],4,"the address of the pieces"); k=self~needed(regs[4],4,"the count of pieces")
      if k>1024 then return -22
      total=0
      do i=0 to k-1
        e=self~memory~read(v+16*i,16); if self~memory~known~pos("0")>0 then self~cpu~uninitialised("a piece of" what "at" self~machine~where(v+16*i))
        a=c2d(e~left(8)); n=c2d(e~right(8)); if n=0 then iterate
        if n>1048576 then call fault "UNMAPPED_ADDRESS",what "with a piece of" n "bytes; that is probably not the count that was meant"
        if what=="writev" then do
          t=self~memory~read(a,n); p=self~memory~known~pos("0")
          if p>0 then self~cpu~uninitialised("the byte at" self~machine~where(a+p-1) "in output")
          if fd=1 | fd=2 then got=n; else do; if door==.nil then call fault "NOT_MODELLED","write to the file descriptor" fd; got=door~write(fd,t); end
          if got<0 then return got
          if fd=1 | fd=2 then self~print(t)
        end
        else do
          if fd=0 then do; if total=0 then self~awaited(n); d=self~take(n); got=d~length; self~counted(got); end
          else do; if door==.nil then call fault "NOT_MODELLED","read from a file descriptor other than 0"; x=door~read(fd,n); got=x[1]; d=x[2]; end
          if got<0 then return got
          if d\=="" then self~memory~write(a,d)
        end
        total=total+got; if got<n then leave
      end
      return total
    end
    otherwise call fault "NOT_MODELLED","the system call" what
  end
::method memoryCall private                /* brk, mmap and munmap: memory of the process, no door needed */
  expose regs heapTop maps
  use arg what
  a1=self~needed(regs[2],8,"the first argument of" what)
  select case what
    when "brk" then do                     /* -> the break; a wish that cannot be met leaves it where it was, as Linux does */
      now=self~at("BREAK"); low=self~at("BREAK0")
      if low<0 then call fault "NOT_MODELLED","brk in a program that was called as a function","A started process has a program break: a linked program with its entry."
      if a1<low | a1>low+67108864 then return now
      /* What is mapped stays mapped when the machine steps back; what was filled is state and comes back with it.  So a page
         is mapped once, and filled with zeros each time the break passes it. */
      do while a1>heapTop; self~memory~map(heapTop,65536,"rw","the heap"); heapTop=heapTop+65536; end
      do while a1>self~at("HEAP"); self~memory~poke(self~at("HEAP"),copies("00"x,65536)); self~set("HEAP",self~at("HEAP")+65536); end
      self~set("BREAK",a1); return a1
    end
    when "mmap" then do                    /* memory without a file only */
      if regs~items<5 then call fault "NOT_MODELLED","mmap on this chip"
      if self~at("BREAK0")<0 then call fault "NOT_MODELLED","mmap in a program that was called as a function","A started process has memory of its own: a linked program with its entry."
      n=self~needed(regs[3],8,"the length of mmap"); flags=self~needed(regs[5],4,"the flags of mmap")
      if n=0 then return -22
      if flags%32//2=0 then return -19                                           /* not MAP_ANONYMOUS: a file is not mapped, ENODEV */
      if flags%16//2=1 then call fault "NOT_MODELLED","mmap at a fixed address (MAP_FIXED)"
      n=n+(65536-n//65536)//65536; if n>67108864 then return -12                 /* ENOMEM */
      a=self~at("MAPS"); do while a+n>maps; self~memory~map(maps,65536,"rw","mapped memory"); maps=maps+65536; end      /* as for the heap */
      self~memory~poke(a,copies("00"x,n)); self~set("MAPS",a+n)
      return a
    end
    otherwise return 0                     /* munmap: the memory stays; nothing else is promised */
  end
::method exitAdvice
  expose regs codes
  return regs[1]"="codes[3]"," regs[2]"= exit code"
::method trap
  expose regs codes more door failed
  n=self~needed(regs[1],4,"the system call number"); failed=.false
  select
    when n=codes[1] then do
      fd=self~needed(regs[2],4,"the file descriptor")
      if fd\=0 & door==.nil then call fault "NOT_MODELLED","read from a file descriptor other than 0"
      if fd=0 then do; r=self~needed(regs[4],4,"the byte count"); self~awaited(r); d=self~take(r); r=d~length; self~counted(r); end
      else do; x=door~read(fd,self~needed(regs[4],4,"the byte count")); r=x[1]; d=x[2]; end        /* (count or negative error number, bytes) */
      if d\=="" then self~memory~write(self~needed(regs[3],4,"the buffer address"),d)
    end
    when n=codes[2] then do
      fd=self~needed(regs[2],4,"the file descriptor")
      if fd\=1 & fd\=2 & door==.nil then call fault "NOT_MODELLED","write to the file descriptor" fd
      a=self~needed(regs[3],4,"the buffer address"); r=self~needed(regs[4],4,"the byte count")
      if r>1048576 then call fault "UNMAPPED_ADDRESS","writes" r "bytes; that is probably not the count that was meant"
      t=""
      if r>0 then do
        t=self~memory~read(a,r); p=self~memory~known~pos("0")
        if p>0 then self~cpu~uninitialised("the byte at" self~machine~where(a+p-1) "in output")
      end
      if fd=1 | fd=2 then self~print(t); else r=door~write(fd,t)
    end
    when wordpos(n,more)>0 then do
      what=more~word(wordpos(n,more)-1)
      select
        when wordpos(what,"brk mmap munmap")>0 then r=self~memoryCall(what)
        when wordpos(what,"open close unlink lseek _llseek chdir access rename mkdir rmdir readlink stat lstat fstat getcwd getdents64 newfstatat chmod fchmod truncate ftruncate dup dup2 dup3 fsync fdatasync pread64 pwrite64 symlink link")>0 then r=self~doorCall(what)
        otherwise r=self~libraryCall(what)
      end
    end
    when n=codes[3] | n=codes[4] then do
      self~set("EXIT",self~needed(regs[2],4,"the exit code")//256); r=0
    end
    otherwise call fault "NOT_MODELLED","the Linux system call number" n "is not modelled","Modelled:" codes[1] "read," codes[2] "write," codes[3] "exit" || copies("; with a door for files:" more,more\=="")"."
  end
  if r<0 then do; failed=.true; r=-r; end      /* the error number; the chip marks the failure */
  self~cpu~setRegister(regs[2],r)
