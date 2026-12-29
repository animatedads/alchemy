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
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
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
::method all
  expose fields
  use arg bits
  d=.directory~new
  do n over fields~allIndexes; d[n]=self~field(bits,n); end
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
::constant module_version "0.1-dev53"
::constant module_lastChanged "2026-12-29"
::attribute door                           /* the files of a host: .nil, or an object that answers open close read write seek remove (see the README, "A door for files") */
::attribute failed get                     /* the last call failed: its result is the error number, and the chip says so in its own way */
::method init                              /* regs: number, then three arguments; codes: read write exit exit_group; more: names and numbers of the calls that need a door */
  expose regs codes more door failed
  use arg name,regs,codes,input="",more=""
  self~init:super(name,x2d("7FFF0000"),x2d("7FFFF000"),input)
  door=.nil; failed=.false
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
    when "open" then return door~open(self~text(a1,"the path of open"),self~needed(regs[3],4,"the flags of open"),self~needed(regs[4],4,"the mode of open"))
    when "close" then return door~close(a1)
    when "unlink" then return door~remove(self~text(a1,"the path of unlink"))
    when "lseek" then do
      o=self~needed(regs[3],8,"the offset of lseek"); if o>=2**63 then o=o-2**64
      return door~seek(a1,o,self~needed(regs[4],4,"the origin of lseek"))
    end
    otherwise call fault "NOT_MODELLED","the system call" what
  end
::method prepare                           /* a linked program starts with no arguments: argc 0 on its stack */
  use arg program
  if \program~startsProcess then do; self~prepare:super(program); return; end
  self~memory~map(self~stackTop-self~stackSize,self~stackSize,"rw","the stack")
  self~memory~poke(self~stackTop-32,copies("00"x,32))
  self~cpu~reset(program~entry,self~stackTop-32,"")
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
      if fd=0 then do; d=self~take(self~needed(regs[4],4,"the byte count")); r=d~length; end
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
    when wordpos(n,more)>0 then r=self~doorCall(more~word(wordpos(n,more)-1))
    when n=codes[3] | n=codes[4] then do
      self~set("EXIT",self~needed(regs[2],4,"the exit code")//256); r=0
    end
    otherwise call fault "NOT_MODELLED","the Linux system call number" n "is not modelled","Modelled:" codes[1] "read," codes[2] "write," codes[3] "exit" || copies("; with a door for files:" more,more\=="")"."
  end
  if r<0 then do; failed=.true; r=-r; end      /* the error number; the chip marks the failure */
  self~cpu~setRegister(regs[2],r)
