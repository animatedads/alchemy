/* AsmAssembler.cls - the chip-independent half of the assembler.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 *
 * Passes are repeated until no instruction changes its length.  A CPU's syntax class supplies
 * the line syntax, the operand syntax and encode(); this file has labels, expressions, data
 * directives, sections, the line map and the refusals. */
::requires "AsmMachineCore.cls"
::options digits 45

::class AsmSegment public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute base
::attribute size
::attribute perm
::attribute name
::attribute data
::attribute known                          /* "1" for each byte that has a value, "0" for reserved */
::attribute space                          /* which memory, on a chip that has several */
::method init
  expose base size perm name data known space
  use arg base,size,perm,name,data,known,space=""

::class AsmProgram public
::constant module_version "0.1-dev56"
::constant module_lastChanged "2026-12-29"
::attribute segments
::attribute entry
::attribute entryName
::attribute symbols                        /* labels only: name -> address */
::attribute spaces                         /* name -> the memory it is in, on a chip that has several */
::attribute source                         /* array of lines */
::attribute listing                        /* array of AsmLine that produced bytes */
::attribute notes
::attribute chip                           /* "" when an assembler made it */
::attribute functions                      /* of a linked file: array of (name, address, size) */
::attribute startsProcess                  /* begins as the system starts it, not as a function */
::attribute headers                        /* of a linked file whose program headers are loaded with it: (address, size of one, count); else .nil.  A C library reads them at its start */
::attribute outside                        /* names of programs that the source calls and does not have: a host can have them (IBM Machine Interface) */
::method init
  expose segments entry entryName symbols source listing notes byAddress sorted spaces chip functions startsProcess outside
  outside=.array~new
  chip=""; functions=.array~new; startsProcess=.false; self~headers=.nil
  spaces=.directory~new
  segments=.array~new; symbols=.directory~new; source=.array~new; listing=.array~new
  notes=.array~new; byAddress=.directory~new; sorted=.nil; entry=0; entryName=""
::method mark
  expose byAddress
  use arg address,line
  byAddress[address]=line
::method lineAt
  expose byAddress
  use arg address
  l=byAddress[address]
  if l==.nil then return 0
  return l
::method addressOfLine
  expose listing
  use arg n
  do l over listing
    if l~number=n then if l~isCode then return l~address
  end
  return .nil
::method sourceLine
  expose source
  use arg n
  if n<1 then return ""
  if source[n]==.nil then return ""
  return source[n]~strip
::method nameOf                            /* nearest label at or before an address, in its segment */
  expose symbols segments spaces
  use arg address,space=""
  if space\=="" then do name over symbols~allIndexes
    if symbols[name]=address then if spaces[name]==space then return name
  end
  seg=.nil
  do s over segments
    if s~space\==space then iterate
    if address>=s~base then if address<=s~base+s~size then seg=s
  end
  if seg==.nil then return ""
  best=""; at=-1
  do name over symbols~allIndexes
    v=symbols[name]
    if space\=="" then if spaces[name]\==space then iterate
    if v>address | v<seg~base then iterate
    if v>at | (v=at & name<best) then do; at=v; best=name; end
  end
  if at<0 then return ""
  if at=address then return best
  return best"+"address-at

::class AsmLine public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute number get
::attribute text get
::attribute label
::attribute mnemonic
::attribute rest
::attribute address
::attribute length
::attribute bytes
::attribute isCode
::attribute group                          /* "name/perm" of the segment it belongs to */
::attribute space                          /* which memory */
::method init
  expose number text label mnemonic rest address length bytes isCode group space
  use arg number,text
  space=""
  label=""; mnemonic=""; rest=""; address=0; length=0; bytes=""; isCode=.false; group=""

/* Expressions.  "?" means "not known yet", possible in every pass but the last. */
::class AsmExpression public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute usesLabel get
::method init
  expose assembler syntax usesLabel
  use arg assembler,syntax
  usesLabel=.false
::method value
  expose text p assembler syntax usesLabel
  use arg text
  p=1; usesLabel=.false
  v=self~level(1)
  self~skip
  if p<=text~length then call fault "BAD_EXPRESSION","does not understand" "'"text~substr(p)"'" "in" "'"text~strip"'"
  return v
::method skip private
  expose text p
  n=text~verify(" "||"09"x,"N",p)
  if n=0 then p=text~length+1
  else p=n
::method level private                     /* precedence climbing: | ^ & shift +- times */
  expose text p
  use arg n
  if n>6 then return self~unary
  a=self~level(n+1)
  do forever
    self~skip
    o=self~operatorAt(n)
    if o=="" then return a
    p=p+o~length
    b=self~level(n+1)
    a=self~apply(o,a,b)
  end
::method operatorAt private
  expose text p
  use arg n
  t=text~substr(p,2)
  c=t~left(1)
  select
    when n=1 then if c="|" then return c
    when n=2 then if c="^" then return c
    when n=3 then if c="&" then return c
    when n=4 then if t="<<" | t=">>" then return t
    when n=5 then if c="+" | c="-" then return c
    when n=6 then if c="*" | c="/" | c="%" then return c
    otherwise nop
  end
  return ""
::method apply private
  use arg o,a,b
  if a=="?" | b=="?" then return "?"
  select
    when o="+" then return a+b
    when o="-" then return a-b
    when o="*" then return a*b
    when o="/" then do
      if b=0 then call fault "BAD_EXPRESSION","divides by zero in a constant"
      return a%b
    end
    when o="%" then do
      if b=0 then call fault "BAD_EXPRESSION","divides by zero in a constant"
      return a//b
    end
    when o="<<" then return a*2**b
    when o=">>" then return a%2**b
    otherwise
      x=wrap(a,8); y=wrap(b,8)
      if o="&" then v=band(x,y,8)
      else if o="|" then v=bor(x,y,8)
      else v=bxor(x,y,8)
      if a<0 | b<0 then return signed(v,8)
      return v
  end
::method unary private
  expose text p usesLabel assembler syntax
  self~skip
  if p>text~length then call fault "BAD_EXPRESSION","an expression ends too early:" "'"text~strip"'"
  c=text~subchar(p)
  select
    when c="-" then do; p=p+1; return self~apply("-",0,self~unary); end
    when c="+" then do; p=p+1; return self~unary; end
    when c="~" then do; p=p+1; return self~apply("-",-1,self~unary); end
    when c="(" then do
      p=p+1
      v=self~level(1)
      self~skip
      if text~substr(p,1)\=")" then call fault "BAD_EXPRESSION","a ) is missing in" "'"text~strip"'"
      p=p+1
      return v
    end
    when c="'" | c='"' then do
      e=text~pos(c,p+1)
      if e=0 then call fault "BAD_EXPRESSION","a quote is not closed in" "'"text~strip"'"
      s=text~substr(p+1,e-p-1)
      p=e+1
      if s=="" | s~length>8 then call fault "BAD_EXPRESSION","a character constant has 1 to 8 characters"
      return syntax~characters(s)
    end
    otherwise nop
  end
  t=syntax~hereToken
  if c==t then do                         /* the address of this line, unless it starts a number */
    follows=text~substr(p+1,1)
    if t="." then free=(follows=="" | \follows~datatype("S"))       /* .L5 is a label, . alone is here */
    else free=(t="*" | \follows~datatype("X") | follows=" ")
    if free then do
      p=p+1; usesLabel=.true
      if c=follows then do; p=p+1; return assembler~sectionBase; end
      return assembler~here
    end
  end
  e=text~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.$%@?","N",p+1)
  if e=0 then e=text~length+1
  w=text~substr(p,e-p)
  n=syntax~number(w)
  if n\=="" then do; p=e; return n; end
  if \w~left(1)~datatype("M") then if pos(w~left(1),"_.?")=0 then call fault "BAD_EXPRESSION","does not understand" "'"text~substr(p)"'"
  if syntax~isRegister(w) then call fault "BAD_OPERAND","the register" w "cannot be part of this expression"
  p=e
  if assembler~isLabel(w) then usesLabel=.true
  return assembler~symbol(w)

/* What a chip's syntax class adds: parseLine, encode, directive, layout, and the small questions. */
::class AsmAssembler public
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute here get
::attribute sectionBase get
::attribute final get
::attribute instructionSet get
::attribute expression get
::attribute program get
::method init
  expose instructionSet expression symbols
  use arg instructionSet
  expression=.AsmExpression~new(self,self)
  symbols=.directory~new
::method hereToken abstract
::method number abstract                   /* text -> integer or "" */
::method isRegister abstract
::method characters abstract               /* a character constant as a number */
::method parseLine abstract                /* AsmLine: fills label, mnemonic, rest */
::method encode abstract                   /* AsmLine -> bytes */
::method isDirective abstract
::method directive abstract                /* AsmLine -> bytes, or a number of bytes to reserve */
::method startPass abstract
::method build abstract                    /* AsmProgram gets its segments */
::method isLabel
  expose labels
  use arg name
  return labels~hasIndex(self~fullName(name))
::method fullName
  expose scope
  use arg name
  if name~left(1)="." then return scope||name
  return name
::method hasSymbol
  expose symbols
  use arg name
  return symbols~hasIndex(self~fullName(name))
::method spaceOf                           /* the memory a label is in */
  use arg name
  return ""
::method symbol
  expose symbols final pass
  use arg name
  n=self~fullName(name)
  v=symbols[n]
  if v\==.nil then return v
  if \final then return "?"
  h=""
  do s over symbols~allIndexes
    if s~caselessEquals(n) then h="There is a label" s": upper and lower case are different."
  end
  call fault "UNDEFINED_LABEL","the label" name "is not defined anywhere",h
::method define
  expose symbols labels defined lineNow
  use arg name,value,isLabel=.true,again=.false
  n=self~fullName(name)
  if defined[n]\==.nil then if \again then call fault "LABEL_TWICE","the label" name "is already defined on line" defined[n]
  defined[n]=lineNow~number
  symbols[n]=value
  if isLabel then labels[n]=value
::method moveTo
  expose here
  use arg here
::method section                           /* start or continue a section */
  expose here sectionBase
  use arg base,here
  sectionBase=base
::method floor                             /* an instruction never shrinks between passes */
  expose lineNow
  return lineNow~length
::method note
  expose program lineNow final
  use arg code,message
  if \final then return
  f=.AsmFault~new(code,message)
  f~line=lineNow~number
  program~notes~append(f)
::method assemble                          /* source text or array -> AsmProgram, or a fault */
  expose symbols labels defined scope here final pass lineNow program sectionBase
  use arg text
  if text~isA(.array) then lines=text
  else lines=text~changestr("0D"x,"")~makearray
  symbols=.directory~new; labels=.directory~new; final=.false; lineNow=.AsmLine~new(0,"")
  program=.AsmProgram~new; program~source=lines
  work=.array~new
  signal on syntax name refused
  do i=1 to lines~items
    lineNow=.AsmLine~new(i,lines[i]~translate(" ","09"x))
    self~parseLine(lineNow)
    if lineNow~label\=="" | lineNow~mnemonic\=="" then work~append(lineNow)
  end
  do pass=1
    changed=.false
    defined=.directory~new; scope=""; here=0; sectionBase=0
    self~startPass
    do lineNow over work
      was=.nil
      if lineNow~label\=="" then do
        if lineNow~label~left(1)\="." then if self~definesLabel(lineNow) then scope=lineNow~label
        was=symbols[self~fullName(lineNow~label)]
        if self~definesLabel(lineNow) then self~define(lineNow~label,here)
      end
      start=here
      if lineNow~mnemonic=="" then b=""
      else if self~isDirective(lineNow~mnemonic) then b=self~directive(lineNow)
      else do
        lineNow~isCode=.true
        b=self~encode(lineNow)
      end
      if here\=start then start=here       /* org, align or a new section moved us */
      lineNow~address=start
      if lineNow~label\=="" then if was\==symbols[self~fullName(lineNow~label)] then changed=.true
      if b~isA(.AsmReserve) then n=b~count
      else n=b~length
      if n\=lineNow~length then do; changed=.true; lineNow~length=n; end
      lineNow~bytes=b
      here=start+n
    end
    if final then leave
    if \changed then final=.true
    if pass>60 then call fault "NO_FIXED_LAYOUT","the instruction lengths never settle","This is a defect of oorexx_asm_machine. Please report it with the program."
  end
  do l over work
    if l~length>0 then program~listing~append(l)
    if l~isCode then program~mark(l~address,l~number)
  end
  do n over labels~allIndexes
    program~symbols[n]=labels[n]; program~spaces[n]=self~spaceOf(n)
  end
  self~build(program)
  return program
refused:
  f=faultFrom(condition("O"))
  if f~line=0 then f~line=lineNow~number
  f~source=lineNow~text~strip
  raise syntax 93.900 array(f)
::method layoutSegments                    /* lines in address order, joined while group and address agree */
  use arg program,zeroReserved=.false
  sorted=.array~new
  do l over program~listing
    sorted~append(.AsmPlace~new(l))
  end
  sorted~stableSort
  seg=.nil; key=""; data=.nil; known=.nil
  now=""
  do p over sorted
    l=p~line
    if seg\==.nil then if l~space\==now then do
      self~closeSegment(program,seg,data,known)
      seg=.nil
    end
    now=l~space
    if seg\==.nil then if l~address<seg~base+data~length then do
      f=.AsmFault~new("OVERLAP","this line lands on address 0x"d2x(l~address)", which another line already fills")
      f~line=l~number
      raise syntax 93.900 array(f)
    end
    if seg\==.nil then if key\==l~group | l~address\=seg~base+data~length then do
      self~closeSegment(program,seg,data,known)
      seg=.nil
    end
    if seg==.nil then do
      key=l~group
      parse var key name "/" perm
      seg=.AsmSegment~new(l~address,0,perm,name,"","",l~space)
      data=.mutablebuffer~new; known=.mutablebuffer~new
    end
    if l~bytes~isA(.AsmReserve) then do
      data~append(copies("00"x,l~length))
      if zeroReserved then known~append(copies("1",l~length))
      else known~append(copies("0",l~length))
    end
    else do
      data~append(l~bytes)
      known~append(copies("1",l~length))
    end
  end
  if seg\==.nil then self~closeSegment(program,seg,data,known)
::method closeSegment private
  use arg program,seg,data,known
  seg~data=data~string; seg~known=known~string; seg~size=data~length
  program~segments~append(seg)
::method definesLabel                      /* equ and set give their label a value themselves */
  use arg l
  return .true
::method splitOperands                     /* at commas outside quotes, () and [] */
  use arg text
  out=.array~new
  depth=0; q=""; from=1
  do i=1 to text~length
    c=text~subchar(i)
    if q\=="" then do
      if c==q then q=""
      iterate
    end
    select
      when c="'" | c='"' then q=c
      when c="(" | c="[" then depth=depth+1
      when c=")" | c="]" then depth=depth-1
      when c="," & depth=0 then do
        out~append(text~substr(from,i-from)~strip)
        from=i+1
      end
      otherwise nop
    end
  end
  if q\=="" then call fault "BAD_OPERAND","a quote is not closed"
  if depth\=0 then call fault "BAD_OPERAND","brackets do not match in" "'"text~strip"'"
  if text~strip\=="" then out~append(text~substr(from)~strip)
  return out
::method unknownMnemonic
  expose instructionSet
  use arg m
  why=instructionSet~refusal(m)
  if why\==.nil then call fault "NOT_ON_THIS_CHIP",m why
  call fault "UNKNOWN_INSTRUCTION",m "is not an instruction of the" instructionSet~title,instructionSet~suggest(m)

::class AsmReserve public                  /* bytes that exist but have no value yet */
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute count get
::method init
  expose count
  use arg count

::class AsmPlace private inherit Comparable
::constant module_version "0.1-dev4"
::constant module_lastChanged "2026-12-24"
::attribute line get
::method init
  expose line
  use arg line
::method compareTo
  expose line
  use arg other
  if line~space\==other~line~space then return line~space~compareTo(other~line~space)
  return sign(line~address-other~line~address)
