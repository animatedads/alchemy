/* CilCpu.cls - the Common Intermediate Language as a chip of oorexx_asm_machine.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * The .NET flavour.  It is an AsmCpu and runs on the AsmMachine of oorexx_asm_machine as every other chip does: the core
 * knows no chip.  The published instruction set isa/cil.isa is the authority for the opcodes and the operands; this class
 * decodes from it.  What an instruction does is here, after ECMA-335, 6th edition, Partition III.
 *
 * State (all of it changed through set(), so all of it on the tape):
 *   PC          the address of the next instruction
 *   SP          how many values the evaluation stack of the running method has
 *   ES          the evaluation stack: its top CilCell, or not there when it is empty
 *   FRAME       the CilFrame of the running method
 *   SERIAL      the number the last frame got
 *   LIVE.f      1 while frame f exists
 *   A.f.n       argument n of frame f      L.f.n   local variable n of frame f
 *   PREFIX      the prefixes that wait for the instruction they belong to
 *   RESULT      what the first method returned
 *   INIT.class  1 when the initializer (.cctor) of a class has been started (dev4)
 *   PENDING     a call of a method of another assembly that waits for ToString of one of its arguments (dev4)
 *   UNWIND      an exception on its way to the handler that takes it: the exception, the frame, the clause (dev5)
 *   SEARCH      an exception whose filter is being asked (dev5)
 *   FIN         the finally blocks that are running, and why: on the way to a handler, or on the way out by leave (dev5)
 *   HANDLING    the catch handlers that are running, with their exceptions, for rethrow (dev5)
 *   TMP.n       a struct that newobj made and its constructor fills (dev6); TEMPS is the number of the last one
 *   DCALL       a call of a delegate that has more than one method: which of them has been called (dev15)
 * The managed heap is a module of its own (CilHeap.cls).  The CPU hands the tape to it.
 *
 * What is published and not modelled is refused by name (NOT_MODELLED), never guessed.  A value that the standard leaves
 * unspecified is what the .NET runtime does there (dev8; see CilProgram~castRule and op_shift).  An exception of the CLI that no handler takes ends the run (UNHANDLED_EXCEPTION).
 */
::requires "CilRegex.cls"
::requires "CilShape.cls"
::requires "CilBig.cls"
::requires "CilThreads.cls"
::requires "CilBlocks.cls"
::requires "CilGenerics.cls"
::requires "CilCore.cls"
::requires "CilHeap.cls"
::requires "CilDecimal.cls"
::requires "InstructionSet.cls"
::options digits 45

::class CilInstruction public subclass AsmInstruction
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute handler                        /* the method of the CPU that does it */
::attribute p1
::attribute p2
::attribute operand                        /* a number; the targets of a switch as an array */
::attribute operandKind
::attribute summary

/* What ends an instruction when an exception it threw has found its handler: not a fault, the run goes on there (dev5). */
::class CilThrown public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"

::class CilCpu public subclass AsmCpu
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute heap get
::attribute program get
::attribute frameLimit                     /* more frames than this is System.StackOverflowException */
::method init
  expose heap program frameLimit table plans now
  use arg set
  self~init:super("cil",set,32)
  heap=.CilHeap~new; program=.nil; frameLimit=10000; now=.nil
  self~checkAbi=.false
  table=.directory~new; plans=.directory~new
  do p over set~instructions
    f=p~forms[1]
    parse value f~encoding with code ":" .
    table[code~space(0)]=.array~of(p,f~operandText)
    plans[p~mnemonic]=self~plan(p~mnemonic)
  end
/* The heap is a module that the machine does not know.  Its changes go on the same tape. */
::method "event="
  expose heap
  use arg e
  self~"event=":super(e)
  heap~event=e
::method registerNames
  return .array~of("PC","SP")
::method registerSize
  use arg name
  if name=="PC" then return 8
  return 4
::method stackPointer
  return "SP"
::method parseRegister
  return .nil
::method resultValue
  v=self~at("RESULT")
  if v==.nil then return ""
  return v~v
::method placeName
  expose program
  use arg space,address
  if program==.nil then return ""
  m=program~methodAt(address)
  if m==.nil then return ""
  return m~name"+"address-m~address

/* ---------- the program is bound, the first method is entered ---------- */
::method bind
  expose program
  use arg program
  do m over program~methodList
    if m~job==.nil & m~code==.nil then self~boundsOf(m)
  end
/* What the second assembly asks of the chip (dev24).  Own<T>: has the object a GetHashCode that is code?  Number<T>: a number that
   is equal for equal things, and never shown. */
::method kernel private
  expose program heap
  use arg m,args
  numeric digits 20
  v=args[1]; type=""; if m~types\==.nil then type=m~types[1]
  select case m~name~substr(17)~word(1)~translate(" ","<")~word(1)      /* dev31 */
    when "Windows" then return .CilValue~new("I4",self~environment~system=="windows")      /* dev32 */
    when "Folder" then do
      if self~environment~folder==.nil then call fault "NOT_MODELLED","a path that depends on the current folder","The host has named none (CilConsole~folder)."
      return .CilValue~new("O",heap~newString(self~environment~folder))
    end
    when "Print" then do
      text=""; if v~v\=0 then text=heap~object(v~v)~text
      if args[2]~v=0 then self~environment~print(text); else self~environment~printError(text)
      return .CilValue~new("I4",0)
    end
    when "Say" then do                         /* dev34 */
      heap~setField(v~v,"System.Exception::_message",args[2]); return .CilValue~new("I4",0)
    end
    when "RegexMake" then do                   /* dev36: "!" offset TAB text, or the numbers and the names of the groups */
      r=.CilRegex~made(heap~object(v~v)~text,args[2]~v,program~runtime)
      if r~fault\=="" then t="!"r~fault; else t=r~numbers~toString("L",",")"09"x||r~names~toString("L",",")
      return .CilValue~new("O",heap~newString(t))
    end
    when "RegexRun" then do                    /* pattern, options, text, place, length of the match before, milliseconds -> int[]: for each group how many captures, and where */
      r=.CilRegex~made(heap~object(v~v)~text,args[2]~v,program~runtime)~match(.CilLetters~wide(heap~object(args[3]~v)~text),args[4]~v,args[5]~v,args[6]~v*1000)
      if r==.nil then return .CilValue~new("O",0)
      if r=="late" then return .CilValue~new("O",heap~newArray("int32",0))
      l=.array~new; do g over r; l~append(g~items); do c over g; l~append(c[1]); l~append(c[2]); end; end
      a=heap~newArray("int32",l~items); do k=1 to l~items; heap~setElement(a,k-1,.CilValue~new("I4",l[k])); end
      return .CilValue~new("O",a)
    end
    when "JsonBind","JsonField","JsonPut" then return .CilShape~new(self)~access(m~name~substr(17)~translate(" ","<")~word(1),type,args)      /* dev37 */
    when "JsonRead","JsonFault","JsonPlace","JsonText","JsonHalf","JsonQuote","JsonName","JsonDate","JsonKey","JsonShape","JsonMembers","JsonMaker","JsonHelper","JsonIs","JsonMark","JsonBase" then return .CilShape~new(self)~serve(m~name~substr(17),args)
    when "Big" then do                         /* dev34 */
      t=.array~new; do one over args; t~append(heap~object(one~v)~text); end
      return .CilValue~new("O",heap~newString(.CilBig~serve(self~environment,t[1],t[2],t[3],t[4])))
    end
    when "BigText" then do
      e=self~environment; e~fresh; if args[3]~v\=0 then e~under(.CilOutsideMethod~new("System.Decimal::ToString",.true,"string",.array~of("string","class System.IFormatProvider"),""),args[3])
      t=.CilBig~serve(e,"text",heap~object(args[1]~v)~text,heap~object(args[2]~v)~text,args[4]~v)
      e~fresh; return .CilValue~new("O",heap~newString(t))
    end
    when "Chars" then return .CilBlocks~new(self)~chars(v)
    when "Item" then return .CilBlocks~new(self)~item(v,args[2],program~storageOf(type))
    when "Resize" then return .CilBlocks~new(self)~resize(v,args[2],program~storageOf(type))
    otherwise nop
  end
  if m~name~pos("::Format0<")>0 then self~environment~fresh
  if m~name~pos("::Format0<")>0 then return self~environment~serve(.CilOutsideMethod~new("System.String::Format",.false,"string",.array~of("class System.IFormatProvider","string","object[]"),"System.String::Format"),args)
  if m~name~right(10)=="::DateText" | m~name~right(10)=="::DateRead" then do      /* for DateTimeOffset (dev27) */
    self~environment~fresh
    return self~environment~serve(.CilOutsideMethod~new("System.DateTime"m~name~right(10),.false,"string",m~argTypes,m~name),args)
  end
  if m~name~pos("::Formats<")>0 then return .CilValue~new("I4",self~formats(v)\==.nil)
  if m~name~pos("::Concat0<")>0 then return self~environment~serve(.CilOutsideMethod~new("System.String::Concat",.false,"string",.array~of("object[]"),"System.String::Concat"),args)
  if m~name~pos("::Speaks<")>0 then do
    own=(v~kind=="O" | v~kind=="S"); if own then own=(self~ownMethod(v,"ToString()")\==.nil)
    return .CilValue~new("I4",own)
  end
  n=self~nullableOf(v)
  if n\==.nil then do; if m~name~pos("::Own<")>0 then return .CilValue~new("I4",0); if \n[1] then return .CilValue~new("I4",0); v=n[2]; end
  if m~name~pos("::Own<")>0 then do
    own=(v~kind=="O" | v~kind=="S"); if own then own=(self~ownMethod(v,"GetHashCode()")\==.nil)
    return .CilValue~new("I4",own)
  end
  if v~kind=="O" then do
    if v~v=0 then return .CilValue~new("I4",0)
    if heap~object(v~v)~type~left(4)\=="box " then return self~hashOf(v)
    v=heap~boxed(v~v)
  end
  if wordpos(v~kind,"I4 I8 I")>0 then return .CilValue~new("I4",signed(wrap(v~v,4),4))
  if v~isFloat then return .CilValue~new("I4",0)      /* 0.0 equals -0.0 */
  if v~kind=="S" then if \cilBaseStruct(v~v~typeName) then call fault "NOT_MODELLED","a key that is a" v~v~typeName", a struct without a GetHashCode of its own","Give the struct Equals and GetHashCode."
  return .CilValue~new("I4",0)
/* An operator of BigInteger, Int128 or UInt128 whose body is the chip (dev34): the digits are in the field d. */
::method wide private
  expose heap
  use arg m,given
  t=m~owner; key=t"::d"; digit=.array~new
  do v over given
    x=cilStore(v,"valuetype" t); if x==.nil then self~badTypes("of" m~signature", and the stack has" v~kindName)
    f=x~v~field(key); if f==.nil then digit~append("0"); else if f~v=0 then digit~append("0"); else digit~append(heap~object(f~v)~text)
  end
  op=m~name~substr(m~name~lastPos("::op_")+5); cut=""
  if t=="System.Int128" then cut="S"; if t=="System.UInt128" then cut="U"
  if op~left(7)=="Checked" then do; op=op~substr(8); cut=cut~lower; end
  n=wordpos(op,"Equality Inequality LessThan LessThanOrEqual GreaterThan GreaterThanOrEqual")
  if n>0 then do
    s=.CilBig~serve(self~environment,"cmp",digit[1],digit[2],"")
    return .CilValue~new("I4",word((s=0) (s\=0) (s<0) (s<=0) (s>0) (s>=0),n))
  end
  n=wordpos(op,"Addition Subtraction Multiply BitwiseAnd BitwiseOr ExclusiveOr OnesComplement UnaryNegation")
  if n=0 then call fault "INTERNAL_ERROR","no operator" m~signature
  if digit~items=1 then digit~append("")
  r=.CilBig~serve(self~environment,word("add sub mul and or xor not neg",n),digit[1],digit[2],cut)
  if r=="!" then self~throw("System.OverflowException",op "of" digit[1] digit[2])
  d=.directory~new; d[key]=.CilValue~new("O",heap~newString(r))
  return .CilValue~new("S",.CilStruct~new(t,d))
/* GetHashCode of a text, and of an object of no GetHashCode of its own.  .NET has another number for a text in every run, so
   no program can count on one: here it is the same for equal texts, and the same in every run (dev33). */
::method hashOf
  expose heap
  use arg v
  numeric digits 20
  ob=heap~object(v~v)
  select                                       /* equal things have equal numbers: two delegates may be equal, and two objects for one culture */
    when ob~type=="string" then t=ob~text
    when heap~at("DG."v~v)\==.nil then do
      t=""; do one over heap~at("DG."v~v); do part over one~section(1,2); if part~isA(.CilValue) then part=part~v; t=t part~string; end; end
    end
    when ob~type=="class System.Globalization.CultureInfo" then t=heap~at("CUL."v~v)~string
    otherwise return .CilValue~new("I4",v~v)     /* which object it is */
  end
  return .CilValue~new("I4",(t~length*7919+c2d(t~left(3,"0"x))+c2d(t~right(3,"0"x)~reverse))//2147483647)
/* String.Format and AppendFormat with an object of the program that has to be asked for its text: the second assembly
   does it, which calls back (dev26).  -> .true: it was entered. */
::method formatsBack
  expose program heap
  use arg i,o,args
  builder=(o~name~right(14)=="::AppendFormat"); k=1; if builder then k=2
  first=k-builder; provider=.CilValue~new("O",0)
  if o~paramTypes[1]=="class System.IFormatProvider" then do; provider=args[k]; k=k+1; end
  format=args[k]; k=k+1
  array=(o~paramTypes~lastItem=="object[]"); values=.array~new
  if array then do
    if args~lastItem~v=0 then return .false
    do n=0 to heap~object(args~lastItem~v)~length-1; values~append(heap~element(args~lastItem~v,n)); end
  end
  else do n=k to args~items; values~append(args[n]); end
  back=.false
  do v over values
    if v~kind\=="O" then return .false
    if self~formats(v)\==.nil then back=.true
    else if builder then if self~ownMethod(v,"ToString()")\==.nil then back=.true
  end
  if \back then return .false
  if array then a=args~lastItem~v
  else do
    a=heap~newArray("object",values~items)
    do n=1 to values~items; heap~setElement(a,n-1,values[n]); end
  end
  given=.array~of(provider,format,.CilValue~new("O",a)); what="Format(class System.IFormatProvider,string,object[])"
  if builder then do; given~insert(args[1],.nil); what="AppendFormat(class System.Text.StringBuilder,class System.IFormatProvider,string,object[])"; end
  self~enterWith(i,program~generics~helper("Alchemy.StringMore",what),given)
  return .true
/* The ToString(format, provider) of an object of the program that is an IFormattable, or .nil (dev26) */
::method formats
  expose program heap
  use arg v
  if v~kind\=="O" & v~kind\=="S" then return .nil
  return self~implementationOn(v,"System.IFormattable","ToString(string,class System.IFormatProvider)")
::method boundsOf private
  use arg m
  b=.directory~new; a=m~address
  do while a<m~address+m~codeSize
    b[a]=1
    a=a+self~decode(a)~length
  end
  m~boundaries=b
/* The bytes of code at an address: the memory has them; those of a copy of a generic method are its own (dev23). */
::method codeAt private
  expose program
  use arg a,n
  if program\==.nil then do
    m=program~methodAt(a)
    if m\==.nil then if m~code\==.nil then return m~code~substr(a-m~address+1,min(n,m~address+m~codeSize-a))
  end
  return self~memory~fetchCode(a,n)
::method reset
  expose program
  use arg entry,stackTop,returnAddress
  self~clearRegisters
  m=program~methodAt(entry)
  if m==.nil then call fault "NO_ENTRY_POINT","the program does not begin in a method","Give one method .entrypoint."
  self~set("SERIAL",1); self~set("LIVE.1",1)
  self~set("FRAME",.CilFrame~new(.nil,m,1,returnAddress,.nil,0,m~line,1))
  do n=1 to m~argTypes~items                    /* what a host gives: the arguments of the program as string[], else nothing */
    z=cilZero(m~argTypes[n])
    if m~argTypes[n]=="string[]" then if self~environment~hasMethod("ARGUMENTS") then z=self~argumentArray(self~environment~arguments)
    if z==.nil then call fault "NOT_MODELLED","an argument of type" self~typeText(m~argTypes[n]) "for the method the program begins with",self~modelledTypes
    self~set("A.1."n-1,z)
  end
  self~enterLocals(m,1)
  self~setRegister("PC",entry); self~setRegister("SP",0)
  /* II.10.5.3: a class without beforefieldinit is initialized before its first method runs */
  c=program~classes[m~owner]
  if c\==.nil then if \c~beforeFieldInit then self~initClass(.nil,m~owner,entry)
::method argumentArray                     /* the texts a program is started with -> a string[] in the heap (dev3) */
  expose heap
  use arg texts
  a=heap~newArray("string",texts~items)
  do k=1 to texts~items
    heap~setElement(a,k-1,.CilValue~new("O",heap~newString(texts[k])))
  end
  return .CilValue~new("O",a)
::method enterLocals
  use arg m,f
  if \m~initLocals then return
  do n=1 to m~localTypes~items
    if m~localTypes[n]~right(1)=="&" then iterate        /* a ref local has no zero that C# can read (dev23) */
    z=cilZero(m~localTypes[n])
    if z==.nil then call fault "NOT_MODELLED","a local variable of type" self~typeText(m~localTypes[n]) "in" m~name,self~modelledTypes
    self~set("L."f"."n-1,z)
  end
::method typeText
  use arg t
  if t~left(1)=="?" then return t~substr(2)
  return t
::method modelledTypes
  return "Modelled: bool, char, int8 to int64 and their unsigned forms, native int, string, object, and arrays of these."

/* ---------- decode: from the bytes in memory, by the published set ---------- */
::method decode
  expose table plans program
  use arg a
  if program\==.nil then if program~methodAt(a)==.nil then do
    f=self~at("FRAME")
    if f\==.nil then if a=f~method~address+f~method~codeSize then self~fellOff(f~method)
    call fault "EXECUTE_DATA","runs at" self~machine~where(a)", which is in no method"
  end
  b=self~codeAt(a,2)
  key=b~left(1)~c2x; n=1
  if key=="FE" then do
    if b~length<2 then call fault "TRUNCATED_INSTRUCTION","the opcode FE at the end of the code has no second byte"
    key="FE"||b~substr(2,1)~c2x; n=2
  end
  e=table[key]
  if e==.nil then call fault "ILLEGAL_INSTRUCTION","there is no CIL instruction with the opcode" key,"The published set is ECMA-335 Partition III: rexx cil.rex isa"
  p=e[1]; kind=e[2]
  i=.CilInstruction~new(a)
  i~mnemonic=p~mnemonic; i~form=p~forms[1]; i~summary=p~summary; i~operandKind=kind; i~operand=""
  size=self~operandBytes(kind)
  if kind=="switch" then do
    h=self~codeAt(a,n+4)
    if h~length<n+4 then call fault "TRUNCATED_INSTRUCTION",p~mnemonic "has no count of targets"
    size=4+4*c2d(h~substr(n+1,4)~reverse)
  end
  raw=self~codeAt(a,n+size)
  if raw~length<n+size then call fault "TRUNCATED_INSTRUCTION",p~mnemonic "needs" size "byte(s) of operand, and the code ends before them"
  i~length=n+size; i~bytes=raw
  o=raw~substr(n+1)
  select
    when size=0 then nop
    when kind=="switch" then do
      t=.array~new
      do k=1 to (size-4)%4
        t~append(signed(c2d(o~substr(4*k+1,4)~reverse),4))
      end
      i~operand=t
    end
    when kind=="num:uint8" | kind=="num:uint16" then i~operand=c2d(o~reverse)
    when kind~pos("float")>0 then i~operand=o
    when kind~pos(":")>0 then i~operand=signed(c2d(o~reverse),size)
    otherwise i~operand=c2d(o~reverse)               /* a metadata token */
  end
  plan=plans[p~mnemonic]
  i~handler=plan[1]; i~p1=plan[2]; i~p2=plan[3]; i~op=plan[1]
  i~text=self~textOf(i)
  if program\==.nil then do
    m=program~methodAt(a)
    if a+i~length>m~address+m~codeSize then call fault "TRUNCATED_INSTRUCTION",p~mnemonic "at the end of" m~name "runs past the end of the method"
  end
  return i
::method fellOff
  use arg m
  call fault "FELL_OFF_METHOD","runs past the last instruction of" m~name,"A method ends with ret, a branch or throw (III.1.7.1)."
::method operandBytes
  use arg kind
  select
    when kind=="" then return 0
    when kind=="num:uint8" | kind=="num:int8" | kind=="target:int8" then return 1
    when kind=="num:uint16" then return 2
    when kind=="num:int64" | kind=="num:float64" then return 8
    otherwise return 4
  end
::method textOf                            /* the instruction as ilasm writes it, as far as the bytes say */
  expose program
  use arg i
  o=i~operand; k=i~operandKind
  select
    when k=="" then return i~mnemonic
    when k=="switch" then do
      t=""
      do d over o; t=t", IL_"d2x(i~address+i~length+d-self~methodBase(i~address),4); end
      return i~mnemonic "("t~substr(3)")"
    end
    when k~left(6)=="target" then return i~mnemonic "IL_"d2x(i~address+i~length+o-self~methodBase(i~address),4)
    when k~pos("float")>0 then return i~mnemonic "("o~c2x")"
    when k~pos(":")>0 then return i~mnemonic o
    otherwise nop
  end
  if program\==.nil then do
    if k=="string" then if program~strings[o]\==.nil then return i~mnemonic '"'program~strings[o]'"'
    if k=="method" then do
      if program~methods[o]\==.nil then return i~mnemonic program~methods[o]~signature
      if program~outsideMethods[o]\==.nil then return i~mnemonic program~outsideMethods[o]~signature
    end
    if k=="type" then if program~types[o]\==.nil then return i~mnemonic self~typeText(program~types[o])
    if k=="field" then if program~fields[o]\==.nil then return i~mnemonic program~fields[o]
  end
  return i~mnemonic "0x"d2x(o,8)
::method methodBase
  expose program
  use arg a
  if program==.nil then return 0
  m=program~methodAt(a)
  if m==.nil then return 0
  return m~address
/* What each published instruction is done by: the method, and up to two things it is told. */
::method plan
  use arg m
  parse var m family "." rest
  select
    when m=="nop" then return .array~of("OP_NOP","","")
    when m=="break" then return .array~of("OP_BREAK","","")
    when family=="ldarg" then return .array~of("OP_LDARG",self~shortNumber(rest),"")
    when family=="starg" then return .array~of("OP_STARG","","")
    when family=="ldarga" then return .array~of("OP_LDARGA","","")
    when family=="ldloc" then return .array~of("OP_LDLOC",self~shortNumber(rest),"")
    when family=="stloc" then return .array~of("OP_STLOC",self~shortNumber(rest),"")
    when family=="ldloca" then return .array~of("OP_LDLOCA","","")
    when m=="ldnull" then return .array~of("OP_LDNULL","","")
    when m=="ldc.i4.m1" then return .array~of("OP_LDC","I4",-1)
    when m=="ldc.i4" | m=="ldc.i4.s" then return .array~of("OP_LDC","I4","")
    when m~left(7)=="ldc.i4." then return .array~of("OP_LDC","I4",m~substr(8))
    when m=="ldc.i8" then return .array~of("OP_LDC","I8","")
    when m=="ldc.r4" then return .array~of("OP_LDCR",4,"")
    when m=="ldc.r8" then return .array~of("OP_LDCR",8,"")
    when m=="dup" then return .array~of("OP_DUP","","")
    when m=="pop" then return .array~of("OP_POP","","")
    when m=="call" then return .array~of("OP_CALL","","")
    when m=="callvirt" then return .array~of("OP_CALLVIRT","","")
    when m=="ret" then return .array~of("OP_RET","","")
    when family=="br" then return .array~of("OP_BR","","")
    when family=="brfalse" then return .array~of("OP_BRIF",.false,"")
    when family=="brtrue" then return .array~of("OP_BRIF",.true,"")
    when wordpos(family,"beq bge bgt ble blt bne")>0 then return .array~of("OP_BRCMP",family~substr(2)~upper,rest~left(2)=="un")
    when m=="switch" then return .array~of("OP_SWITCH","","")
    when m=="ldind.ref" then return .array~of("OP_LDIND","ref","")
    when family=="ldind" then return .array~of("OP_LDIND",self~indirectType(rest),"")
    when m=="stind.ref" then return .array~of("OP_STIND","ref","")
    when family=="stind" then return .array~of("OP_STIND",self~indirectType(rest),"")
    when wordpos(m,"add sub mul div rem and or xor")>0 then return .array~of("OP_BINARY",m~upper,"")
    when m=="div.un" | m=="rem.un" then return .array~of("OP_BINARY",family~upper"_UN","")
    when m=="shl" | m=="shr" then return .array~of("OP_SHIFT",m~upper,"")
    when m=="shr.un" then return .array~of("OP_SHIFT","SHR_UN","")
    when m=="neg" then return .array~of("OP_NEG","","")
    when m=="not" then return .array~of("OP_NOT","","")
    when m=="conv.r4" then return .array~of("OP_CONVR",4,.false)
    when m=="conv.r8" then return .array~of("OP_CONVR",8,.false)
    when m=="conv.r.un" then return .array~of("OP_CONVR",8,.true)
    when m=="ckfinite" then return .array~of("OP_CKFINITE","","")
    when m~left(9)=="conv.ovf." then do
      parse var m . "." . "." target "." un
      if un=="un" then return .array~of("OP_CONV",target~upper,"OVF_UN")
      return .array~of("OP_CONV",target~upper,"OVF")
    end
    when family=="conv" then return .array~of("OP_CONV",rest~upper,"")
    when wordpos(family,"add sub mul")>0 then return .array~of("OP_CHECKED",family~upper,rest=="ovf.un")
    when wordpos(m,"ceq cgt clt")>0 then return .array~of("OP_COMPARE",m~substr(2)~upper,.false)
    when m=="cgt.un" | m=="clt.un" then return .array~of("OP_COMPARE",family~substr(2)~upper,.true)
    when m=="ldstr" then return .array~of("OP_LDSTR","","")
    when m=="localloc" then return .array~of("OP_LOCALLOC","","")      /* dev31 */
    when m=="cpblk" then return .array~of("OP_CPBLK","","")
    when m=="initblk" then return .array~of("OP_INITBLK","","")
    when m=="sizeof" then return .array~of("OP_SIZEOF","","")
    when m=="initobj" then return .array~of("OP_INITOBJ","","")
    when m=="ldobj" then return .array~of("OP_LDOBJ","","")
    when m=="stobj" then return .array~of("OP_STOBJ","","")
    when m=="cpobj" then return .array~of("OP_CPOBJ","","")
    when m=="throw" then return .array~of("OP_THROW","","")
    when m=="rethrow" then return .array~of("OP_RETHROW","","")
    when m=="leave" | m=="leave.s" then return .array~of("OP_LEAVE","","")
    when m=="endfinally" then return .array~of("OP_ENDFINALLY","","")
    when m=="endfilter" then return .array~of("OP_ENDFILTER","","")
    when m=="newobj" then return .array~of("OP_NEWOBJ","","")
    when m=="ldftn" | m=="ldvirtftn" then return .array~of("OP_LDFTN",m=="ldvirtftn","")
    when m=="ldfld" | m=="ldflda" then return .array~of("OP_LDFLD",m=="ldflda","")
    when m=="stfld" then return .array~of("OP_STFLD","","")
    when m=="ldsfld" | m=="ldsflda" then return .array~of("OP_LDSFLD",m=="ldsflda","")
    when m=="stsfld" then return .array~of("OP_STSFLD","","")
    when m=="isinst" then return .array~of("OP_ISINST",.false,"")
    when m=="castclass" then return .array~of("OP_ISINST",.true,"")
    when m=="box" then return .array~of("OP_BOX","","")
    when m=="unbox" then return .array~of("OP_UNBOX","","")
    when m=="unbox.any" then return .array~of("OP_UNBOX_ANY","","")
    when m=="ldtoken" then return .array~of("OP_LDTOKEN","","")
    when m=="newarr" then return .array~of("OP_NEWARR","","")
    when m=="ldlen" then return .array~of("OP_LDLEN","","")
    when m=="ldelema" then return .array~of("OP_LDELEMA","","")
    when m=="ldelem" then return .array~of("OP_LDELEM","token","")
    when m=="ldelem.ref" then return .array~of("OP_LDELEM","ref","")
    when family=="ldelem" then return .array~of("OP_LDELEM",self~indirectType(rest),"")
    when m=="stelem" then return .array~of("OP_STELEM","token","")
    when m=="stelem.ref" then return .array~of("OP_STELEM","ref","")
    when family=="stelem" then return .array~of("OP_STELEM",self~indirectType(rest),"")
    when m~right(1)=="." then return .array~of("OP_PREFIX","","")
    otherwise return .array~of("OP_NOT_MODELLED","","")
  end
::method shortNumber
  use arg rest
  if rest~datatype("W") then return rest
  return ""
::method indirectType                      /* i1 u2 i -> the type that is read or written */
  use arg t
  select
    when t=="i1" then return "int8"
    when t=="u1" then return "uint8"
    when t=="i2" then return "int16"
    when t=="u2" then return "uint16"
    when t=="i4" then return "int32"
    when t=="u4" then return "uint32"
    when t=="i8" then return "int64"
    when t=="r4" then return "float32"
    when t=="r8" then return "float64"
    otherwise return "native int"
  end

/* ---------- execute ---------- */
::method execute
  expose now
  use arg i
  now=i
  signal on syntax name stopped
  f=self~at("FRAME")
  if \f~method~contains(i~address) then self~fellOff(f~method)      /* the next method lies behind this one */
  waiting=self~at("PREFIX")
  if waiting\==.nil then if i~handler\=="OP_PREFIX" then self~checkPrefixes(waiting,i)
  self~set("PC",i~address+i~length)
  self~sendWith(i~handler,.array~of(i))
  if waiting\==.nil then if i~handler\=="OP_PREFIX" then self~set("PREFIX",.nil)      /* the prefixes have done their work */
  return
stopped:                                       /* an exception found its handler: the instruction ends here, the run goes on */
  co=condition("O"); a=co~additional
  if a~isA(.array) then if a~items>0 then if a[1]~isA(.CilThrown) then do
    if self~at("PREFIX")\==.nil then self~set("PREFIX",.nil)
    return
  end
  raise propagate
/* III.2: which instruction a prefix may stand before. */
::method checkPrefixes
  use arg waiting,i
  parse value i~mnemonic with family "." .
  do w over waiting~makearray(" ")
    select
      when w=="constrained." then ok="callvirt call"
      when w=="no." then ok="castclass unbox ldelema stelem ldelem ldfld stfld callvirt ldvirtftn"
      when w=="readonly." then ok="ldelema"
      when w=="tail." then ok="call calli callvirt"
      when w=="unaligned." then ok="ldind stind ldfld stfld ldobj stobj initblk cpblk"
      otherwise ok="ldind stind ldfld stfld ldobj stobj initblk cpblk ldsfld stsfld"
    end
    if wordpos(family,ok)=0 then call fault "BAD_PREFIX","the prefix" w "stands before" i~mnemonic", which it cannot change","It may stand before:" ok~space(1)~changestr(" ",", ")"."
  end
::method op_prefix
  use arg i
  w=self~at("PREFIX")
  if w==.nil then w=i~mnemonic
  else do
    if wordpos(i~mnemonic,w)>0 then call fault "BAD_PREFIX","the prefix" i~mnemonic "stands twice before one instruction"
    w=w i~mnemonic
  end
  self~set("PREFIX",w)
  if i~mnemonic=="constrained." then self~set("CONSTRAINED",self~program~types[i~operand])      /* the type it names (dev7) */
::method op_not_modelled
  use arg i
  call fault "NOT_MODELLED",i~mnemonic "("i~summary") is in the published set and is not modelled in this release","Modelled: rexx cil.rex modelled"
/* ---------- floating point (dev7) ---------- */
::method op_ldcr                           /* ldc.r4, ldc.r8: the bytes of the operand are the float, the lowest first */
  use arg i
  self~push(.CilValue~new("R"i~p1,i~operand~reverse~c2x~x2d))
/* add sub mul div rem of two floats (III.1.5, table 2).  Two float32 give a float32, as on the .NET runtime;
   a float32 that meets a float64 is widened first, which loses nothing. */
::method floatBinary
  use arg i,a,b
  if \a~isFloat | \b~isFloat then self~badTypes("takes" a~kindName "and" b~kindName": a float meets only a float","conv.r8 makes a float of an integer.")
  if wordpos(i~p1,"ADD SUB MUL DIV REM")=0 then self~badTypes("takes two floats:" i~mnemonic "is for integers")
  n=max(a~floatBytes,b~floatBytes)
  x=.CilFloat~convert(a~v,a~floatBytes,n); y=.CilFloat~convert(b~v,b~floatBytes,n)
  self~push(.CilValue~new("R"n,.CilFloat~binary(i~p1,x,y,n)))
/* The relation of two floats (III.1.5, table 4).  With a NaN they are unordered: then every relation is false, and
   every .un form is true (cgt.un, clt.un, bne.un, bge.un, bgt.un, ble.un, blt.un). */
::method floatRelated
  use arg a,b,relation,unordered
  if \a~isFloat | \b~isFloat then self~badTypes("compares" a~kindName "with" b~kindName": a float meets only a float")
  n=max(a~floatBytes,b~floatBytes)
  c=.CilFloat~compare(.CilFloat~convert(a~v,a~floatBytes,n),.CilFloat~convert(b~v,b~floatBytes,n),n)
  if c=2 then return unordered
  select
    when relation=="EQ" then return c=0
    when relation=="NE" then return c\=0
    when relation=="GE" then return c>=0
    when relation=="GT" then return c>0
    when relation=="LE" then return c<=0
    otherwise return c<0
  end
/* conv.<integer> of a float (III.3.27): toward zero.  conv.ovf.<integer> throws System.OverflowException when the whole
   number does not fit, also for NaN.  Without .ovf the standard leaves the result open, and the .NET runtime that the
   program is run as lays it down: CilProgram~castRule (dev8; before that it was refused). */
::method floatToInteger
  expose program
  use arg i,v
  target=i~p1
  size=target~substr(2); if size=="" then size=8
  unsigned=(target~left(1)=="U")
  if unsigned then do; low=0; high=256**size-1; end
  else do; low=-(256**size)%2; high=(256**size)%2-1; end
  w=cilFloatWhole(v~v,v~floatBytes)
  fits=(w\=="")
  if fits then fits=(w>=low & w<=high)
  if \fits then do
    if i~p2\=="" then self~throw("System.OverflowException",cilFloatText(v~v,v~floatBytes) "does not fit in" i~mnemonic~substr(10))
    x=cilFloatParts(v~v,v~floatBytes)
    if w=="" then if x[1]=="I" then do          /* an infinity is beyond every whole number */
      w=2**200; if x[2] then w=-w
    end
    w=self~castOutside(program~castRule,size,unsigned,w,low,high)
  end
  select
    when size=8 then do
      kind="I8"; if target=="I" | target=="U" then kind="I"
      self~push(.CilValue~new(kind,signed(wrap(w,8),8)))
    end
    when size=4 | \unsigned then self~push(.CilValue~new("I4",signed(wrap(w,size),size)))
    otherwise self~push(.CilValue~new("I4",wrap(w,size)))
  end
/* The whole number w (or "" for NaN) does not fit an integer of size bytes: what the runtime of this rule gives. */
::method castOutside
  use arg rule,size,unsigned,w,low,high
  if rule=="ALL" | (rule=="WIDE" & size>=4) then do
    if w=="" then return 0
    return max(low,min(high,w))
  end
  if rule=="WIDE" then do                      /* a small type: the int that stops at its ends, then its low bytes */
    if w=="" then return 0
    return max(-2147483648,min(2147483647,w))
  end
  /* X64 */
  small=-2147483648; wide=-9223372036854775808
  asInt=small; if w\=="" then if w>=small & w<=2147483647 then asInt=w
  asLong=wide; if w\=="" then if w>=wide & w<=9223372036854775807 then asLong=w
  select
    when size<4 then return asInt              /* the caller keeps the low bytes */
    when size=4 & \unsigned then return asInt
    when size=4 then return asLong             /* uint: the low half of the long */
    when \unsigned then return asLong
    otherwise                                  /* ulong */
      if w\=="" then if w<9223372036854775808 then return asLong
      t=wide
      if w\=="" then if w-9223372036854775808<=9223372036854775807 then t=w-9223372036854775808
      return t+9223372036854775808
  end
::method op_convr                          /* conv.r4, conv.r8, conv.r.un (III.3.27, III.3.28) */
  use arg i
  v=self~pop
  n=i~p1
  if v~isFloat then do
    self~push(.CilValue~new("R"n,.CilFloat~convert(v~v,v~floatBytes,n))); return
  end
  if \v~isInteger then self~badTypes("converts" v~kindName)
  x=v~v
  if i~p2 then x=wrap(x,v~bytes)               /* conv.r.un reads the integer without a sign */
  self~push(.CilValue~new("R"n,cilFloatFromInteger(x,n)))
/* ckfinite (III.3.19).  The standard names ArithmeticException; the .NET runtime throws System.OverflowException, which
   is one, and the chip throws what the runtime throws (tests/exceptions.txt, held against the runtime). */
::method op_ckfinite
  use arg i
  v=self~pop
  if \v~isFloat then self~badTypes("needs a float, and the stack has" v~kindName)
  kind=cilFloatParts(v~v,v~floatBytes)[1]
  if kind=="N" | kind=="I" then self~throw("System.OverflowException",cilFloatText(v~v,v~floatBytes) "is not a finite number")
  self~push(v)

/* ---------- the evaluation stack ---------- */
::method push
  expose now
  use arg value
  d=self~at("SP"); m=self~at("FRAME")~method
  if d>=m~maxStack then call fault "STACK_OVERFLOW",now~mnemonic "puts value" d+1 "on the evaluation stack, and" m~name "says .maxstack" m~maxStack,"ECMA-335 III.1.7.4: the stack may never be deeper than the method says."
  self~set("ES",.CilCell~new(value,self~at("ES"))); self~set("SP",d+1)
::method pop
  expose now
  c=self~at("ES")
  if c==.nil then call fault "STACK_UNDERFLOW",now~mnemonic "needs a value, and the evaluation stack of" self~at("FRAME")~method~name "is empty"
  self~set("ES",c~below); self~set("SP",self~at("SP")-1)
  if c~value~kind=="T" then return self~at(c~value~v)      /* a struct its constructor has filled: now it is a value */
  return c~value
::method stackValues                       /* for a person and for tests: the values, the top first */
  a=.array~new; c=self~at("ES")
  do while c\==.nil
    a~append(c~value); c=c~below
  end
  return a
::method frames                            /* the running methods, the newest first */
  a=.array~new; f=self~at("FRAME")
  do while f\==.nil
    a~append(f); f=f~parent
  end
  return a
::method local                             /* local variable n of the running method, or .nil */
  use arg n
  return self~at("L."self~at("FRAME")~number"."n)
::method argument
  use arg n
  return self~at("A."self~at("FRAME")~number"."n)
/* An exception that the chip or the surroundings throw (I.12.4.2): an object of that class is made and thrown.
   why says it for a person; text is what the .NET runtime gives it as its Message when that is not the text of the class. */
::attribute catching                       /* .true while an Async method of the surroundings is done */
::attribute caught
::method throw
  expose now heap
  use arg name,why,text=""
  if name=="System.StackOverflowException" then call fault "UNHANDLED_EXCEPTION",now~mnemonic "throws" name":" why,"No handler can take this one: the runtime ends the process."
  n=heap~newObject(name)
  if text\=="" then heap~setField(n,"System.Exception::_message",.CilValue~new("O",heap~newString(text)))
  self~raise(.CilValue~new("O",n),why)
/* An exception object is thrown from the instruction that is running. */
::method raise
  expose now caught
  use arg e,why=""
  if self~catching==.true then do                /* the surroundings make a failed task of it (dev22) */
    caught=e
    raise syntax 93.900 array(.CilThrown~new)
  end
  f=self~at("FRAME")
  if self~search(e,f,now~address,1,f,now~address)=="NONE" then self~unhandled(e,why)
  raise syntax 93.900 array(.CilThrown~new)
::method unhandled
  expose now heap
  use arg e,why=""
  hint="No handler in the methods that are running takes it."
  if why\=="" then hint=why"." hint
  call fault "UNHANDLED_EXCEPTION",now~mnemonic "throws" cilRuntimeName(heap~object(e~v)~type)":" self~exceptionMessage(e~v),hint
/* The Message of an exception object: what it was given, else the text of its class or of the class it comes from. */
::method exceptionMessage
  expose heap program
  use arg n
  v=heap~field(n,"System.Exception::_message","string")
  if v~v\=0 then return heap~object(v~v)~text
  name=heap~object(n)~type~substr(7); first=name
  do while name\==""
    d=cilDefaultMessage(name,program~runtime)
    if d\=="" then return d
    if name=="System.Reflection.TargetException" then leave      /* it has none, and not that of its parent (dev33) */
    c=program~classes[name]
    if c\==.nil then name=c~parent; else name=cilBaseParent(name)
  end
  return "Exception of type '"first"' was thrown."
/* The first pass (I.12.4.2.5): from the frame that threw upward, the first clause that protects the place and takes
   the exception.  A filter is asked by running it.  -> NONE, FOUND (the way to the handler has begun), FILTER. */
::method search
  use arg e,f,pc,k0,throwFrame,throwPc
  do while f\==.nil
    cl=f~method~clauses
    do k=k0 to cl~items
      c=cl[k]
      if \c~protects(pc) then iterate
      if c~kind=="catch" then if self~isType(e~v,c~type) then do
        self~unwindTo(e,f,k,throwFrame,throwPc)
        return "FOUND"
      end
      if c~kind=="filter" then do
        self~set("SEARCH",.array~of(e,f,k,pc,throwFrame,throwPc))
        self~set("FRAME",f); self~set("ES",.CilCell~new(e,.nil)); self~set("SP",1); self~set("PC",c~filterStart)
        return "FILTER"
      end
    end
    /* out of the initializer of a class, or of a constructor that Activator.CreateInstance runs, no exception goes as it is:
       the runtime takes it there and throws one of its own, with this one in it (dev26) */
    if f~method~name~right(8)=="::.cctor" | self~at("MADE."f~number)\==.nil then do
      self~unwindTo(e,f,cl~items+1,throwFrame,throwPc)
      return "FOUND"
    end
    pc=f~callSite; f=f~parent; k0=1
  end
  return "NONE"
::method wrapped                           /* the frame f has been left by the exception e, which now goes on inside another */
  expose heap
  use arg f,e
  if f~method~name~right(8)=="::.cctor" then do
    owner=f~method~owner; s=.CilTypeNames~split(owner); short=owner; if s\==.nil then short=s[1]
    short=short~substr(short~lastPos("/")+1)     /* a class inside another: its own name only */
    name="System.TypeInitializationException"; text="The type initializer for '"short"' threw an exception."
  end
  else do; name="System.Reflection.TargetInvocationException"; text=cilDefaultMessage(name); end
  n=.CilValue~new("O",heap~newObject(name))
  heap~setField(n~v,"System.Exception::_message",.CilValue~new("O",heap~newString(text)))
  heap~setField(n~v,"System.Exception::_inner",e)
  if name=="System.TypeInitializationException" then do; self~set("INIT."f~method~owner,n); self~initialized(f~method~owner); end      /* each later use gets the same one */
  p=f~parent
  if p\==.nil then if self~search(n,p,f~callSite,1,p,f~callSite)\=="NONE" then return
  self~unhandled(n)
/* The second pass: the finally and fault blocks between the throw and the handler run, the innermost first; the frames
   between are left; then the handler gets the exception. */
::method unwindTo
  use arg e,target,k,throwFrame,throwPc
  self~set("UNWIND",.array~of(e,target~number,k))
  self~set("FRAME",throwFrame)
  self~continueUnwind(throwPc,1)
::method continueUnwind
  use arg pc,k0
  u=self~at("UNWIND"); e=u[1]
  do forever
    f=self~at("FRAME"); cl=f~method~clauses
    last=cl~items; if f~number=u[2] then last=u[3]-1
    do k=k0 to last
      c=cl[k]
      if c~kind=="finally" | c~kind=="fault" then if c~protects(pc) then do
        self~pushRecord("FIN",.array~of("UNWIND",f~number,k,pc,0))
        self~set("ES",.nil); self~set("SP",0); self~set("PC",c~handlerStart)
        return
      end
    end
    if f~number=u[2] then if u[3]>cl~items then do      /* not to a handler: out of this frame (dev26) */
      self~dropFrame(f~number); self~set("UNWIND",.nil)
      self~release(f); self~set("FRAME",f~parent)
      self~wrapped(f,e); return
    end
    if f~number=u[2] then do
      c=cl[u[3]]
      self~dropInside(f,c)
      self~dropCalls(f~number)                 /* the stack of the frame is emptied: a call that waited in it is over (dev15) */
      self~pushRecord("HANDLING",.array~of("CATCH",f~number,c~handlerStart,c~handlerEnd,e))
      self~set("UNWIND",.nil)
      self~set("ES",.CilCell~new(e,.nil)); self~set("SP",1); self~set("PC",c~handlerStart)
      return
    end
    pc=f~callSite
    self~dropFrame(f~number)
    self~release(f); self~set("FRAME",f~parent)
    k0=1
  end
::method pushRecord                        /* the lists are state: a change makes a new list */
  use arg key,record
  a=self~at(key)
  if a==.nil then a=.array~new; else a=a~copy
  a~append(record)
  self~set(key,a)
::method topRecord
  use arg key
  a=self~at(key)
  if a==.nil then return .nil
  if a~items=0 then return .nil
  return a[a~items]
::method popRecord
  use arg key
  a=self~at(key)~copy
  a~remove(a~items)
  if a~items=0 then self~set(key,.nil); else self~set(key,a)
::method keepRecords                       /* the list without the records that are marked */
  use arg key,drop
  a=self~at(key)
  if a==.nil then return
  new=.array~new
  do k=1 to a~items
    if \drop~hasIndex(k) then new~append(a[k])
  end
  if new~items=a~items then return
  if new~items=0 then self~set(key,.nil); else self~set(key,new)
::method dropFrame                         /* a frame is left by an exception: what was running in it is over */
  use arg number
  do key over .array~of("FIN","HANDLING")
    a=self~at(key); drop=.directory~new
    if a\==.nil then do k=1 to a~items
      if a[k][2]=number then drop[k]=1
    end
    self~keepRecords(key,drop)
  end
  self~dropCalls(number)
::method dropCalls                         /* calls of this frame that wait for a method they started (PENDING, DCALL) */
  use arg number
  w=self~at("PENDING")
  do while w\==.nil
    if w[5]\=number then leave
    w=w[4]; self~set("PENDING",w)
  end
  w=self~at("DCALL")
  do while w\==.nil
    if w[5]\=number then leave
    w=w[7]; self~set("DCALL",w)
  end
::method dropInside                        /* a try block is left for its handler: the handlers that were running inside it are over */
  use arg f,c
  a=self~at("HANDLING"); drop=.directory~new
  if a\==.nil then do k=1 to a~items
    if a[k][2]=f~number then if c~protects(a[k][3]) then drop[k]=1
  end
  self~keepRecords("HANDLING",drop)
  a=self~at("FIN"); drop=.directory~new
  if a\==.nil then do k=1 to a~items
    if a[k][2]=f~number then if c~protects(f~method~clauses[a[k][3]]~handlerStart) then drop[k]=1
  end
  self~keepRecords("FIN",drop)
::method op_throw                          /* III.4.31 */
  use arg i
  e=self~pop
  if e~kind\=="O" then self~badTypes("needs an object, and the stack has" e~kindName)
  if e~v=0 then self~throw("System.NullReferenceException","throw of null")
  if \self~isType(e~v,"class System.Exception") then call fault "NOT_MODELLED","throw of" self~heap~describe(e~v)", which is no System.Exception","Objects of System.Exception and of the classes that come from it are thrown."
  self~raise(e)
::method op_rethrow                        /* III.4.24: in a catch handler, the exception it caught goes on */
  use arg i
  a=self~at("HANDLING"); f=self~at("FRAME"); e=.nil
  if a\==.nil then do k=a~items to 1 by -1
    r=a[k]
    if r[2]=f~number then if i~address>=r[3] then if i~address<r[4] then do; e=r[5]; leave; end
  end
  if e==.nil then call fault "BAD_RETHROW","rethrow outside a catch handler that is running","III.4.24: rethrow stands in a catch handler."
  self~raise(e)
::method op_leave                          /* III.3.46: out of a protected block or a handler; the finally blocks on the way run first */
  use arg i
  target=i~address+i~length+i~operand
  f=self~at("FRAME"); m=f~method
  if \m~boundaries~hasIndex(target) then call fault "BAD_BRANCH",i~mnemonic "has a target that is no instruction of" m~name":" self~machine~where(target)
  self~set("ES",.nil); self~set("SP",0)
  a=self~at("HANDLING"); drop=.directory~new       /* a catch handler that is left is over */
  if a\==.nil then do k=1 to a~items
    r=a[k]
    if r[2]=f~number then if i~address>=r[3] then if i~address<r[4] then if target<r[3] | target>=r[4] then drop[k]=1
  end
  self~keepRecords("HANDLING",drop)
  self~continueLeave(target,i~address,1)
::method continueLeave
  use arg target,pc,k0
  f=self~at("FRAME"); cl=f~method~clauses
  do k=k0 to cl~items
    c=cl[k]
    if c~kind=="finally" then if c~protects(pc) then if \c~protects(target) then do
      self~pushRecord("FIN",.array~of("LEAVE",f~number,k,pc,target))
      self~set("PC",c~handlerStart)
      return
    end
  end
  self~set("PC",target)
::method op_endfinally                     /* III.3.35: a finally or fault block is done; what made it run goes on */
  use arg i
  r=self~topRecord("FIN"); f=self~at("FRAME")
  if r\==.nil then if r[2]\=f~number then r=.nil
  if r==.nil then call fault "BAD_ENDFINALLY","endfinally in a block that no leave and no exception made run","A finally block is entered by leave or by an exception, never by a branch."
  self~popRecord("FIN")
  self~set("ES",.nil); self~set("SP",0)
  if r[1]=="UNWIND" then self~continueUnwind(r[4],r[3]+1)
  else self~continueLeave(r[5],r[4],r[3]+1)
::method op_endfilter                      /* III.3.34: the filter has answered: 1 takes the exception, 0 lets the search go on */
  use arg i
  v=self~pop
  s=self~at("SEARCH")
  if s==.nil then call fault "BAD_ENDFILTER","endfilter with no exception that is being looked at"
  self~set("SEARCH",.nil)
  if v~kind\=="I4" then self~badTypes("needs an int32, and the stack has" v~kindName)
  if v~v\=0 then do; self~unwindTo(s[1],s[2],s[3],s[5],s[6]); return; end
  if self~search(s[1],s[2],s[4],s[3]+1,s[5],s[6])=="NONE" then do
    self~set("FRAME",s[5])
    self~unhandled(s[1],"A filter said no")
  end
::method badTypes
  expose now
  use arg what
  call fault "BAD_STACK_TYPES",now~mnemonic what,"ECMA-335 III.1.5 says which types an instruction takes."

/* ---------- constants, arguments, local variables ---------- */
::method op_nop
  return
::method op_break
  use arg i
  self~machine~note("BREAK","break at" self~machine~where(i~address)": a debugger would stop here. The run goes on.")
::method op_ldnull
  self~push(.CilValue~new("O",0))
::method op_ldc
  use arg i
  v=i~p2
  if v=="" then v=i~operand
  self~push(.CilValue~new(i~p1,v))
::method op_dup
  v=self~pop
  self~push(v); self~push(v)
::method op_pop
  self~pop
::method slot                              /* the key, the type and the words for an argument or a local variable */
  use arg i,which
  f=self~at("FRAME"); m=f~method
  n=i~p1
  if n=="" then n=i~operand
  if which=="A" then do; types=m~argTypes; names=m~argNames; word="argument"; end
  else do; types=m~localTypes; names=m~localNames; word="local variable"; end
  if n>=types~items then call fault "BAD_VARIABLE_NUMBER",i~mnemonic "names" word n", and" m~name "has" types~items
  what=word n
  if names[n+1]\==.nil then if names[n+1]\=="" then what=what "("names[n+1]")"
  return .array~of(which"."f~number"."n,types[n+1],what "of" m~name,f~number)
::method loadSlot
  use arg i,which
  s=self~slot(i,which)
  v=self~at(s[1])
  if v==.nil then self~uninitialised(s[3],".locals init gives every local variable zero before the method runs.")
  self~push(v)
::method storeSlot
  use arg i,which
  s=self~slot(i,which)
  v=self~pop
  new=cilStore(v,s[2])
  if new==.nil then self~badTypes("stores" v~kindName "in" s[3]", which is" self~typeText(s[2]))
  self~set(s[1],new)
::method addressOfSlot
  use arg i,which
  s=self~slot(i,which)
  self~push(.CilValue~new("&",.CilPlace~new(self,s[1],s[2],s[3],s[4])))
::method op_ldarg
  use arg i
  self~loadSlot(i,"A")
::method op_starg
  use arg i
  self~storeSlot(i,"A")
::method op_ldarga
  use arg i
  self~addressOfSlot(i,"A")
::method op_ldloc
  use arg i
  self~loadSlot(i,"L")
::method op_stloc
  use arg i
  self~storeSlot(i,"L")
::method op_ldloca
  use arg i
  self~addressOfSlot(i,"L")

/* ---------- through a managed pointer ---------- */
::method placeOfPointer
  expose now
  use arg p
  if p~kind\=="&" then do
    if p~kind=="I" then call fault "NOT_MODELLED",now~mnemonic "through an unmanaged pointer ("p~kindName")","Managed pointers to arguments, local variables and array elements are modelled."
    self~badTypes("needs a pointer, and the stack has" p~kindName)
  end
  place=p~v
  if place~frame>0 then if self~at("LIVE."place~frame)==.nil then call fault "DANGLING_POINTER",now~mnemonic "goes through a pointer to" place~what", and that method has returned","A managed pointer to an argument or a local variable does not outlive its method."
  return place
::method op_ldind
  use arg i
  place=self~placeOfPointer(self~pop)
  if place~isA(.CilBytePlace) then do; self~push(.CilBlocks~new(self)~load(place,i~p1,i~mnemonic)); return; end      /* dev31 */
  v=self~placeGet(place)
  if i~p1=="ref" then do
    if \cilIsReference(place~type) then self~pointerType(i,place)
    self~push(v)
    return
  end
  if i~p1~left(5)=="float" then do             /* ldind.r4, ldind.r8 */
    if place~type\==i~p1 then self~pointerType(i,place)
    self~push(v); return
  end
  self~push(self~readAs(i,place,v))
/* What a place holds.  A place in the heap or in a struct that was never stored has the zero of its type. */
::method placeGet
  use arg place
  v=place~get
  if v==.nil then if place~frame=0 | place~parent\==.nil then v=cilZero(place~type)
  if v==.nil then if place~parent\==.nil & place~type~right(1)=="&" then return .CilValue~new("I",0)
  if v==.nil then self~uninitialised(place~what "(read through a pointer)")
  return v
::method readAs                            /* the bits of a place read as the type the instruction names */
  use arg i,place,v
  n=cilTypeBytes(i~p1)
  if cilTypeBytes(place~type)\=n then self~pointerType(i,place)
  if n=8 then do
    if (i~p1=="native int")\==(place~type~left(6)=="native") then self~pointerType(i,place)
    return v
  end
  raw=wrap(v~v,n)
  if n=4 | cilTypeSigned(i~p1) then return .CilValue~new("I4",signed(raw,n))
  return .CilValue~new("I4",raw)
::method pointerType
  use arg i,place
  call fault "BAD_POINTER_TYPE",i~mnemonic "goes through a pointer to" place~what", which is" self~typeText(place~type),"The instruction must name the size and the kind of what the pointer points to."
::method op_stind
  use arg i
  v=self~pop
  place=self~placeOfPointer(self~pop)
  if place~isA(.CilBytePlace) then do; .CilBlocks~new(self)~save(place,i~p1,v,i~mnemonic); return; end
  if i~p1=="ref" then do
    if \cilIsReference(place~type) then self~pointerType(i,place)
  end
  else if i~p1~left(5)=="float" then do
    if place~type\==i~p1 then self~pointerType(i,place)
  end
  else do
    if cilTypeBytes(place~type)\=cilTypeBytes(i~p1) then self~pointerType(i,place)
    if cilTypeBytes(i~p1)=8 then if (i~p1=="native int")\==(place~type~left(6)=="native") then self~pointerType(i,place)
  end
  new=cilStore(v,place~type)
  if new==.nil then self~badTypes("stores" v~kindName "in" place~what", which is" self~typeText(place~type))
  place~put(new)

/* ---------- branches ---------- */
::method jump
  use arg i,distance
  target=i~address+i~length+distance
  m=self~at("FRAME")~method
  if \m~boundaries~hasIndex(target) then do
    if \m~contains(target) then call fault "BAD_BRANCH",i~mnemonic "would leave" m~name": its target is" self~machine~where(target),"A branch stays in its method."
    call fault "BAD_BRANCH",i~mnemonic "would jump into the middle of an instruction, to" self~machine~where(target)
  end
  self~set("PC",target)
::method op_br
  use arg i
  self~jump(i,i~operand)
::method op_brif
  use arg i
  v=self~pop
  select
    when v~kind=="&" then true=.true
    when v~isFloat then self~badTypes("tests a float: brtrue and brfalse are for integers, object references and pointers","Compare it first: ldc.r8 0.0, then ceq or a branch that compares.")
    otherwise true=(v~v\=0)
  end
  if true==i~p1 then self~jump(i,i~operand)
::method op_brcmp
  use arg i
  b=self~pop; a=self~pop
  if self~related(a,b,i~p1,i~p2) then self~jump(i,i~operand)
::method op_compare
  use arg i
  b=self~pop; a=self~pop
  self~push(.CilValue~new("I4",self~related(a,b,i~p1,i~p2)))
/* III.1.5, table 4.  relation is EQ NE GE GT LE LT. */
::method related
  expose now
  use arg a,b,relation,unsigned
  if a~isFloat | b~isFloat then return self~floatRelated(a,b,relation,unsigned)
  if a~kind=="O" | b~kind=="O" then do
    if a~kind\==b~kind then self~badTypes("compares" a~kindName "with" b~kindName)
    if relation=="EQ" then return a~v=b~v
    if relation=="NE" then return a~v\=b~v
    if relation=="GT" then if unsigned then return a~v>b~v      /* cgt.un with null asks: is it not null? */
    self~badTypes("orders two object references: only equal, unequal and cgt.un are defined for them")
  end
  if a~kind=="&" & b~kind=="&" then if a~v~isA(.CilBytePlace) & b~v~isA(.CilBytePlace) then if a~v~block=b~v~block then do      /* dev31 */
    a=.CilValue~new("I",a~v~offset); b=.CilValue~new("I",b~v~offset)
  end
  if a~kind=="&" | b~kind=="&" then call fault "NOT_MODELLED",now~mnemonic "on managed pointers","Comparing integers and object references is modelled."
  n=self~commonBytes(a,b,"compares")
  x=a~v; y=b~v
  if unsigned then do; x=wrap(x,n); y=wrap(y,n); end
  select
    when relation=="EQ" then return x=y
    when relation=="NE" then return x\=y
    when relation=="GE" then return x>=y
    when relation=="GT" then return x>y
    when relation=="LE" then return x<=y
    otherwise return x<y
  end
::method commonBytes                       /* two integers that may meet (III.1.5, table 2) -> the bytes of the result */
  use arg a,b,verb
  if \a~isInteger | \b~isInteger then self~badTypes(verb a~kindName "and" b~kindName)
  ka=a~kind; kb=b~kind
  if ka==kb then return a~bytes
  if ka=="I8" | kb=="I8" then self~badTypes(verb a~kindName "and" b~kindName": int64 meets only int64","conv.i8 makes the other one int64.")
  return 8                                     /* int32 with native int */
::method commonKind
  use arg a,b
  if a~kind==b~kind then return a~kind
  return "I"
::method op_switch
  use arg i
  v=self~pop
  if v~kind\=="I4" then self~badTypes("needs an int32, and the stack has" v~kindName)
  n=wrap(v~v,4)
  if n<i~operand~items then self~jump(i,i~operand[n+1])

/* ---------- arithmetic on integers ---------- */
::method op_binary
  use arg i
  b=self~pop; a=self~pop
  if a~isFloat | b~isFloat then do; self~floatBinary(i,a,b); return; end
  if a~kind=="&" | b~kind=="&" then do; self~movedPointer(i,a,b); return; end
  n=self~commonBytes(a,b,"takes"); kind=self~commonKind(a,b)
  x=a~v; y=b~v; low=-(256**n)%2
  select
    when i~p1=="ADD" then r=x+y
    when i~p1=="SUB" then r=x-y
    when i~p1=="MUL" then r=x*y
    when i~p1=="DIV" | i~p1=="REM" then do
      if y=0 then self~throw("System.DivideByZeroException","division of" x "by zero")
      /* III.3.31 and III.3.55 name ArithmeticException.  The .NET runtime throws System.OverflowException, which is one;
         the chip throws what the runtime throws (tests/witness/real_dotnet.rex). */
      if x=low then if y=-1 then self~throw("System.OverflowException","the smallest" a~kindName "divided by -1 cannot be represented (III.3.31, III.3.55)")
      if i~p1=="DIV" then r=x%y; else r=x//y
    end
    when i~p1=="DIV_UN" | i~p1=="REM_UN" then do
      if y=0 then self~throw("System.DivideByZeroException","division of" wrap(x,n) "by zero")
      if i~p1=="DIV_UN" then r=wrap(x,n)%wrap(y,n); else r=wrap(x,n)//wrap(y,n)
    end
    when i~p1=="AND" then r=band(wrap(x,n),wrap(y,n),n)
    when i~p1=="OR" then r=bor(wrap(x,n),wrap(y,n),n)
    otherwise r=bxor(wrap(x,n),wrap(y,n),n)
  end
  self~push(.CilValue~new(kind,signed(wrap(r,n),n)))
::method movedPointer                      /* a pointer into a block, and a number of bytes (dev31) */
  use arg i,a,b
  if b~kind=="&" & a~kind\=="&" & i~p1=="ADD" then do; c=a; a=b; b=c; end
  if a~kind=="&" then if a~v~isA(.CilBytePlace) then do
    if b~isInteger & (i~p1=="ADD" | i~p1=="SUB") then do
      by=b~v; if i~p1=="SUB" then by=-by
      self~push(.CilValue~new("&",a~v~moved(by))); return
    end
    if b~kind=="&" & i~p1=="SUB" then if b~v~isA(.CilBytePlace) then if a~v~block=b~v~block then do; self~push(.CilValue~new("I",a~v~offset-b~v~offset)); return; end
  end
  call fault "NOT_MODELLED",i~mnemonic "with a managed pointer","Arithmetic on integers and floats is modelled, and on a pointer into a block of localloc."
::method op_checked                        /* add.ovf sub.ovf mul.ovf and their unsigned forms */
  use arg i
  b=self~pop; a=self~pop
  if a~kind=="&" | b~kind=="&" then call fault "NOT_MODELLED",i~mnemonic "with a managed pointer","Arithmetic on integers is modelled."
  n=self~commonBytes(a,b,"takes"); kind=self~commonKind(a,b)
  x=a~v; y=b~v
  if i~p2 then do; x=wrap(x,n); y=wrap(y,n); low=0; high=256**n-1; end
  else do; low=-(256**n)%2; high=(256**n)%2-1; end
  select
    when i~p1=="ADD" then r=x+y
    when i~p1=="SUB" then r=x-y
    otherwise r=x*y
  end
  if r<low | r>high then self~throw("System.OverflowException",x i~mnemonic y "is" r", which" a~kindName "cannot hold")
  self~push(.CilValue~new(kind,signed(wrap(r,n),n)))
::method op_shift
  use arg i
  s=self~pop; v=self~pop
  if \v~isInteger then self~badTypes("shifts" v~kindName)
  if s~kind\=="I4" then if s~kind\=="I" then self~badTypes("shifts by" s~kindName": the amount is int32 or native int")
  n=v~bytes
  /* III.3.58 to III.3.60 leave a shift by the width of the value or more unspecified.  The .NET runtime takes the
     amount modulo the width (the processor does, and so does the compiler of the runtime when it folds constants):
     measured on .NET 8 to 11 with tests/answers.txt.  Before dev8 this was refused. */
  amount=s~v//(8*n); if amount<0 then amount=amount+8*n
  select
    when i~p1=="SHL" then r=v~v*2**amount
    when i~p1=="SHR_UN" then r=wrap(v~v,n)%2**amount
    when v~v>=0 then r=v~v%2**amount
    otherwise r=-((-v~v-1)%2**amount)-1
  end
  self~push(.CilValue~new(v~kind,signed(wrap(r,n),n)))
::method op_neg
  use arg i
  v=self~pop
  if v~isFloat then do                         /* the sign bit, also of a zero and of a NaN */
    h=2**(8*v~floatBytes-1)
    if v~v>=h then self~push(.CilValue~new(v~kind,v~v-h))
    else self~push(.CilValue~new(v~kind,v~v+h))
    return
  end
  if \v~isInteger then self~badTypes("negates" v~kindName)
  self~push(.CilValue~new(v~kind,signed(wrap(-v~v,v~bytes),v~bytes)))
::method op_not
  use arg i
  v=self~pop
  if \v~isInteger then self~badTypes("complements" v~kindName)
  self~push(.CilValue~new(v~kind,-v~v-1))
/* conv.<to> and conv.ovf.<to>[.un] (III.3.27 to III.3.30). */
::method op_conv
  use arg i
  v=self~pop
  if v~isFloat then do; self~floatToInteger(i,v); return; end
  if v~kind=="&" then if v~v~isA(.CilBytePlace) & (i~p1=="U" | i~p1=="I") & i~p2=="" then do; self~push(v); return; end      /* dev31 */
  if \v~isInteger then self~badTypes("converts" v~kindName)
  target=i~p1; n=v~bytes
  size=target~substr(2); if size=="" then size=8
  unsignedTarget=(target~left(1)=="U")
  x=v~v
  if i~p2=="OVF_UN" | (i~p2=="" & unsignedTarget & size>n) then x=wrap(x,n)      /* the source is read without a sign */
  if i~p2\=="" then do
    if unsignedTarget then do; low=0; high=256**size-1; end
    else do; low=-(256**size)%2; high=(256**size)%2-1; end
    if x<low | x>high then self~throw("System.OverflowException",x "does not fit in" i~mnemonic~substr(10))
  end
  raw=wrap(x,size)
  select
    when size=8 then do
      kind="I8"; if target=="I" | target=="U" then kind="I"
      self~push(.CilValue~new(kind,signed(raw,8)))
    end
    when size=4 | \unsignedTarget then self~push(.CilValue~new("I4",signed(raw,size)))
    otherwise self~push(.CilValue~new("I4",raw))
  end

/* ---------- calls ---------- */
::method op_call
  expose program
  use arg i
  m=program~methods[i~operand]
  w=self~at("PREFIX"); if w\==.nil then if wordpos("constrained.",w)>0 then do; self~staticVirtual(i,m); return; end      /* dev32 */
  if m==.nil then if self~spanOfBlock(i~operand,m,.true) then return      /* dev31 */
  if m\==.nil then do
    if m~hasThis then if m~shortSignature~left(6)==".ctor(" then if self~spanOfBlock(i~operand,m,.true) then return
    if m~static then if self~initForUse(i,m~owner) then return
    self~enter(i,m); return
  end
  self~callOutside(i,.false)
/* constrained. T call of a static method of an interface (III.2.1, and the augments to ECMA-335): a + b or X.Zero where X is a
   type parameter (dev32).  T is a type of the program: its own method.  A number: the class of guest/Numbers.cs for it.  Any other
   type of the base library: the static method of that name which the type has itself. */
::method staticVirtual
  expose program
  use arg i,m
  type=self~at("CONSTRAINED"); types=.nil; o=.nil
  if m\==.nil then do; face=m~owner; short=m~shortSignature; shown=m~signature; types=m~types; end
  else do
    o=program~outsideMethods[i~operand]
    if o==.nil then call fault "BAD_TOKEN","call names the token 0x"d2x(i~operand,8)", which is no method of this program"
    a=program~asked(o); face=a[1]; short=a[2]; shown=o~signature; types=o~methodTypes
  end
  name=.CilTypeNames~bare(type); target=.nil
  if program~classes[name]\==.nil then target=program~staticOf(name,face,short)
  if target==.nil then if m\==.nil then if \m~abstract then target=m      /* static virtual with a body in the interface */
  if target==.nil then do
    n=wordpos(type,"int32 uint32 int64 uint64 int16 uint16 uint8 int8 char float64 float32")
    home=""; if n>0 then home="Alchemy.Num"word("Int32 UInt32 Int64 UInt64 Int16 UInt16 Byte SByte Char Double Single",n)
    if name=="System.Decimal" then home="Alchemy.NumDecimal"
    parse var short member "("
    if home\=="" then target=program~generics~numberMember(home,member,o,types)
    else if o\==.nil & program~classes[name]==.nil then do
      if type=="string" & member=="Parse" then do; x=self~pop; v=self~pop; self~push(v); return; end      /* string is IParsable: itself */
      if type=="string" then name="System.String"
      out=.array~new; s=.CilTypeNames~split(o~name~left(o~name~lastPos("::")-1))[2]
      do t over o~paramTypes; out~append(.CilTypeNames~put(t,s)); end
      own=.CilOutsideMethod~new(name"::"member,.false,.CilTypeNames~put(o~returnType,s),out,name"::"member)
      args=.array~new(out~items); do k=out~items to 1 by -1; args[k]=self~pop; end
      self~push(self~environment~serve(own,args)); return
    end
  end
  if target==.nil then call fault "NOT_MODELLED","constrained." self~typeText(type) "call" shown,"A static method of an interface is found in a type of the program and for the numbers."
  if types\==.nil then if target~generic>0 & target~types==.nil then target=program~generics~method(target,program~classes[target~owner],types)      /* N.CreateChecked<int>(v) (dev34) */
  if program~classes[target~owner]\==.nil then if self~initForUse(i,target~owner) then return
  self~enter(i,target)
/* callvirt: the method of the object that is there when the program runs (III.4.2).  A method of another assembly is
   done by the surroundings.  After constrained. (III.2.1) the object is a pointer: to a reference, which is read; or to
   a struct, whose own method gets the pointer.  A struct in a box is asked through the box (dev6). */
::method op_callvirt
  expose program heap
  use arg i
  if self~isInvoke(i~operand) then do; self~invokeDelegate(i); return; end      /* dev15 */
  m=program~methods[i~operand]
  if m==.nil then do; self~callOutside(i,.true); return; end
  w=self~at("PREFIX"); constrained=.false
  if w\==.nil then constrained=(wordpos("constrained.",w)>0)
  if m~standIn then do; self~enter(i,m); return; end      /* (dev24) */
  if \m~hasThis then self~badTypes("of" m~signature", which is no instance method")
  n=m~argTypes~items
  args=.array~new(n)
  do k=n to 1 by -1; args[k]=self~pop; end
  this=args[1]
  if constrained then do
    if this~kind\=="&" then self~badTypes("after constrained. needs a pointer for" m~signature", and the stack has" this~kindName)
    place=self~placeOfPointer(this)
    if place~type~left(10)=="valuetype " then do
      base=place~type~substr(11)
      if program~classes[base]==.nil then parse var base base "<" .
      target=program~resolveVirtual(base,m)
      if target==.nil then call fault "NOT_MODELLED","constrained." base "callvirt" m~signature", which" base "does not have","A method with the name and the parameters is found in the struct."
      c=program~classes[target~owner]
      if c\==.nil then if c~isInterface then args[1]=self~boxOf("valuetype" base,self~placeGet(place))      /* a method the interface has itself gets a box (dev32) */
      self~enterWith(i,target,args)
      return
    end
    if \cilIsReference(place~type) then call fault "NOT_MODELLED","constrained. on a pointer to" self~typeText(place~type) "before callvirt" m~signature
    this=self~placeGet(place); args[1]=this
  end
  if this~kind\=="O" then self~badTypes("needs an object for" m~signature", and the stack has" this~kindName)
  if this~v=0 then self~throw("System.NullReferenceException","the object of" m~signature "is null")
  target=m; type=heap~object(this~v)~type
  if type~left(6)=="class " then target=program~resolveVirtual(type~substr(7),m)
  if type~left(14)=="box valuetype " then do; type=type~substr(9); target=program~resolveVirtual(type~substr(7),m); end
  if target==.nil then call fault "NOT_MODELLED","callvirt" m~signature "on an object of" type~substr(7)", which has no method of that name (an explicit implementation of an interface is not modelled)","A method with the name and the parameters of the interface is found."
  self~enterWith(i,target,args)
::method callOutside
  expose program
  use arg i,virtual
  o=program~outsideMethods[i~operand]
  if o==.nil then call fault "BAD_TOKEN",i~mnemonic "names the token 0x"d2x(i~operand,8)", which is no method of this program"
  self~noTail(i,"a method of another assembly")
  w=self~at("PREFIX"); constrained=.false
  if w\==.nil then constrained=(wordpos("constrained.",w)>0)
  if virtual then if \o~instance then self~badTypes("of" o~signature", which is no instance method")
  n=o~paramTypes~items; if o~instance then n=n+1
  waiting=self~at("PENDING"); frame=self~at("FRAME")~number
  if waiting\==.nil then if waiting[1]\=i~address | waiting[5]\=frame then waiting=.nil
  if waiting\==.nil then do                   /* this call waited for ToString of one argument: it is the text now */
    args=waiting[2]~copy; args[waiting[3]]=self~pop
    self~set("PENDING",waiting[4])             /* a call that waited outside this one waits again */
  end
  else do
    args=.array~new(n)
    do k=n to 1 by -1; args[k]=self~pop; end
  end
  if o~instance then if args[1]~kind=="&" then if args[1]~v~isA(.CilBytePlace) then do      /* p->ToString() of a number in a block (dev31) */
    type=self~at("CONSTRAINED"); if \constrained | type==.nil then do
      parse value o~name with "System." type "::"
      type=word("int8 uint8 int16 uint16 int32 uint32 int64 uint64 float32 float64 char bool ?",wordpos(type,"SByte Byte Int16 UInt16 Int32 UInt32 Int64 UInt64 Single Double Char Boolean" type))
    end
    args=args~copy; t=self~at("TEMPS"); if t==.nil then t=0
    t=t+1; self~set("TEMPS",t); self~set("TMP."t,.CilBlocks~new(self)~load(args[1]~v,type,i~mnemonic))
    args[1]=.CilValue~new("&",.CilPlace~new(self,"TMP."t,program~storageOf(type),"a copy of what the block has",0))
  end
  if virtual then do
    /* constrained. T callvirt (III.2.1): the object is a pointer to a value of type T; the surroundings read through it */
    if constrained then do
      if args[1]~kind\=="&" then if args[1]~kind\=="O" then self~badTypes("after constrained. needs a pointer or an object for" o~signature)
      named=self~at("CONSTRAINED")
      if args[1]~kind=="&" then if named\==.nil then if program~isEnum(named) then do
        /* an enum of the program: III.2.1 says the value is boxed and the method of the object is called (dev7) */
        args[1]=self~boxOf(named,self~placeGet(self~placeOfPointer(args[1])))
      end
      if args[1]~kind=="&" then if cilIsReference(args[1]~v~type) then args[1]=self~placeGet(self~placeOfPointer(args[1]))   /* a type parameter that is a class here (dev23) */
      if args[1]~kind=="&" then do
        /* a pointer to a struct of the program: its own method if it has one; else the value is boxed and the method of the object is asked */
        own=self~askedOf(args[1],o)
        if own\==.nil then do; self~enterWith(i,own,args); return; end
        /* of .NET 9 on this ref struct is IDisposable, and its Dispose does nothing; C# 12, which guest.dll is made with, cannot say so (dev31) */
        if o~name=="System.IDisposable::Dispose" then if args[1]~v~type~left(55)=="valuetype System.MemoryExtensions/SpanSplitEnumerator`1" then return
        if o~name~left(15)=="System.Object::" & named\==.nil then args[1]=self~boxOf(named,self~placeGet(self~placeOfPointer(args[1])))     /* T.ToString() where T is int32 (dev23) */
        else if o~name~left(17)\=="System.IComparabl" & o~name~left(17)\=="System.IEquatable" then if cilTypeBytes(args[1]~v~type)=0 then if args[1]~v~type~left(10)\=="valuetype " then call fault "NOT_MODELLED","constrained. on a pointer to" self~typeText(args[1]~v~type),"Pointers to integers, bool, char and structs are modelled."
      end
    end
    else if args[1]~kind\=="O" then self~badTypes("needs an object for" o~signature", and the stack has" args[1]~kindName)
    if args[1]~kind=="O" then if args[1]~v=0 then self~throw("System.NullReferenceException","the object of" o~signature "is null")
  end
  /* A method of System.Object on an object of a class of the program: the class may have its own (dev4). */
  if virtual | (o~instance & o~name~left(14)=="System.Array::") then do      /* C# calls a member of an array it has just made without virtual (dev32); and of an exception class, from dev5: get_Message of its own */
    own=self~askedOf(args[1],o)
    if own\==.nil then do; self~enterWith(i,own,args); return; end
  end
  if virtual then if o~name~left(26)=="System.Collections.Generic" then if wordpos(o~name~substr(28)~left(o~name~substr(28)~pos("`")),"IComparer` IEqualityComparer`")>0 then do      /* Comparer<T>.Default through its interface (dev24) */
    own=self~heap~object(args[1]~v)~type
    if own~left(35)=="class System.Collections.Generic.Co" | own~left(35)=="class System.Collections.Generic.Eq" then
      o=.CilOutsideMethod~new(own~substr(7)||o~name~substr(o~name~lastPos("::")),.true,o~returnType,o~paramTypes,o~text)
  end
  if self~compares(i,o,args) then return       /* what the comparers of the base library ask of the program (dev23) */
  if o~name~right(17)=="::AppendFormatted" then do      /* {x:F2} of a Nullable is that of its value, and nothing without one (dev25) */
    n=self~nullableOf(args[2])
    if n\==.nil then do
      types=.array~of(n[3]); args=args~copy; args[2]=n[2]
      if \n[1] then do; types=.array~of("object"); args[2]=.CilValue~new("O",0); end
      o=.CilOutsideMethod~new(o~name,.true,o~returnType,o~paramTypes,o~text); o~methodTypes=types
    end
  end
  if o~name=="System.String::Format" | o~name=="System.Text.StringBuilder::AppendFormat" then if self~formatsBack(i,o,args) then return
  if o~name~right(17)=="::AppendFormatted" then do      /* {x:F2} of an IFormattable of the program: its ToString(format, provider) (dev26) */
    own=self~formats(args[2])
    if own\==.nil then do
      null=.CilValue~new("O",0); format=null; provider=null
      if o~paramTypes~lastItem=="string" & args~items>2 then format=args~lastItem
      st=args[1]~v~get
      if st\==.nil then if st~v~field("provider")\==.nil then provider=st~v~field("provider")
      self~set("PENDING",.array~of(i~address,args,2,self~at("PENDING"),frame))
      self~enterWith(i,own,.array~of(args[2],format,provider),i~address,.true)
      return
    end
  end
  /* Where the surroundings make a text of an object, an object of the program is asked for its ToString first:
     the call waits, ToString runs as a method of the program, and the call is done again with the text. */
  parse value o~name with . "::" member
  first=1; if o~instance then first=2          /* not the StringBuilder itself (dev26) */
  if wordpos(o~name,"System.Console::WriteLine System.Console::Write System.String::Concat System.String::Format System.Text.StringBuilder::Append System.Text.StringBuilder::Insert System.Convert::ToString")>0 | member=="AppendFormatted" then do k=first to args~items
    if args[k]~kind\=="O" & args[k]~kind\=="S" then iterate
    own=self~ownMethod(args[k],"ToString()")
    if own\==.nil then do
      self~set("PENDING",.array~of(i~address,args,k,self~at("PENDING"),frame))
      self~enterWith(i,own,.array~of(args[k]),i~address,.true)
      return
    end
  end
  if o~name~left(26)=="System.Threading.Monitor::" then do      /* lock (dev28): another thread may go on */
    r=.CilThreads~new(self)~monitor(o,args)
    if r==.CilThreads~ENTERED then return
  end
  else do
    self~environment~fresh
    r=self~environment~serve(o,args)
    if r~isA(.CilLater) then do                /* an Async method of SqlClient: its task is made in the second assembly (dev28) */
      given=.array~of(r~fault,.CilValue~new("I4",r~atOnce))
      if r~type=="" then m=program~generics~helper("Alchemy.Outside","Later(class System.Exception,bool)")
      else do
        m=program~generics~helperOf("Alchemy.Outside","Later(!!0,class System.Exception,bool)",.array~of(r~type))
        given~insert(r~yield,.nil)
      end
      self~enterWith(i,m,given); return
    end
  end
  if o~returnType\=="void" then do
    if r==.nil then call fault "INTERNAL_ERROR","the surroundings gave no value for" o~signature
    self~push(r)
  end
::method askedOf                           /* the method of the program that a call of the base library means on this object, or .nil (dev23) */
  expose program heap
  use arg value,o
  a=program~asked(o)
  own=self~ownMethod(value,a[2])
  if a[1]=="System.Object" then return own
  m=self~implementationOn(value,a[1],a[2],o)
  if m\==.nil then return m
  return own
::method implementationOn                  /* the method with which this object implements a method of an interface, or .nil (dev23) */
  expose program heap
  use arg value,interface,short,o=.nil
  name=""
  if value~kind=="&" then name=value~v~type
  if value~kind=="S" then name="valuetype" value~v~typeName
  if value~kind=="O" then if value~v\=0 then name=heap~object(value~v)~type
  if name~left(4)=="box " then name=name~substr(5)
  if name~left(6)=="class " then name=name~substr(7)
  else if name~left(10)=="valuetype " then name=name~substr(11)
  else return .nil
  if program~classes[name]==.nil then return .nil
  return program~implementation(name,interface,short,o)
/* EqualityComparer<T>.Default and Comparer<T>.Default ask an object of the program for its own Equals and CompareTo, and
   new T() of a type parameter is Activator.CreateInstance<T> (dev23).  -> .true: a method of the program was entered. */
::method compares
  expose program heap
  use arg i,o,args
  if o~name=="System.Activator::CreateInstance" then do
    type=o~methodTypes[1]
    if type==.nil then if o~signature=="System.Activator::CreateInstance(class System.Type)" then do      /* dev26 */
      if args[1]~v=0 then self~throw("System.ArgumentNullException","no type to make an object of","Value cannot be null. (Parameter 'type')")
      type=heap~object(args[1]~v)~text
    end
    if type==.nil then return .false
    if type~left(6)=="class " then do
      name=type~substr(7); c=program~classes[name]
      if c==.nil then return .false
      why=""
      if c~isInterface then why="Cannot create an instance of an interface."
      else if c~abstract then why="Cannot create an abstract class."
      m=c~find(".ctor()")
      if m==.nil & why=="" then why="No parameterless constructor defined."
      if why\=="" then self~throw("System.MissingMethodException","no object of" name,"Cannot dynamically create an instance of type '"cilRuntimeName(type)"'. Reason:" why)
      if \m~open then self~throw("System.MissingMethodException","a constructor of" name "that is not public","No parameterless constructor defined for type '"cilRuntimeName(type)"'.")
      this=.CilValue~new("O",heap~newObject(name))
      self~push(this); self~enterWith(i,m,.array~of(this))
      self~set("MADE."self~at("FRAME")~number,1)      /* see search (dev26) */
      if \c~beforeFieldInit then self~initClass(i,name,self~at("PC"))
      return .true
    end
    if type~left(10)=="valuetype " then if program~classes[type~substr(11)]\==.nil then if program~classes[type~substr(11)]~find(".ctor()")\==.nil then call fault "NOT_MODELLED","new T() of the struct" type~substr(11)", which has a constructor without parameters"
    return .false
  end
  /* the default comparers of a Nullable: null before every value, and then those of T (dev25) */
  if o~name~left(35)=="System.Collections.Generic.Comparer" | o~name~left(43)=="System.Collections.Generic.EqualityComparer" then do
    parse value o~name with "::" member
    k=args~items; if k>1 then n=self~nullableOf(args[k]); else n=.nil
    if n\==.nil & wordpos(member,"Compare Equals GetHashCode")>0 then do
      if k=3 then do
        m=self~nullableOf(args[2])
        if \m[1] | \n[1] then do
          if member=="Equals" then self~push(.CilValue~new("I4",m[1]=n[1])); else self~push(.CilValue~new("I4",m[1]-n[1]))
          return .true
        end
        plain=.array~of(args[1],m[2],n[2])
      end
      else do
        if \n[1] then do; self~push(.CilValue~new("I4",0)); return .true; end
        plain=.array~of(args[1],n[2])
      end
      inner=.CilOutsideMethod~new(o~name~left(o~name~pos("`"))"1<"n[3]">::"member,.true,o~returnType,o~paramTypes,o~text)
      if self~compares(i,inner,plain) then return .true
      self~push(self~environment~serve(inner,plain)); return .true
    end
  end
  if o~name~left(43)=="System.Collections.Generic.EqualityComparer" then do
    parse value o~name with "::" member
    if member=="Equals" & args~items=3 then do
      a=args[2]; b=args[3]
      if a~kind=="O" & b~kind=="O" then if a~v=0 | b~v=0 then return .false
      type=.CilTypeNames~split(o~name~left(o~name~lastPos("::")-1))[2][1]
      m=self~implementationOn(a,"System.IEquatable`1<"type">","Equals("program~storageOf(type)")")
      if m==.nil then do                       /* Object.Equals: the other one in a box when it is a struct */
        m=self~ownMethod(a,"Equals(object)")
        if m==.nil then return .false
        if b~kind=="S" then b=self~boxOf(type,b)
      end
      self~enterWith(i,m,.array~of(a,b)); return .true
    end
    if member=="GetHashCode" & args~items=2 then do
      if args[2]~kind=="O" then if args[2]~v=0 then return .false
      m=self~ownMethod(args[2],"GetHashCode()")
      if m==.nil then return .false
      self~enterWith(i,m,.array~of(args[2])); return .true
    end
  end
  if o~name~left(35)=="System.Collections.Generic.Comparer" & o~name~right(9)=="::Compare" then do
    if args[2]~kind=="O" then if args[2]~v=0 then return .false
    if args[3]~kind=="O" then if args[3]~v=0 then return .false
    type=.CilTypeNames~split(o~name~left(o~name~lastPos("::")-1))[2][1]
    a=args[2]; b=args[3]
    m=self~implementationOn(a,"System.IComparable`1<"type">","CompareTo("program~storageOf(type)")")
    if m==.nil then do
      m=self~implementationOn(a,"System.IComparable","CompareTo(object)")
      if m==.nil then do
        if a~kind=="S" then if program~classes[a~v~typeName]\==.nil then self~throw("System.ArgumentException","a" a~v~typeName "cannot be compared","At least one object must implement IComparable.")      /* dev31 */
        return .false
      end
      if b~kind=="S" then b=self~boxOf(type,b)
    end
    self~enterWith(i,m,.array~of(a,b)); return .true
  end
  return .false
::method ownMethod                         /* the method an object of the program has for this short signature, or .nil */
  expose program heap
  use arg value,shortSignature
  if value~kind=="&" then do                   /* a pointer to a struct of the program (dev6) */
    type=value~v~type
    if type~left(10)\=="valuetype " then return .nil
    return program~findUp(type~substr(11),shortSignature)
  end
  if value~kind=="S" then do
    name=value~v~typeName; if program~classes[name]==.nil then name=value~v~baseName
    return program~findUp(name,shortSignature)
  end      /* a struct that is on the stack */
  if value~kind\=="O" then return .nil
  if value~v=0 then return .nil
  type=heap~object(value~v)~type
  if type~left(14)=="box valuetype " then return program~findUp(type~substr(15),shortSignature)   /* a struct in a box */
  if type~left(6)\=="class " then return .nil
  return program~findUp(type~substr(7),shortSignature)
/* A method of a value type gets a pointer to the value (I.8.6.1.5).  A struct that is on the stack is put in a place of
   its own; a struct in a box is where the box keeps it. */
::method thisOfValue
  expose heap
  use arg given
  v=given[1]; place=.nil
  if v~kind=="S" then do
    t=self~at("TEMPS"); if t==.nil then t=0
    t=t+1; self~set("TEMPS",t)
    self~set("TMP."t,v)
    place=.CilPlace~new(self,"TMP."t,"valuetype" v~v~typeName,"a copy of a" v~v~typeName,0)
  end
  if v~kind=="O" then if v~v\=0 then do
    type=heap~object(v~v)~type
    if type~left(14)=="box valuetype " then place=.CilPlace~new(heap,"V."v~v,type~substr(5),"the" type~substr(15) "in box" v~v,0)
  end
  if place==.nil then return given
  new=given~copy; new[1]=.CilValue~new("&",place)
  return new
::method noTail
  use arg i,what
  w=self~at("PREFIX")
  if w\==.nil then if wordpos("tail.",w)>0 then call fault "NOT_MODELLED","tail. before a call of" what,"tail. before a call of a method of the program is modelled."
::method enter
  use arg i,m
  n=m~argTypes~items
  args=.array~new(n)
  do k=n to 1 by -1; args[k]=self~pop; end
  self~enterWith(i,m,args)
/* A method of the program is entered with these values.  returnPc: where it comes back to, when that is not the
   instruction behind i.  plain: tail. does not apply (the chip calls, not the program). */
::method enterWith
  expose frameLimit program
  use arg i,m,given,returnPc=(-1),plain=.false
  if m~codeSize=0 & m~name~left(16)=="Alchemy.Kernel::" then do
    if m~name=="Alchemy.Kernel::JsonNew" then do; self~jsonNew(i,given); return; end      /* dev37 */
    if wordpos(m~name~substr(17),.CilThreads~CALLS)=0 then r=self~kernel(m,given)
    else r=.CilThreads~new(self)~kernel(m,given)      /* threads (dev28) */
    if r\==.CilThreads~ENTERED then self~push(r)
    return
  end
  if m~codeSize=0 then if wordpos(m~owner,"System.Numerics.BigInteger System.Int128 System.UInt128")>0 then do; self~push(self~wide(m,given)); return; end
  if m~codeSize=0 then call fault "NOT_MODELLED","a call of" m~signature", which has no body of CIL (abstract, or code of the machine)","Methods with a body of CIL are run."
  self~prepare(m)
  old=self~at("FRAME")
  n=m~argTypes~items
  if given~items\=n then call fault "INTERNAL_ERROR",m~signature "takes" n "value(s) and was given" given~items
  if n>0 then if m~hasThis then if m~argTypes[1]~left(10)=="valuetype " then given=self~thisOfValue(given)
  args=.array~new(n)
  do k=1 to n
    v=given[k]
    new=cilStore(v,m~argTypes[k])
    if new==.nil then self~badTypes("gives" v~kindName "as argument" k-1 "of" m~signature", which is" self~typeText(m~argTypes[k]))
    args[k]=new
  end
  line=0
  if i\==.nil then do
    line=self~machine~line
    if returnPc<0 then returnPc=i~address+i~length
  end
  w=self~at("PREFIX"); tail=.false
  if w\==.nil then if \plain then tail=(wordpos("tail.",w)>0)
  serial=self~at("SERIAL")+1
  if tail then do                              /* III.2.4: the frame of the caller goes before the callee runs */
    if self~at("SP")\=0 then call fault "BAD_PREFIX","tail. call with" self~at("SP") "value(s) on the stack beside the arguments","III.2.4: the stack holds only the arguments of the call."
    next=self~instructionAt(i~address+i~length)
    if next~mnemonic\=="ret" then call fault "BAD_PREFIX","tail. call that is followed by" next~mnemonic,"III.2.4: the instruction after it is ret."
    self~release(old)
    f=.CilFrame~new(old~parent,m,serial,old~returnPc,old~callerStack,old~callerDepth,line,old~depth,old~callSite)
  end
  else do
    if old~depth>=frameLimit then self~throw("System.StackOverflowException",old~depth "methods are running, each called by the one before")
    site=-1; if i\==.nil then site=i~address
    f=.CilFrame~new(old,m,serial,returnPc,self~at("ES"),self~at("SP"),line,old~depth+1,site)
  end
  self~set("SERIAL",serial); self~set("LIVE."serial,1); self~set("FRAME",f)
  do k=1 to n; self~set("A."serial"."k-1,args[k]); end
  self~enterLocals(m,serial)
  self~set("ES",.nil); self~set("SP",0); self~set("PC",m~address)
/* JsonSerializer makes an object of the program: type, token of the constructor (-1: a struct without one), the values (dev37) */
::method jsonNew private
  expose program heap
  use arg i,given
  type=heap~object(given[1]~v)~text; name=.CilTypeNames~bare(type); token=given[2]~v; program~generics~ensure(type); c=program~classes[name]
  if c~isValueType then do; zero=cilZero("valuetype" name); this=.CilValue~new("O",heap~newBox("valuetype" name,zero)); end
  else this=.CilValue~new("O",heap~newObject(name))
  if token<0 then do; self~push(this); return; end
  m=.CilShape~new(self)~actual(name,token); args=.array~of(this); list=given[3]~v
  do k=2 to m~argTypes~items                   /* out of their boxes */
    v=heap~element(list,k-2)
    if v~v=0 then do; v=cilZero(m~argTypes[k]); end
    else if heap~object(v~v)~type~left(4)=="box " then do
      box=heap~object(v~v)~type~substr(5); v=heap~boxed(v~v)
      if m~argTypes[k]~left(28)=="valuetype System.Nullable`1<" then do
        n=m~argTypes[k]~substr(11); d=.directory~new; d[n"::hasValue"]=.CilValue~new("I4",1); d[n"::value"]=v; v=.CilValue~new("S",.CilStruct~new(n,d))
      end
    end
    args~append(v)
  end
  self~push(this); self~enterWith(i,m,args)
  if \c~beforeFieldInit then self~initClass(i,name,self~at("PC"))
::method prepare                           /* a copy, or a method of the second assembly, that is entered for the first time (dev23) */
  expose program
  use arg m
  if m~job\==.nil then do; program~generics~body(m); self~boundsOf(m); end
::method release                           /* the arguments and local variables of a frame go with it */
  use arg f
  m=f~method; s=f~number
  do k=0 to m~argTypes~items-1; if self~at("A."s"."k)\==.nil then self~set("A."s"."k,.nil); end
  do k=0 to m~localTypes~items-1; if self~at("L."s"."k)\==.nil then self~set("L."s"."k,.nil); end
  self~set("LIVE."s,.nil)
::method op_ret
  use arg i
  f=self~at("FRAME"); m=f~method
  value=.nil
  if m~returnType\=="void" then do
    v=self~pop
    value=cilStore(v,m~returnType)
    if value==.nil then self~badTypes("returns" v~kindName "from" m~name", which returns" self~typeText(m~returnType))
  end
  if self~at("SP")\=0 then call fault "BAD_RETURN","ret from" m~name "with" self~at("SP") "value(s) left on the evaluation stack","III.3.56: the stack holds the value that is returned and nothing else."
  self~release(f)
  if m~name~right(8)=="::.cctor" then self~initialized(m~owner)
  self~set("FRAME",f~parent); self~set("ES",f~callerStack); self~set("SP",f~callerDepth); self~set("PC",f~returnPc)
  if f~parent==.nil then do                    /* a thread is over (dev28); the first one's value is that of the program */
    if .CilThreads~new(self)~now=1 then self~set("RESULT",value)
    .CilThreads~new(self)~over
  end
  else if value\==.nil then self~push(value)

::method initialized private               /* the initializer of a class is over, well or not (dev28) */
  use arg name
  self~set("INITBY."name,.nil)
  .CilThreads~new(self)~wake("I"name,.true)

/* ---------- classes and objects (dev4) ---------- */

/* ---------- delegates (dev15) ----------
   A delegate is an object of the heap.  Under DG.n stands the list of what it calls: for each, the object it is bound to
   (0: none) and the token of the method.  The list of a delegate never changes: Combine and Remove make another.
   Invoke of the delegate calls the methods in turn; the value of the last is what Invoke gives.  ldftn pushes a value of
   kind F, a method pointer: the token. */
::method delegateType                      /* is this the name of a delegate type? */
  expose program
  use arg name
  parse var name bare "<" .
  c=program~classes[name]
  if c==.nil then c=program~classes[bare]     /* a generic delegate type of the program */
  if c\==.nil then return c~parent=="System.MulticastDelegate" | c~parent=="System.Delegate"
  if wordpos(bare,"System.Text.RegularExpressions.MatchEvaluator System.ComponentModel.PropertyChangedEventHandler System.ComponentModel.PropertyChangingEventHandler System.Collections.Specialized.NotifyCollectionChangedEventHandler System.Action System.EventHandler System.AsyncCallback System.Threading.ThreadStart System.Threading.ParameterizedThreadStart System.Threading.WaitCallback System.Threading.TimerCallback")>0 then return .true      /* dev28 */
  parse var bare family "`" n
  return wordpos(family,"System.Action System.Func System.Predicate System.Comparison System.Converter System.EventHandler System.Buffers.SpanAction")>0 & datatype(n,"W")
::method makesDelegate
  expose program
  use arg token
  m=program~methods[token]
  if m\==.nil then return m~owner\=="" & self~delegateType(m~owner) & m~signature~pos("::.ctor(")>0
  o=program~outsideMethods[token]
  if o==.nil then return .false
  parse value o~name with type "::" member
  return member==".ctor" & self~delegateType(type)
::method isInvoke
  expose program
  use arg token
  m=program~methods[token]
  if m\==.nil then return m~owner\=="" & self~delegateType(m~owner) & m~shortSignature~left(7)=="Invoke("
  o=program~outsideMethods[token]
  if o==.nil then return .false
  parse value o~name with type "::" member
  return member=="Invoke" & self~delegateType(type)
::method op_ldftn                          /* III.3.41, III.4.18 */
  expose program heap
  use arg i
  token=i~operand
  m=program~methods[token]
  if m==.nil then if program~outsideMethods[token]==.nil then call fault "BAD_TOKEN",i~mnemonic "names the token 0x"d2x(token,8)", which is no method of this program"
  if i~p1 then do                              /* ldvirtftn: the method the object has in the place of the named one */
    this=self~pop
    if this~kind\=="O" then self~badTypes("needs an object, and the stack has" this~kindName)
    if this~v=0 then self~throw("System.NullReferenceException","the object of" i~mnemonic "is null")
    if m\==.nil then do
      type=heap~object(this~v)~type; target=m
      if type~left(6)=="class " then target=program~resolveVirtual(type~substr(7),m)
      if target==.nil then call fault "NOT_MODELLED","ldvirtftn" m~signature "on an object of" type~substr(7)", which has no method of that name (an explicit implementation of an interface is not modelled)","A method with the name and the parameters of the interface is found."
      token=target~token
    end
  end
  self~push(.CilValue~new("F",token))
::method newDelegate
  expose program heap
  use arg i
  ftn=self~pop; this=self~pop
  if ftn~kind\=="F" then self~badTypes("makes a delegate of a method pointer, and the stack has" ftn~kindName)
  if this~kind\=="O" then self~badTypes("makes a delegate on an object, and the stack has" this~kindName)
  m=program~methods[i~operand]
  if m\==.nil then type=m~owner
  else parse value program~outsideMethods[i~operand]~name with type "::" .
  pm=program~methods[ftn~v]
  if pm\==.nil then do
    if pm~codeSize=0 then if \self~isInvoke(ftn~v) then call fault "NOT_MODELLED","a delegate of" pm~signature", which has no body of CIL","Delegates of methods with a body, and of the methods of another assembly that are modelled, are made."
    if this~v=0 then if pm~hasThis then call fault "NOT_MODELLED","a delegate of the instance method" pm~signature "without an object"
  end
  n=heap~newObject(type)
  heap~set("DG."n,.array~of(.array~of(this~v,ftn~v)))
  self~push(.CilValue~new("O",n))
/* What a delegate calls, in order: a delegate made of the Invoke of another calls what that one calls. */
::method calls
  expose heap
  use arg n
  out=.array~new
  do e over heap~at("DG."n)
    if self~isInvoke(e[2]) then do
      if e[1]=0 then call fault "NOT_MODELLED","a delegate of Invoke without a delegate"
      do d over self~calls(e[1]); out~append(d); end
    end
    else out~append(e)
  end
  return out
::method invokeDelegate
  expose program heap
  use arg i
  self~noTail(i,"a delegate")
  m=program~methods[i~operand]
  o=.nil; if m==.nil then o=program~outsideMethods[i~operand]
  w=self~at("DCALL"); frame=self~at("FRAME")~number
  if w\==.nil then if w[1]\=i~address | w[5]\=frame then w=.nil
  if w\==.nil then do                       /* a method of the list came back */
    entries=w[2]; args=w[3]; k=w[4]; outer=w[7]
    if w[6] then self~pop                      /* its value is not the value of the delegate: the last one's is */
  end
  else do
    if m\==.nil then n=m~argTypes~items; else n=o~paramTypes~items+1
    args=.array~new(n)
    do k=n to 1 by -1; args[k]=self~pop; end
    this=args[1]
    if this~kind\=="O" then self~badTypes("needs a delegate, and the stack has" this~kindName)
    if this~v=0 then self~throw("System.NullReferenceException","Invoke of a delegate that is null")
    if heap~at("DG."this~v)==.nil then self~badTypes("calls Invoke on" heap~describe(this~v)", which is no delegate")
    entries=self~calls(this~v)
    do e over entries                          /* a class whose initializer must run first: run it, and do the call again */
      pm=program~methods[e[2]]
      if pm\==.nil then if pm~static & pm~owner\=="" then do
        c=program~classes[pm~owner]
        if c\==.nil then if \c~beforeFieldInit then if self~at("INIT."pm~owner)==.nil then if program~initializerOf(pm~owner)\==.nil then do
          do a over args; self~push(a); end
          self~initClass(i,pm~owner)
          return
        end
      end
    end
    args~delete(1)                             /* the delegate itself is not an argument of what it calls */
    k=0; outer=self~at("DCALL")
  end
  do forever
    k=k+1; e=entries[k]; last=(k=entries~items)
    given=.array~new
    pm=program~methods[e[2]]; om=.nil
    if pm==.nil then do
      om=program~outsideMethods[e[2]]
      if e[1]\=0 then do                      /* a method of System.Object on an object that has its own */
        pm=self~askedOf(.CilValue~new("O",e[1]),om)        /* also of an interface (dev25) */
      end
    end
    if pm\==.nil then do
      if pm~hasThis | e[1]\=0 then given~append(.CilValue~new("O",e[1]))
      do a over args; given~append(a); end
      if \last then do
        self~set("DCALL",.array~of(i~address,entries,args,k,frame,pm~returnType\=="void",outer))
        self~enterWith(i,pm,given,i~address,.true)
        return
      end
      self~set("DCALL",outer)
      self~enterWith(i,pm,given,,.true)
      return
    end
    if om~instance | e[1]\=0 then given~append(.CilValue~new("O",e[1]))
    do a over args; given~append(a); end
    parse value om~name with . "::" member
    if wordpos(om~name,"System.Console::WriteLine System.Console::Write System.String::Concat System.String::Format")>0 then do a over given
      if a~kind=="O" then if self~ownMethod(a,"ToString()")\==.nil then call fault "NOT_MODELLED","a delegate of" om~signature "given an object with a ToString of its own","Call the method directly, or pass the text."
    end
    r=self~environment~serve(om,given)
    if last then do
      self~set("DCALL",outer)
      if om~returnType\=="void" then do
        if r==.nil then call fault "INTERNAL_ERROR","the surroundings gave no value for" om~signature
        self~push(r)
      end
      return
    end
  end
/* System.Delegate::Combine, Remove, op_Equality, op_Inequality (dev15). */
::method delegateList                      /* of a reference: its list, or .nil for null */
  expose heap
  use arg value
  if value~kind\=="O" then self~badTypes("needs a delegate, and the stack has" value~kindName)
  if value~v=0 then return .nil
  list=heap~at("DG."value~v)
  if list==.nil then call fault "NOT_MODELLED","a delegate method on" heap~describe(value~v)", which is no delegate"
  return list
::method sameCall
  use arg a,b
  return a[1]=b[1] & a[2]=b[2]
::method sameDelegate                      /* one type, and the same methods on the same objects in the same order */
  expose heap
  use arg a,b
  x=self~delegateList(a); y=self~delegateList(b)
  if x==.nil | y==.nil then return x==.nil & y==.nil
  if heap~object(a~v)~type\==heap~object(b~v)~type then return .false
  if x~items\=y~items then return .false
  do k=1 to x~items
    if \self~sameCall(x[k],y[k]) then return .false
  end
  return .true
::method makeDelegate
  expose heap
  use arg type,list
  n=heap~newObject(type~substr(7))
  heap~set("DG."n,list)
  return .CilValue~new("O",n)
::method combineDelegates
  expose heap
  use arg a,b
  x=self~delegateList(a); y=self~delegateList(b)
  if x==.nil then return b
  if y==.nil then return a
  type=heap~object(a~v)~type
  if type\==heap~object(b~v)~type then call fault "NOT_MODELLED","Delegate.Combine of two types of delegate","Delegates of one type are combined."
  list=x~copy
  do e over y; list~append(e); end
  return self~makeDelegate(type,list)
::method removeDelegate                    /* the last place where the list of b stands in the list of a is taken out */
  expose heap
  use arg a,b
  x=self~delegateList(a); y=self~delegateList(b)
  if x==.nil | y==.nil then return a
  type=heap~object(a~v)~type
  if type\==heap~object(b~v)~type then call fault "NOT_MODELLED","Delegate.Remove of two types of delegate","Delegates of one type are removed from each other."
  do at=x~items-y~items+1 to 1 by -1
    found=.true
    do k=1 to y~items
      if \self~sameCall(x[at+k-1],y[k]) then do; found=.false; leave; end
    end
    if \found then iterate
    list=.array~new
    do k=1 to x~items
      if k<at | k>=at+y~items then list~append(x[k])
    end
    if list~items=0 then return .CilValue~new("O",0)
    return self~makeDelegate(type,list)
  end
  return a
/* II.10.5.3: the initializer of a class (.cctor) runs once, before the class is used.  When it has to run now, it is
   entered and comes back to the instruction that needed it, which is then done again.  -> .true: it was started. */
::method initClass
  expose program
  use arg i,name,returnPc=(-1)
  was=self~at("INIT."name)
  if was\==.nil then do
    if was\==1 then self~raise(was)            /* it failed: the same exception again (dev26) */
    by=self~at("INITBY."name); if by==.nil | i==.nil then return .false
    threads=.CilThreads~new(self); if threads~now=by then return .false
    self~set("PC",i~address)                   /* another thread is in the initializer: this one waits, and does the instruction again (dev28) */
    threads~waitFor("I"name)
    return .true
  end
  m=program~initializerOf(name)
  if m==.nil then return .false
  self~set("INIT."name,1); self~set("INITBY."name,.CilThreads~new(self)~now)
  if i\==.nil then if returnPc<0 then returnPc=i~address
  self~enterWith(i,m,.array~new,returnPc,.true)
  return .true
::method initForUse                        /* before a static method or a constructor: only a class without beforefieldinit must be ready */
  expose program
  use arg i,name
  c=program~classes[name]
  if c==.nil then return .false
  if c~beforeFieldInit then return .false
  return self~initClass(i,name)
/* new Span<T>(void*, int32) (dev31): the chip makes the array that the span is over */
::method spanOfBlock
  expose program
  use arg token,m,inPlace=.false
  if m\==.nil then do
    name=m~owner
    if name~left(14)\=="System.Span`1<" & name~left(22)\=="System.ReadOnlySpan`1<" then return .false
    if m~argTypes~items\=3 then return .false
  end
  else do
    o=program~outsideMethods[token]; if o==.nil then return .false
    if o~paramTypes~items\=2 then return .false
    if o~paramTypes[1]\=="void*" then return .false
    name=o~name~left(o~name~lastPos("::")-1)
    if name~left(14)\=="System.Span`1<" & name~left(22)\=="System.ReadOnlySpan`1<" then return .false
  end
  n=self~pop; p=self~pop
  if p~kind=="&" then if \p~v~isA(.CilBytePlace) then do; self~push(p); self~push(n); return .false; end
  value=.CilBlocks~new(self)~span(name,p,n~v)
  if inPlace then self~placeOfPointer(self~pop)~put(value)      /* call of the constructor on a variable */
  else self~push(value)
  return .true
::method op_newobj
  expose program heap
  use arg i
  m=program~methods[i~operand]
  if self~makesDelegate(i~operand) then do; self~newDelegate(i); return; end      /* dev15 */
  if self~spanOfBlock(i~operand,m) then return
  if m==.nil then do
    o=program~outsideMethods[i~operand]
    if o==.nil then call fault "BAD_TOKEN","newobj names the token 0x"d2x(i~operand,8)", which is no method of this program"
    parse value o~name with type "::" .
    if o~signature=="System.Object::.ctor()" then do
      self~push(.CilValue~new("O",heap~newObject("System.Object")))
      return
    end
    if cilBaseStruct(type) | type=="System.String" | type~left(41)=="System.Collections.Generic.KeyValuePair`2" then do      /* a struct of the base library, or new string(...) (dev10 to dev12): the surroundings make the value */
      n=o~paramTypes~items
      args=.array~new(n)
      do k=n to 1 by -1; args[k]=self~pop; end
      self~push(self~environment~serve(o,args))
      return
    end
    if type=="System.Runtime.CompilerServices.DefaultInterpolatedStringHandler" | type=="System.Text.StringBuilder/AppendInterpolatedStringHandler" then do      /* C# 14 makes it on the stack (dev32) */
      n=o~paramTypes~items; args=.array~new(n+1)
      do k=n+1 to 2 by -1; args[k]=self~pop; end
      t=self~at("TEMPS"); if t==.nil then t=0
      t=t+1; self~set("TEMPS",t); self~set("TMP."t,cilZero("valuetype" type))
      args[1]=.CilValue~new("&",.CilPlace~new(self,"TMP."t,"valuetype" type,"a new" type,0))
      self~environment~serve(o,args)
      self~push(self~at("TMP."t)); return
    end
    if self~environment~makes(type) then do      /* a collection (dev6): the surroundings keep what is in it */
      n=o~paramTypes~items
      args=.array~new(n+1)
      do k=n+1 to 2 by -1; args[k]=self~pop; end
      args[1]=.CilValue~new("O",heap~newObject(type))
      self~environment~serve(o,args)
      self~push(args[1])
      return
    end
    if cilBaseParent(type)=="" then call fault "NOT_MODELLED","newobj" o~signature": an object of a class of another assembly","Objects of the classes of the program, of System.Object, of the exception classes, and List and Dictionary are made."
    n=o~paramTypes~items                         /* an exception of the base library (dev5): the surroundings are its constructor */
    args=.array~new(n+1)
    do k=n+1 to 2 by -1; args[k]=self~pop; end
    args[1]=.CilValue~new("O",heap~newObject(type))
    asked=.nil
    if type=="System.ArgumentOutOfRangeException" & n=3 then if args[3]~v\=0 then asked=self~ownMethod(args[3],"ToString()")
    if asked\==.nil then do                     /* the actual value has a ToString that is code: the exception is made without it, and the code of Kernel.cs adds it (dev34) */
      actual=args[3]; args[3]=.CilValue~new("O",0)
      self~environment~serve(o,args)
      heap~setField(args[1]~v,type"::_actual",actual)
      self~push(args[1])
      self~enterWith(i,program~generics~helper("Alchemy.Kernel","Tell(class System.Exception,object)"),.array~of(args[1],actual)); return
    end
    self~environment~serve(o,args)
    self~push(args[1])
    return
  end
  if m~standIn then do; self~enter(i,m); return; end      /* new List<T>(items) (dev24) */
  c=program~classes[m~owner]
  if c==.nil | \m~hasThis then self~badTypes("of" m~signature", which is no constructor of a class")
  if c~isInterface then self~badTypes("of an interface")
  if self~initForUse(i,m~owner) then return
  n=m~argTypes~items-1
  args=.array~new(n+1)
  do k=n+1 to 2 by -1; args[k]=self~pop; end
  if c~isValueType then do                     /* III.4.21: a value type is made in a place of its own and is the value on the stack */
    t=self~at("TEMPS"); if t==.nil then t=0
    t=t+1; self~set("TEMPS",t)
    self~set("TMP."t,cilZero("valuetype" m~owner))
    args[1]=.CilValue~new("&",.CilPlace~new(self,"TMP."t,"valuetype" m~owner,"a new" m~owner,0))
    self~push(.CilValue~new("T","TMP."t))
    self~enterWith(i,m,args)
    return
  end
  args[1]=.CilValue~new("O",heap~newObject(m~owner))
  self~push(args[1])                           /* the constructor returns nothing: the object stays for the caller */
  self~enterWith(i,m,args)
::method fieldOf
  expose program
  use arg i
  f=program~fieldInfo[i~operand]
  if f\==.nil then return f
  if program~fields[i~operand]\==.nil then call fault "NOT_MODELLED",i~mnemonic "of" program~fields[i~operand]", a field of another assembly","Fields of the classes of the program are modelled."
  call fault "BAD_TOKEN",i~mnemonic "names the token 0x"d2x(i~operand,8)", which is no field of this program"
::method objectFor                         /* the object a field instruction works on: its number */
  use arg i,f,r
  if r~kind\=="O" then self~badTypes("needs an object for the field" f~key", and the stack has" r~kindName)
  if r~v=0 then self~throw("System.NullReferenceException","the field" f~key "of null")
  return r~v
::method op_ldfld                          /* ldfld and ldflda (III.4.10, III.4.11) */
  expose heap
  use arg i
  f=self~fieldOf(i)
  if f~static then call fault "NOT_MODELLED",i~mnemonic "of the static field" f~key,"ldsfld and ldsflda read a static field."
  r=self~pop
  if r~kind=="S" then do                       /* a struct on the stack (dev6) */
    if i~p1 then self~badTypes("needs a pointer or an object, and the stack has a struct")
    v=r~v~field(f~key)
    if v==.nil then v=cilZero(f~type)
    if v==.nil then if f~type~right(1)=="&" then v=.CilValue~new("I",0)      /* a ref field that is not set (dev31) */
    if v==.nil then call fault "NOT_MODELLED","a field of type" self~typeText(f~type) "("f~key")",self~modelledTypes
    self~push(v); return
  end
  if r~kind=="&" then do                       /* a pointer to a struct: the field is a place in it */
    inner=.CilPlace~new(.nil,f~key,f~type,"the field" f~key "of" self~placeOfPointer(r)~what,r~v~frame,r~v)
    if i~p1 then do; self~push(.CilValue~new("&",inner)); return; end
    self~push(self~placeGet(inner)); return
  end
  n=self~objectFor(i,f,r)
  if i~p1 then do
    self~push(.CilValue~new("&",.CilPlace~new(heap,"F."n"."f~key,f~type,"the field" f~key "of object" n,0)))
    return
  end
  v=heap~field(n,f~key,f~type)
  if v==.nil then call fault "NOT_MODELLED","a field of type" self~typeText(f~type) "("f~key")",self~modelledTypes
  self~push(v)
::method op_stfld
  expose heap
  use arg i
  f=self~fieldOf(i)
  v=self~pop
  r=self~pop
  new=cilStore(v,f~type)
  if new==.nil then self~badTypes("stores" v~kindName "in the field" f~key", which is" self~typeText(f~type))
  if r~kind=="&" then do                       /* a field of a struct: the struct with that field changed is stored (dev6) */
    place=self~placeOfPointer(r)
    .CilPlace~new(.nil,f~key,f~type,"the field" f~key,place~frame,place)~put(new)
    return
  end
  n=self~objectFor(i,f,r)
  heap~setField(n,f~key,new)
::method guestField                        /* a static field of a class of the second assembly that is not generic (dev27) */
  expose program
  use arg token
  name=program~fields[token]; if name==.nil then return
  at=name~lastPos("::"); if at=0 then return
  owner=name~left(at-1); c=program~classes[owner~word(owner~words)]
  if c==.nil then return
  do f over c~fields; if f~static & f~name==name~substr(at+2) then program~fieldInfo[token]=f; end
::method op_ldsfld                         /* ldsfld and ldsflda (III.4.14, III.4.15) */
  expose heap program
  use arg i
  if i~p1==.true then if program~fieldData[i~operand]\==.nil then do; self~push(.CilBlocks~new(self)~data(i~operand)); return; end      /* dev31 */
  if program~fieldInfo[i~operand]==.nil then self~guestField(i~operand)
  if program~fieldInfo[i~operand]==.nil then do   /* a constant of System.Decimal (dev10): Zero, One, MinusOne, MaxValue, MinValue */
    name=program~fields[i~operand]
    if name\==.nil then do
      c=self~environment~baseConstant(name)      /* DateTime.MinValue, TimeSpan.Zero and the like (dev11) */
      if c\==.nil then do
        if i~p1==.true then do                   /* ldsflda: a pointer to a copy; the field cannot be written */
          t=self~at("TEMPS"); if t==.nil then t=0
          t=t+1; self~set("TEMPS",t)
          self~set("TMP."t,c)
          was="bool"; if c~kind=="I8" then was="int64"; if c~kind=="S" then was="valuetype" c~v~typeName
          c=.CilValue~new("&",.CilPlace~new(self,"TMP."t,was,"a copy of" name,0))
        end
        self~push(c); return
      end
    end
    if name\==.nil then if name~pos("System.Decimal::")>0 & i~p1\==.true then do
      w=wordpos(name~substr(name~pos("::")+2),"Zero One MinusOne MaxValue MinValue")
      if w>0 then do
        c=word("0 1 1 79228162514264337593543950335 79228162514264337593543950335",w)
        self~push(.CilDecimals~new(self~environment)~value(.array~of(w=3 | w=5,c,0)))
        return
      end
    end
  end
  f=self~fieldOf(i); key=f~key; if f~ofThread then key=self~threadKey(key)
  if self~initClass(i,f~owner) then return
  if i~p1==.true then do
    self~push(.CilValue~new("&",.CilPlace~new(heap,"S."key,f~type,"the static field" f~key,0)))
    return
  end
  v=heap~static(key,f~type)
  if v==.nil then call fault "NOT_MODELLED","a static field of type" self~typeText(f~type) "("f~key")",self~modelledTypes
  self~push(v)
::method op_stsfld
  expose heap
  use arg i
  f=self~fieldOf(i)
  if self~initClass(i,f~owner) then return
  v=self~pop
  new=cilStore(v,f~type)
  if new==.nil then self~badTypes("stores" v~kindName "in the static field" f~key", which is" self~typeText(f~type))
  key=f~key; if f~ofThread then key=self~threadKey(key)
  heap~setStatic(key,new)
/* A field with [ThreadStatic] is another one in each thread (dev28). */
::method threadKey private
  use arg key
  n=.CilThreads~new(self)~now; if n=1 then return key
  return key"@"n
::method typeOf                            /* the type a token names */
  expose program
  use arg i
  t=program~types[i~operand]
  if t==.nil then call fault "BAD_TOKEN",i~mnemonic "names the token 0x"d2x(i~operand,8)", which is no type of this program"
  return t
::method isType                            /* is object n of this type (I.8.7: its own, one it comes from, an interface it has)? */
  expose program heap
  use arg n,target
  if target=="object" | target=="class System.Object" then return .true
  if heap~at("DG."n)\==.nil then if wordpos(target~word(target~words),"System.Delegate System.MulticastDelegate System.ICloneable")>0 then return .true      /* dev15 */
  type=heap~object(n)~type
  if type==target then return .true
  /* an interface of the base library, asked of an object of the base library (dev23) */
  if target~left(6)=="class " then if program~classes[target~substr(7)]==.nil then do
    name=target~substr(7); simple=name
    if name~pos("`")>0 then simple=name~left(name~pos("`")-1)
    simple=simple~substr(simple~lastPos(".")+1)
    if simple~left(1)=="I" & simple~length>1 then if datatype(simple~substr(2,1),"U") then do
      own=type; if type~left(4)=="box " then own=type~substr(5)
      if program~classes[own~substr(own~pos(" ")+1)]==.nil & type\=="class System.RuntimeType" & type\=="class System.ArrayEnumerator" & heap~at("DG."n)==.nil then do
        list=cilBaseInterfaces(type)
        if list==.nil & name=="System.IDisposable" then if wordpos(type,"class System.Data.SqlClient.SqlConnection class System.Data.SqlClient.SqlCommand class System.Data.SqlClient.SqlDataReader class System.Data.SqlClient.SqlTransaction class System.Data.DataTable class System.Data.DataSet")>0 then return .true
        if list\==.nil then do i over list
          if i==name then return .true
          if program~varies(i,name) then return .true
        end
        if type~left(56)=="box valuetype System.Collections.Generic.KeyValuePair`2<" then return .false      /* it has none (dev37) */
        if list==.nil | \cilKnownInterface(name) then call fault "NOT_MODELLED","whether" cilRuntimeName(type) "is a" cilRuntimeName(target),"The interfaces of List, Dictionary, arrays, string, the numbers and the structs of the base library are known."
        return .false
      end
    end
  end
  if type=="class System.RuntimeType" then return target=="class System.Type" | target=="class System.Reflection.MemberInfo"      /* a type object (dev13) */
  if type=="class System.ArrayEnumerator" then return target=="class System.Collections.IEnumerator" | target=="class System.ICloneable"      /* (dev14) */
  if type~left(4)=="box " then do
    if type~substr(5)==target | target=="class System.ValueType" then return .true
    if program~isEnum(type~substr(5)) then if wordpos(target,"class System.IComparable class System.IFormattable class System.IConvertible")>0 then return .true      /* dev23 */
    /* a struct of the program in a box: an interface the struct has; an enum is a System.Enum (dev6) */
    if type~left(14)=="box valuetype " then if target~left(6)=="class " then return program~isA(type~substr(15),target~substr(7))
    return .false
  end
  if type~right(2)=="[]" then return target=="class System.Array"
  if target=="class System.Array" then if type~left(18)=="class Alchemy.Grid" then return .true      /* int[,] (dev32) */
  if type~left(6)=="class " then if target~left(6)=="class " then return program~isA(type~substr(7),target~substr(7))
  return .false
::method op_isinst                         /* isinst, and castclass which throws where isinst gives null (III.4.6, III.4.3) */
  use arg i
  target=self~typeOf(i)
  if target~left(28)=="valuetype System.Nullable`1<" then target=.CilTypeNames~split(target~substr(11))[2][1]      /* III.4.6 (dev25) */
  r=self~pop
  if r~kind\=="O" then self~badTypes("needs an object, and the stack has" r~kindName)
  if r~v=0 then do; self~push(r); return; end
  if self~isType(r~v,target) then do; self~push(r); return; end
  if i~p1 then self~throw("System.InvalidCastException",self~heap~describe(r~v) "is no" self~typeText(target),self~castText(r~v,target))
  self~push(.CilValue~new("O",0))
::method castText                          /* what the .NET runtime says when a cast fails (read from its output) */
  expose heap
  use arg n,target
  return "Unable to cast object of type '"cilRuntimeName(heap~object(n)~type)"' to type '"cilRuntimeName(target)"'."
/* Nullable<T> (dev25): a struct of guest/Nullable.cs.  -> array(has it a value, the value, T), or .nil: no value of that type */
::method nullableOf
  use arg v
  if v~kind\=="S" then return .nil
  name=v~v~typeName
  if name~left(18)\=="System.Nullable`1<" then return .nil
  has=v~v~field(name"::hasValue"); inner=.CilTypeNames~split(name)[2][1]
  if has==.nil then return .array~of(.false,.nil,inner)
  if has~v=0 then return .array~of(.false,.nil,inner)
  value=v~v~field(name"::value")
  if value==.nil then value=cilZero(self~program~storageOf(inner))
  return .array~of(.true,value,inner)
/* III.4.1: a value in a box.  A Nullable is never in one: null, or its value in a box of T. */
::method boxOf
  expose heap
  use arg type,v
  n=self~nullableOf(v)
  if n==.nil then return .CilValue~new("O",heap~newBox(type,v))
  if \n[1] then return .CilValue~new("O",0)
  return .CilValue~new("O",heap~newBox(n[3],n[2]))
::method op_box                            /* III.4.1 */
  expose heap
  use arg i
  type=self~typeOf(i)
  v=self~pop
  if cilIsReference(type) then do; self~push(v); return; end
  if type~left(10)=="valuetype " then do       /* a struct, or an enum of the program (dev6) */
    c=self~program~classes[type~substr(11)]
    if c==.nil & v~isInteger then do; c=cilBaseEnum(type~substr(11)); if c\==.nil then self~program~classes[type~substr(11)]=c; end      /* a value of an enum of the base library (dev26) */
    if v~kind\=="S" then do
      if c==.nil then call fault "NOT_MODELLED","box of" v~kindName "as" self~typeText(type),"Structs and enums of the program are boxed."
      if c~parent\=="System.Enum" then self~badTypes("boxes" v~kindName "as" self~typeText(type))
    end
    self~push(self~boxOf(type,v)); return
  end
  if cilTypeBytes(type)=0 then if type~left(5)\=="float" then call fault "NOT_MODELLED","box of" self~typeText(type),"Integers, floats, bool, char, structs and enums are boxed."
  new=cilStore(v,type)
  if new==.nil then self~badTypes("boxes" v~kindName "as" type)
  self~push(.CilValue~new("O",heap~newBox(type,new)))
::method op_unbox                          /* III.4.32: a pointer to the value in the box (dev23) */
  expose heap
  use arg i
  type=self~typeOf(i)
  r=self~pop
  if r~kind\=="O" then self~badTypes("needs an object, and the stack has" r~kindName)
  if r~v=0 then self~throw("System.NullReferenceException","unbox of null")
  if heap~object(r~v)~type\=="box" type then self~throw("System.InvalidCastException",heap~describe(r~v) "is no boxed" self~typeText(type),self~castText(r~v,type))
  self~push(.CilValue~new("&",.CilPlace~new(heap,"V."r~v,self~program~storageOf(type),"the" type "in box" r~v,0)))
::method op_unbox_any                      /* III.4.33 */
  expose heap
  use arg i
  type=self~typeOf(i)
  r=self~pop
  if r~kind\=="O" then self~badTypes("needs an object, and the stack has" r~kindName)
  if cilIsReference(type) then do              /* for a reference type it is castclass */
    if r~v\=0 then if \self~isType(r~v,type) then self~throw("System.InvalidCastException",heap~describe(r~v) "is no" self~typeText(type),self~castText(r~v,type))
    self~push(r); return
  end
  if type~left(28)=="valuetype System.Nullable`1<" then do      /* III.4.33: null, or a box of T (dev25) */
    name=type~substr(11); inner=.CilTypeNames~split(name)[2][1]; d=.directory~new
    if r~v\=0 then do
      if heap~object(r~v)~type\=="box" inner then self~throw("System.InvalidCastException",heap~describe(r~v) "is no boxed" self~typeText(inner),self~castText(r~v,type))
      d[name"::hasValue"]=.CilValue~new("I4",1); d[name"::value"]=heap~boxed(r~v)
    end
    self~push(.CilValue~new("S",.CilStruct~new(name,d))); return
  end
  if r~v=0 then self~throw("System.NullReferenceException","unbox.any of null")
  if heap~object(r~v)~type\=="box" type then self~throw("System.InvalidCastException",heap~describe(r~v) "is no boxed" self~typeText(type),self~castText(r~v,type))
  self~push(heap~boxed(r~v))

/* ---------- value types through pointers (dev6) ---------- */
/* ---------- blocks of memory (dev31, CilBlocks.cls) ---------- */
::method op_localloc                       /* III.3.47 */
  use arg i
  n=self~pop
  if n~kind\=="I4" & n~kind\=="I" then self~badTypes("needs the number of bytes as native int, and the stack has" n~kindName)
  self~push(.CilBlocks~new(self)~make(n~v))
::method op_cpblk                          /* III.3.30 */
  use arg i
  n=self~pop; from=self~placeOfPointer(self~pop); target=self~placeOfPointer(self~pop)
  .CilBlocks~new(self)~copy(target,from,wrap(n~v,4))
::method op_initblk                        /* III.3.36 */
  use arg i
  n=self~pop; v=self~pop; target=self~placeOfPointer(self~pop)
  if \target~isA(.CilBytePlace) then call fault "NOT_MODELLED","initblk of" target~what,"Of a block (stackalloc) it is modelled."
  target~store(d2c(wrap(v~v,1),1)~copies(wrap(n~v,4)),i~mnemonic)
::method op_sizeof                         /* III.4.25 */
  use arg i
  type=self~typeOf(i); n=.CilBlocks~new(self)~size(type); if cilIsReference(type) then n=8
  if n=0 then call fault "NOT_MODELLED","sizeof" self~typeText(type)", whose layout is not known here","Integers, floats, bool, char, enums and structs of these are modelled."
  self~push(.CilValue~new("I4",n))
::method op_initobj                        /* III.4.5: the place gets the zero of the type */
  use arg i
  type=self~program~storageOf(self~typeOf(i))
  place=self~placeOfPointer(self~pop)
  z=cilZero(type)
  if z==.nil then call fault "NOT_MODELLED","initobj of" self~typeText(type),self~modelledTypes
  place~put(z)
::method op_ldobj                          /* III.4.13: the value a pointer points to */
  use arg i
  type=self~typeOf(i)
  place=self~placeOfPointer(self~pop)
  if place~isA(.CilBytePlace) then do; self~push(.CilBlocks~new(self)~load(place,type,i~mnemonic)); return; end
  self~push(self~placeGet(place))
::method op_stobj                          /* III.4.29 */
  use arg i
  type=self~typeOf(i)
  v=self~pop
  place=self~placeOfPointer(self~pop)
  if place~isA(.CilBytePlace) then do; .CilBlocks~new(self)~save(place,type,v,i~mnemonic); return; end
  new=cilStore(v,place~type)
  if new==.nil then self~badTypes("stores" v~kindName "in" place~what", which is" self~typeText(place~type))
  place~put(new)
::method op_cpobj                          /* III.4.4 */
  use arg i
  type=self~typeOf(i)
  from=self~placeOfPointer(self~pop)
  target=self~placeOfPointer(self~pop)
  target~put(self~placeGet(from))

/* ---------- strings and arrays ---------- */
::method op_ldstr
  expose program heap
  use arg i
  text=program~strings[i~operand]
  if text==.nil then call fault "BAD_TOKEN","ldstr names the token 0x"d2x(i~operand,8)", which is no string of this program"
  self~push(.CilValue~new("O",heap~literal(i~operand,text)))
/* ldtoken (III.4.17).  dev2 has the one use a compiler makes of it most: the handle of a field that holds the first
   values of an array, for RuntimeHelpers.InitializeArray. */
::method op_ldtoken
  expose program
  use arg i
  /* the handle of a type, for typeof (dev13): Type.GetTypeFromHandle makes the type object of it */
  if program~fieldData[i~operand]==.nil then if program~types[i~operand]==.nil then call fault "NOT_MODELLED","ldtoken of 0x"d2x(i~operand,8)": the handle of a type, and of a field with data (the first values of an array), are modelled","The handle of a method comes in a later release."
  self~push(.CilValue~new("H",i~operand))
::method op_newarr
  expose program heap
  use arg i
  type=program~types[i~operand]
  if type==.nil then call fault "BAD_TOKEN","newarr names the token 0x"d2x(i~operand,8)", which is no type of this program"
  type=program~storageOf(type)                 /* an array of an enum keeps the integers */
  if cilZero(type)==.nil then call fault "NOT_MODELLED","an array of" self~typeText(type),self~modelledTypes
  n=self~pop
  if n~kind\=="I4" then if n~kind\=="I" then self~badTypes("needs the number of elements as int32 or native int, and the stack has" n~kindName)
  if n~v<0 then self~throw("System.OverflowException","an array of" n~v "elements")
  a=heap~newArray(type,n~v)
  if type\==program~types[i~operand] then heap~set("ET."a,program~types[i~operand])      /* what GetType says of an array of an enum (dev13) */
  self~push(.CilValue~new("O",a))
::method arrayOf                           /* the CilObject of an array reference, or the exception */
  expose heap
  use arg r
  if r~kind\=="O" then self~badTypes("needs an array, and the stack has" r~kindName)
  if r~v=0 then self~throw("System.NullReferenceException","the array is null")
  o=heap~object(r~v)
  if o~elementType=="" then self~badTypes("needs an array, and the object is a" o~type)
  return o
::method op_ldlen
  r=self~pop
  self~push(.CilValue~new("I",self~arrayOf(r)~length))
::method elementAt                         /* array and index from the stack -> array(number of the object, index, element type) */
  expose program
  use arg i,index,r
  o=self~arrayOf(r)
  if index~kind\=="I4" then if index~kind\=="I" then self~badTypes("needs the index as int32 or native int, and the stack has" index~kindName)
  if index~v<0 | index~v>=o~length then self~throw("System.IndexOutOfRangeException","index" index~v "in an array of" o~length)
  type=o~elementType
  select
    when i~p1=="token" then do
      want=program~types[i~operand]
      if want==.nil then call fault "BAD_TOKEN",i~mnemonic "names the token 0x"d2x(i~operand,8)", which is no type of this program"
      want=program~storageOf(want)
      if want\==type then call fault "BAD_ARRAY_TYPE",i~mnemonic self~typeText(want) "on an array of" self~typeText(type)
    end
    when i~p1=="ref" then if \cilIsReference(type) then call fault "BAD_ARRAY_TYPE",i~mnemonic "on an array of" self~typeText(type)
    otherwise
      same=(cilTypeBytes(type)=cilTypeBytes(i~p1))
      if i~p1~left(5)=="float" | type~left(5)=="float" then same=(type==i~p1)
      if same then if cilTypeBytes(type)=8 then same=((i~p1=="native int")==(type~left(6)=="native"))
      if \same then call fault "BAD_ARRAY_TYPE",i~mnemonic "on an array of" self~typeText(type),"The instruction must name the size and the kind of the elements."
  end
  return .array~of(r~v,index~v,type)
/* ldelema (III.4.9): a managed pointer to an element.  The pointer names the element in the heap, so a store through it
   is a change of the heap on the tape. */
::method op_ldelema
  expose heap program
  use arg i
  index=self~pop; r=self~pop
  o=self~arrayOf(r)
  if index~kind\=="I4" then if index~kind\=="I" then self~badTypes("needs the index as int32 or native int, and the stack has" index~kindName)
  if index~v<0 | index~v>=o~length then self~throw("System.IndexOutOfRangeException","index" index~v "in an array of" o~length)
  want=program~types[i~operand]
  if want==.nil then call fault "BAD_TOKEN","ldelema names the token 0x"d2x(i~operand,8)", which is no type of this program"
  want=program~storageOf(want)
  if want\==o~elementType then do
    if cilIsReference(want) & cilIsReference(o~elementType) then self~throw("System.ArrayTypeMismatchException","ldelema" self~typeText(want) "on an array of" self~typeText(o~elementType))
    call fault "BAD_ARRAY_TYPE","ldelema" self~typeText(want) "on an array of" self~typeText(o~elementType),"The instruction must name the type of the elements."
  end
  self~push(.CilValue~new("&",.CilPlace~new(heap,"E."r~v"."index~v,o~elementType,"element" index~v "of array" r~v,0)))
::method op_ldelem
  expose heap
  use arg i
  index=self~pop; r=self~pop
  e=self~elementAt(i,index,r)
  v=heap~element(e[1],e[2])
  if i~p1=="token" | i~p1=="ref" | cilTypeBytes(e[3])=8 | e[3]~left(5)=="float" then do; self~push(v); return; end
  n=cilTypeBytes(i~p1); raw=wrap(v~v,n)
  if n=4 | cilTypeSigned(i~p1) then self~push(.CilValue~new("I4",signed(raw,n)))
  else self~push(.CilValue~new("I4",raw))
::method op_stelem
  expose heap
  use arg i
  v=self~pop; index=self~pop; r=self~pop
  e=self~elementAt(i,index,r)
  new=cilStore(v,e[3])
  if new==.nil then self~badTypes("stores" v~kindName "in an element of" self~typeText(e[3])"[]")
  heap~setElement(e[1],e[2],new)
