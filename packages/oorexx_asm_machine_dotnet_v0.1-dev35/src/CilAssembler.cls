/* CilAssembler.cls - source text in the notation of ilasm -> a CilProgram.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * Source: ECMA-335, 6th edition, Partition II (the syntax of ilasm) and Partition III (the instructions).
 * The opcodes and the kind of each operand come from the published set isa/cil.isa and from nowhere else.
 *
 * What it reads:
 *   .assembly, .module and their blocks        read over
 *   .namespace N { }   .class ... Name { }     names for the methods in them
 *   .method ... ReturnType Name(parameters) cil managed { }
 *   in a method: .entrypoint  .maxstack n  .locals [init] (type name, ...)  labels  instructions
 *   .class ... Name extends Parent implements A, B { }   .field [static] type name          (dev4)
 *   methods that are virtual, newslot, abstract; constructors (.ctor) and class initializers (.cctor)
 *   .try { } catch Type { } finally { } fault { } with their braces on lines of their own, as ildasm writes them (dev5)
 * What it refuses by name: a filter, a .try given by labels, data, generics, enums, and what else it does not know.
 * Structs are read from dev6: a class that extends System.ValueType, and the type valuetype Name.
 *
 * Two passes.  The first gives every instruction its address (the length of an instruction follows from its opcode, so
 * nothing moves).  The second writes the operands, when every method and every label is known.
 *
 * Tokens are given as the metadata tables give them (II.22): 06 a method of the program, 0A a method of another assembly,
 * 70 a string, 01 a type of another assembly, 02 a type of the program, 04 a field.
 */
::requires "CilCore.cls"
::requires "InstructionSet.cls"
::options digits 45

/* A line of a method that the first pass kept for the second. */
::class CilSourceLine public
::constant module_version "0.1-dev26"
::constant module_lastChanged "2027-01-01"
::attribute number
::attribute mnemonic
::attribute rest
::attribute address
::attribute length
::attribute form
::attribute published
::method init
  expose number mnemonic rest address length form published
  use arg number,mnemonic,rest
  address=0; length=0; form=.nil; published=.nil

::class CilAssembler public
::constant module_version "0.1-dev26"
::constant module_lastChanged "2027-01-01"
::attribute instructionSet get
::attribute base                           /* where the first method lies */
::method init
  expose instructionSet base
  use arg instructionSet
  base=8192

::method assemble
  expose instructionSet base program lineNumber outsideByText stringByText typeByName fieldByName
  use arg source
  if source~isA(.string) then source=source~makearray
  program=.CilProgram~new
  program~source=source
  outsideByText=.directory~new; stringByText=.directory~new; typeByName=.directory~new; fieldByName=.directory~new
  lineNumber=0
  signal on syntax name refused
  work=self~readMethods(self~withoutComments(source))
  if program~methodList~items=0 then call fault "NO_METHOD","the source has no method","A method begins with .method and has its instructions between { and }."
  /* the addresses */
  here=base
  do w over work
    m=w[1]
    here=here+(4-here//4)//4
    m~address=here
    do l over w[2]
      l~address=here; here=here+l~length
    end
    m~codeSize=here-m~address
    if m~codeSize=0 then do
      if m~abstract then do; m~address=0; iterate; end      /* an abstract method has no body */
      lineNumber=m~line; call fault "EMPTY_METHOD",m~name "has no instruction","A method ends with ret."
    end
    program~symbols[m~name]=m~address; program~spaces[m~name]=""
    places=w[3]                                 /* a label was kept as the number of its line: now it is an address */
    do name over places~allIndexes
      k=places[name]
      if k>w[2]~items then places[name]=m~address+m~codeSize
      else places[name]=w[2][k]~address
    end
    do c over w[4]                                /* the exception clauses: the numbers of lines become addresses too */
      at=.array~new
      do k=2 to 5
        if c[k]>w[2]~items then at~append(m~address+m~codeSize); else at~append(w[2][c[k]]~address)
      end
      type=""
      if c[1]=="catch" then do
        type=self~type(c[6])
        if type~left(1)=="?" then if program~classes~hasIndex(c[6]~strip) then type="class" c[6]~strip
        if type~left(6)\=="class " then do; lineNumber=m~line; call fault "BAD_SOURCE","catch" c[6]": a catch takes a class","Write it with its assembly: catch [mscorlib]System.Exception"; end
      end
      m~clauses~append(.CilClause~new(c[1],at[1],at[2],at[3],at[4],type))
    end
  end
  /* the bytes */
  image=""
  do w over work
    m=w[1]
    if m~codeSize=0 then iterate                  /* an abstract method: no bytes */
    image=image||copies("00"x,m~address-base-image~length)
    do l over w[2]
      lineNumber=l~number
      bytes=self~encode(m,l,w[3])
      image=image||bytes
      program~mark(l~address,l~number)
      a=.AsmLine~new(l~number,source[l~number])
      a~mnemonic=l~mnemonic; a~rest=l~rest; a~address=l~address; a~length=l~length; a~bytes=bytes; a~isCode=.true; a~group="method bodies/rx"
      program~listing~append(a)
    end
  end
  program~segments~append(.AsmSegment~new(base,image~length,"rx","the method bodies",image,copies("1",image~length)))
  if program~entryMethod==.nil then do
    lineNumber=0
    call fault "NO_ENTRY_POINT","no method has .entrypoint","Write .entrypoint in the method the program begins with."
  end
  program~entry=program~entryMethod~address; program~entryName=program~entryMethod~name
  return program
refused:
  co=condition("O"); f=faultFrom(co)
  if f~line=0 then do
    f~line=lineNumber
    if lineNumber>0 then f~source=source[lineNumber]~strip
  end
  raise syntax 93.900 array(f)

/* Comments go; a text in quotes stays as it is.  -> array of lines with the same numbers. */
::method withoutComments
  use arg source
  out=.array~new; inBlock=.false
  do n=1 to source~items
    l=source[n]; t=""; quote=""
    k=1
    do while k<=l~length
      c=l~subchar(k); two=l~substr(k,2)
      select
        when inBlock then do
          if two=="*/" then do; inBlock=.false; k=k+1; end
        end
        when quote\=="" then do
          t=t||c
          if c=="\" then do; t=t||l~subchar(k+1); k=k+1; end
          else if c==quote then quote=""
        end
        when c=='"' | c=="'" then do; quote=c; t=t||c; end
        when two=="//" then k=l~length
        when two=="/*" then do; inBlock=.true; k=k+1; end
        otherwise t=t||c
      end
      k=k+1
    end
    out[n]=t~translate(" ","09"x)~strip
  end
  return out

/* The first pass: the structure of the source.  -> array of (CilMethod, its lines, its labels) */
::method readMethods
  expose program lineNumber instructionSet
  use arg lines
  work=.array~new
  scopes=.array~new                           /* what each open { belongs to: N name, C name, M, S (read over) */
  gather=""; gatherLine=0; gatherUntil=""
  waitsFor=""                                 /* a header that still waits for its { */
  waitName=""
  method=.nil; body=.nil; labels=.nil; skipDepth=0
  blocks=.array~new; opening=""; tries=.directory~new; clauses=.array~new      /* the exception blocks of the method that is read */
  tokenOfMethod=0
  do n=1 to lines~items
    lineNumber=n
    l=lines[n]
    if l=="" then iterate
    if skipDepth>0 then do                     /* inside a block that is read over */
      skipDepth=skipDepth+self~braces(l)
      iterate
    end
    if gatherUntil\=="" then do                /* a statement that runs over several lines */
      gather=gather l
      if \self~complete(gather,gatherUntil) then iterate
      l=gather~strip; gather=""; lineNumber=gatherLine
      done=gatherUntil; gatherUntil=""
    end
    else done=""
    parse var l first rest
    select
      when waitsFor=="S" & l~left(1)=="{" then do      /* the block of .assembly and its kind */
        waitsFor=""
        skipDepth=self~braces(l)
      end
      when opening\=="" & l=="{" then do          /* the block of .try, catch, finally or fault begins */
        blocks~append(.array~of(opening~word(1),body~items+1,opening~subword(2))); opening=""
      end
      when blocks~items>0 & l~left(1)=="}" then do   /* and ends: a handler with the .try before it makes a clause */
        if l\=="}" then call fault "BAD_SOURCE","after the } of an exception block stands" l~substr(2)~strip,"Write the } on a line of its own, as ildasm does."
        b=blocks~remove(blocks~items); depth=blocks~items
        if b[1]=="try" then tries[depth]=.array~of(b[2],body~items+1)
        else do
          t=tries[depth]
          if t==.nil then call fault "BAD_SOURCE",b[1] "has no .try block before it"
          clauses~append(.array~of(b[1],t[1],t[2],b[2],body~items+1,b[3]))
        end
      end
      when l=="{" & waitsFor\=="" then do
        scopes~append(waitsFor waitName)
        if waitsFor=="C" then self~declareClass(scopes,classHead)
        waitsFor=""
      end
      when l=="}" | l~left(1)=="}" then do
        if scopes~items=0 then call fault "BAD_SOURCE","} closes nothing"
        s=scopes~remove(scopes~items)
        if s~word(1)=="M" then do
          if blocks~items>0 | opening\=="" then call fault "BAD_SOURCE","the method" method~name "ends inside an exception block"
          work~append(.array~of(method,body,labels,clauses)); method=.nil
        end
      end
      when method\==.nil then do
        /* ---- inside a method ---- */
        select
          when first==".entrypoint" then do
            if program~entryMethod\==.nil then call fault "TWO_ENTRY_POINTS",".entrypoint in" method~name "and in" program~entryMethod~name
            program~entryMethod=method
          end
          when first==".maxstack" then do
            if \rest~strip~datatype("W") then call fault "BAD_SOURCE",".maxstack needs a number"
            method~maxStack=rest~strip
          end
          when first==".locals" then do
            if done=="" then if \self~complete(l,")") then do; gather=l; gatherLine=n; gatherUntil=")"; iterate; end
            self~readLocals(method,rest)
          end
          when wordpos(first,".custom .param .line .language")>0 then do
            if done=="" then if l~pos("(")>0 then if \self~complete(l,")") then do; gather=l; gatherLine=n; gatherUntil=")"; iterate; end
          end
          when wordpos(first,".try catch finally fault")>0 then do
            parse var rest rest "{" more
            if l~pos("{")>0 & more~strip\=="" then call fault "BAD_SOURCE","after the { of" first "stands" more~strip,"Write the instructions on the lines after it."
            if first==".try" then do
              if rest~strip\=="" then call fault "NOT_MODELLED",".try with labels (.try A to B catch ...)","Write the blocks: .try { } catch Type { }"
              opening="try"
            end
            else opening=first rest~strip
            if first=="catch" then if rest~strip=="" then call fault "BAD_SOURCE","catch needs the type it takes"
            if l~pos("{")>0 then do; blocks~append(.array~of(opening~word(1),body~items+1,opening~subword(2))); opening=""; end
          end
          when wordpos(first,"filter .override .vtentry .export .data .emitbyte")>0 then call fault "NOT_MODELLED",first "in a method","A filter is read from a compiled assembly; data in methods comes in a later release."
          otherwise
            if done=="" then if l~pos("ldstr")=0 then if l~countstr("(")>l~countstr(")") then do      /* an operand that goes on in the next line */
              gather=l; gatherLine=n; gatherUntil=")"; iterate
            end
            do while first~right(1)==":" & first~length>1          /* labels */
              name=first~left(first~length-1)
              if labels~hasIndex(name) then call fault "DUPLICATE_LABEL","the label" name "is in" method~name "twice"
              labels[name]=body~items+1
              parse var rest first rest
            end
            if first=="" then iterate
            if first~left(1)=="." then if \instructionSet~isKnown(first) then call fault "NOT_MODELLED","the directive" first "in a method"
            p=instructionSet~published(first)
            if p==.nil then call fault "UNKNOWN_INSTRUCTION",first "is not in the published set of CIL",instructionSet~suggest(first)
            s=.CilSourceLine~new(lineNumber,first,rest~strip)
            s~published=p; s~form=p~forms[1]
            s~length=self~lengthOf(p,rest)
            body~append(s)
        end
      end
      when wordpos(first,".assembly .module .corflags .imagebase .file .stackreserve .subsystem .custom .mresource .hash .ver .publickey .publickeytoken .permissionset .line .language")>0 then do
        if l~pos("{")>0 then skipDepth=self~braces(l)
        else if first==".assembly" then waitsFor="S"
        else if l~pos("(")>0 then if \self~complete(l,")") then do; gather=l; gatherLine=n; gatherUntil=")"; iterate; end
      end
      when first==".namespace" then do
        parse var rest name "{" .
        waitsFor="N"; waitName=name~strip~strip("B","'")
        if l~pos("{")>0 then do; scopes~append(waitsFor waitName); waitsFor=""; end
      end
      when first==".class" then do
        if done=="" then if l~pos("{")=0 then do
          if lines[n+1]\==.nil then if lines[n+1]~left(1)\=="{" then do; gather=l; gatherLine=n; gatherUntil="{"; iterate; end
        end
        parse var rest head "{" .
        if head~pos("<")>0 then call fault "NOT_MODELLED","a generic class","Generics come in a later release."
        classHead=head~space(1)
        parse var head head " extends " .
        parse var head head " implements " .
        name=head~word(head~words)~strip("B","'")
        if head~wordpos("interface")>0 | head~wordpos("value")>0 | head~wordpos("enum")>0 then nop      /* its methods are read; making an object of it is refused when the program runs */
        waitsFor="C"; waitName=name
        if l~pos("{")>0 then do; scopes~append(waitsFor waitName); self~declareClass(scopes,classHead); waitsFor=""; end
      end
      when first==".field" then self~declareField(self~owner(scopes),rest)
      when first==".method" then do
        if done=="" then if l~pos("{")=0 then do
          if lines[n+1]\==.nil then if lines[n+1]~left(1)\=="{" then do; gather=l; gatherLine=n; gatherUntil="{"; iterate; end
        end
        parse var rest head "{" .
        tokenOfMethod=tokenOfMethod+1
        method=self~readHeader(head,self~owner(scopes),tokenOfMethod)
        method~line=lineNumber
        do other over program~methodList
          if other~signature==method~signature then call fault "DUPLICATE_METHOD",method~signature "is in the source twice"
        end
        program~methods[method~token]=method; program~methodList~append(method)
        body=.array~new; labels=.directory~new
        blocks=.array~new; opening=""; tries=.directory~new; clauses=.array~new
        waitsFor="M"; waitName=""
        if l~pos("{")>0 then do
          waitsFor=""
          if l~substr(l~pos("{")+1)~strip=="}" then do      /* { } on the line of the header: a method without a body */
            work~append(.array~of(method,body,labels,clauses)); method=.nil
          end
          else scopes~append("M")
        end
      end
      when wordpos(first,".property .event .size .pack .data .vtfixup .typedef .interfaceimpl")>0 then call fault "NOT_MODELLED","the directive" first,"Methods, classes and namespaces are read."
      otherwise call fault "BAD_SOURCE","this line is not understood outside a method:" l
    end
  end
  lineNumber=0
  if scopes~items>0 | method\==.nil then call fault "BAD_SOURCE","the source ends inside a block: a } is missing"
  return work
/* A class is opened: what it extends and implements (II.10.1). */
::method declareClass
  expose program
  use arg scopes,head
  name=self~owner(scopes)
  if program~classes~hasIndex(name) then call fault "DUPLICATE_CLASS","the class" name "is in the source twice"
  c=.CilClass~new(name)
  parse var head before " extends " after
  if after=="" then parse var head before " implements " .
  c~isInterface=(before~wordpos("interface")>0); c~abstract=(before~wordpos("abstract")>0); c~beforeFieldInit=(before~wordpos("beforefieldinit")>0)
  parse var head . " extends " parent " implements " .
  parse var head . " implements " list
  parent=self~className(parent)
  if parent=="" then if \c~isInterface then parent="System.Object"
  c~parent=parent
  do i over self~split(list)
    c~interfaces~append(self~className(i))
  end
  if parent=="System.Enum" then call fault "NOT_MODELLED","the enum" name "in source","Classes, interfaces and structs are read from source. An enum of a compiled program (a .dll or .exe) is read."
  c~isValueType=(parent=="System.ValueType")   /* a struct (dev6): its methods get a pointer to the value */
  program~classes[name]=c
::method className                         /* a class as written after extends or implements -> its name */
  use arg text
  text=text~space(1)
  if text~left(6)=="class " then text=text~substr(7)
  if text~left(1)=="[" then parse var text "]" text
  return text~strip("B","'")
/* .field [attributes] type name: a field of the class that is open (II.16). */
::method declareField
  expose program fieldByName
  use arg owner,rest
  if owner=="" then call fault "NOT_MODELLED","a field outside a class","Fields of classes are read."
  rest=rest~space(1)
  if rest~left(1)=="[" then parse var rest "]" rest          /* [offset] of an explicit layout */
  parse var rest rest " = " .                                  /* the value of a constant */
  parse var rest rest " at " .
  rest=rest~strip
  attributes="public private family assembly famandassem famorassem privatescope static initonly literal notserialized specialname rtspecialname"
  static=(rest~wordpos("static")>0); literal=(rest~wordpos("literal")>0)
  do while rest\=="" & wordpos(rest~word(1),attributes)>0
    rest=rest~subword(2)
  end
  if rest~words<2 then call fault "BAD_SOURCE",".field needs a type and a name"
  name=rest~word(rest~words)~strip("B","'")
  type=self~type(rest~subword(1,rest~words-1))
  key=owner"::"name
  if fieldByName~hasIndex(key) then call fault "DUPLICATE_FIELD","the field" key "is in the source twice"
  t=67108864+fieldByName~items+1                 /* 04000000: the Field table */
  fieldByName[key]=t; program~fields[t]=key
  if literal then return
  f=.CilField~new(owner,name,type,static,t)
  program~fieldInfo[t]=f; program~classes[owner]~fields~append(f)
::method braces                            /* how much deeper a line leaves the source */
  use arg l
  return l~countstr("{")-l~countstr("}")
::method complete                          /* does the gathered text have what closes it? */
  use arg text,closer
  if closer=="{" then return text~pos("{")>0
  return text~countstr("(")>0 & text~countstr("(")<=text~countstr(")")
::method owner                             /* the name of the class the scopes say: Namespace.Class/Nested */
  use arg scopes
  space=""; class=""
  do s over scopes
    parse var s kind name
    if kind=="N" then space=space"."name
    if kind=="C" then do
      if class=="" then class=name; else class=class"/"name
    end
  end
  space=space~strip("L",".")
  if class=="" then return ""
  if space=="" then return class
  if class~pos(".")>0 then return class            /* ilasm writes the namespace in the name of the class */
  return space"."class

/* ".method" attributes ReturnType Name(parameters) cil managed */
::method readHeader
  expose program
  use arg head,owner,number
  close=head~lastPos(")")
  if close=0 then call fault "BAD_SOURCE","a method needs its parameters in ( )"
  open=self~opens(head,close)
  params=head~substr(open+1,close-open-1)
  before=head~left(open-1)~space(1)
  after=head~substr(close+1)~space(1)
  if after~wordpos("native")>0 | after~wordpos("runtime")>0 | before~pos("pinvokeimpl")>0 then call fault "NOT_MODELLED","a method that is not CIL ("after")","Methods written in CIL are read."
  if before~pos("<")>0 then call fault "NOT_MODELLED","a generic method","Generics come in a later release."
  name=before~word(before~words)~strip("B","'")
  words=before~subword(1,before~words-1)
  attributes="public private family assembly famandassem famorassem privatescope hidebysig static final virtual abstract specialname rtspecialname newslot strict instance explicit default vararg reqsecobj"
  static=(words~wordpos("static")>0); flags=words
  do while words\=="" & wordpos(words~word(1),attributes)>0
    words=words~subword(2)
  end
  if words=="" then call fault "BAD_SOURCE","the method" name "has no return type"
  m=.CilMethod~new(name)
  if owner\=="" then m~name=owner"::"name
  m~token=100663296+number                     /* 06000000: the MethodDef table */
  m~returnType=self~type(words)
  if owner\=="" then if \static then do
    m~hasThis=.true
    isValue=.false
    if program~classes~hasIndex(owner) then isValue=program~classes[owner]~isValueType
    if isValue then m~argTypes~append("valuetype" owner"&")
    else m~argTypes~append("class" owner)
    m~argNames~append("this")
  end
  kinds=.array~new
  do p over self~split(params)
    r=self~typeAndName(p)
    m~argTypes~append(r[1]); m~argNames~append(r[2]); kinds~append(self~typeText(r[1]))
  end
  m~signature=m~name"("kinds~toString("L",",")")"
  m~owner=owner; m~shortSignature=name"("kinds~toString("L",",")")"
  m~static=(owner=="" | static); m~virtual=(flags~wordpos("virtual")>0); m~newSlot=(flags~wordpos("newslot")>0); m~abstract=(flags~wordpos("abstract")>0); m~open=(flags~wordpos("private")=0)
  if owner\=="" then self~classOf(owner)~methods~append(m)
  return m
::method classOf
  expose program
  use arg owner
  c=program~classes[owner]
  if c==.nil then call fault "INTERNAL_ERROR","the class" owner "was not declared"
  return c
::method opens                             /* the ( that belongs to the ) at this place */
  use arg text,close
  depth=0
  do k=close to 1 by -1
    c=text~subchar(k)
    if c==")" then depth=depth+1
    if c=="(" then do
      depth=depth-1
      if depth=0 then return k
    end
  end
  call fault "BAD_SOURCE","a ) has no ( before it"
::method split                             /* at commas outside ( ) and [ ] */
  use arg text
  out=.array~new; depth=0; one=""
  do k=1 to text~length
    c=text~subchar(k)
    if c=="(" | c=="[" then depth=depth+1
    if c==")" | c=="]" then depth=depth-1
    if c=="," & depth=0 then do; out~append(one~strip); one=""; end
    else one=one||c
  end
  if one~strip\=="" then out~append(one~strip)
  return out
::method type                              /* a type as written -> the name this flavour has for it; "?text" when it has none */
  use arg text
  text=text~space(1)
  do while text~left(1)=="[" & text~pos("]")>0 & wordpos(text~left(text~pos("]")),"[in] [out] [opt]")>0
    text=text~substr(text~pos("]")+1)~strip
  end
  array=""
  if text~right(2)=="[]" then if text~left(1)=="[" | text~left(6)=="class " | text~left(10)=="valuetype " then do
    array="[]"; text=text~left(text~length-2)~strip
  end
  marked=.false; word="class"
  if text~left(6)=="class " then do; marked=.true; text=text~substr(7)~strip; end
  else if text~left(10)=="valuetype " then do; marked=.true; word="valuetype"; text=text~substr(11)~strip; end
  if marked | text~left(1)=="[" then do          /* class [mscorlib]System.String, [mscorlib]System.Int32: the name without its assembly */
    full=text
    if full~left(1)=="[" then parse var full "]" full
    if full~words\=1 then return "?"text||array
    known="System.SByte int8 System.Byte uint8 System.Int16 int16 System.UInt16 uint16 System.Char char System.Boolean bool System.Int32 int32 System.UInt32 uint32 System.Int64 int64 System.UInt64 uint64 System.String string System.Object object System.IntPtr native_int System.UIntPtr native_uint System.Single float32 System.Double float64"
    p=wordpos(full,known)
    if p>0 then return known~word(p+1)~translate(" ","_")||array
    return word full||array                      /* valuetype Point: a struct (dev6) */
  end
  t=cilTypeName(text)
  if t=="" then return "?"text
  return t
::method typeText
  use arg t
  if t~left(1)=="?" then return t~substr(2)
  return t
::method typeAndName                       /* "int32 n" -> (int32, n) */
  use arg text
  text=text~space(1)
  whole=self~type(text)
  if whole~left(1)\=="?" | text~words=1 then return .array~of(whole,"")
  name=text~word(text~words)
  return .array~of(self~type(text~subword(1,text~words-1)),name~strip("B","'"))
::method readLocals
  use arg m,rest
  rest=rest~strip
  if rest~word(1)=="init" then do; m~initLocals=.true; rest=rest~subword(2); end
  if rest~left(1)\=="(" | rest~right(1)\==")" then call fault "BAD_SOURCE",".locals needs its variables in ( )"
  do p over self~split(rest~substr(2,rest~length-2))
    if p~left(1)=="[" then do                  /* [0] int32 V_0: the number ilasm writes */
      parse var p "[" k "]" other
      if k~datatype("W") then p=other~strip
    end
    r=self~typeAndName(p)
    m~localTypes~append(r[1]); m~localNames~append(r[2])
  end
/* The length of an instruction: its opcode and its operand.  Only switch depends on what is written. */
::method lengthOf
  use arg p,rest
  f=p~forms[1]
  parse value f~encoding with code ":" .
  n=code~words
  k=f~operandText
  select
    when k=="" then return n
    when k=="switch" then return n+4+4*self~split(self~inParentheses(rest,"switch"))~items
    when k=="num:uint8" | k=="num:int8" | k=="target:int8" then return n+1
    when k=="num:uint16" then return n+2
    when k=="num:int64" | k=="num:float64" then return n+8
    otherwise return n+4
  end
::method inParentheses
  use arg text,what
  text=text~strip
  if text~left(1)\=="(" | text~right(1)\==")" then call fault "BAD_OPERAND",what "needs its operand in ( )"
  return text~substr(2,text~length-2)

/* ---------- the second pass: one instruction -> its bytes ---------- */
::method encode
  expose program
  use arg m,l,labels
  f=l~form
  parse value f~encoding with code ":" .
  bytes=x2c(code~space(0))
  k=f~operandText; rest=l~rest
  if k=="" then do
    if rest\=="" then call fault "BAD_OPERAND",l~mnemonic "takes no operand, and the line has" rest
    return bytes
  end
  if rest=="" then call fault "BAD_OPERAND",l~mnemonic "needs an operand:" k
  next=l~address+l~length
  select
    when k=="num:uint8" | k=="num:uint16" then do
      size=k~substr(9)%8
      v=self~variable(m,l,rest)
      if v<0 | v>=256**size then call fault "OPERAND_RANGE",l~mnemonic rest": the number" v "does not fit in" size "byte(s)","The form without .s takes a number of 2 bytes."
      return bytes||d2c(v,size)~reverse
    end
    when k=="num:int8" | k=="num:int32" | k=="num:int64" then do
      size=k~substr(8)%8
      v=self~number(rest)
      if v=="" then call fault "BAD_OPERAND",l~mnemonic "needs a number, and the line has" rest
      low=-(256**size)%2; high=256**size-1
      if size=1 then high=127                    /* ldc.i4.s: a signed byte */
      if v<low | v>high then call fault "OPERAND_RANGE",l~mnemonic rest": the number does not fit in" size "byte(s)"
      return bytes||d2c(wrap(v,size),size)~reverse
    end
    when k=="num:float32" | k=="num:float64" then do
      size=k~substr(10)%8
      t=rest~space(0)
      if t~left(1)=="(" & t~right(1)==")" then do
        h=t~substr(2,t~length-2)
        if h~length=2*size & h~datatype("X") then do
          /* ilasm makes a float64 of the four bytes of ldc.r4 and a float32 again, which makes a signalling NaN a quiet
             one: (9D 0A AC FF) is written as 9D 0A EC FF.  Seen in tests/witness/real_dotnet.rex, part F (dev7). */
          if size=4 then do
            v=x2c(h)~reverse~c2x~x2d
            if v%2**23//256=255 & v//2**23\=0 & v%2**22//2=0 then return bytes||(v+2**22)~d2c(4)~reverse
          end
          return bytes||x2c(h)
        end
      end
      /* a number in decimal (dev7): the nearest float64, and for ldc.r4 that float64 made a float32, which is what ilasm does */
      v=""
      if t~pos(".")>0 | t~upper~pos("E")>0 then if verify(t,"0123456789.+-eE")=0 then v=cilFloatParse(t,8)
      if v=="" | v=="NM" then call fault "BAD_OPERAND",l~mnemonic "needs a number with a point or an exponent (2.5, 1e10), or its" size "bytes as ilasm writes them: (18 2D 44 54 FB 21 09 40); the line has" rest
      if size=4 then v=.CilFloat~convert(v,8,4)
      return bytes||v~d2c(size)~reverse
    end
    when k=="target:int8" | k=="target:int32" then do
      size=k~substr(11)%8
      d=self~distance(m,l,rest~strip,labels,next)
      if size=1 then if d< -128 | d>127 then call fault "BRANCH_TOO_FAR",l~mnemonic rest": the target is" d "bytes away, and the short form reaches -128 to 127","Use" l~mnemonic~left(l~mnemonic~length-2)"."
      return bytes||d2c(wrap(d,size),size)~reverse
    end
    when k=="switch" then do
      targets=self~split(self~inParentheses(rest,"switch"))
      out=bytes||d2c(targets~items,4)~reverse
      do t over targets
        out=out||d2c(wrap(self~distance(m,l,t,labels,next),4),4)~reverse
      end
      return out
    end
    when k=="string" then return bytes||self~token4(self~stringToken(rest))
    when k=="method" then return bytes||self~token4(self~methodToken(l,rest))
    when k=="type" then return bytes||self~token4(self~typeToken(rest))
    when k=="field" then return bytes||self~token4(self~fieldToken(rest))
    when k=="token" then do                       /* ldtoken: a type; or the word field and a field (dev13) */
      if rest~word(1)=="field" then return bytes||self~token4(self~fieldToken(rest~subword(2)))
      if rest~word(1)=="method" then call fault "NOT_MODELLED","ldtoken of a method","ldtoken of a type and of a field are written."
      return bytes||self~token4(self~typeToken(rest))
    end
    otherwise call fault "NOT_MODELLED","the operand of" l~mnemonic "("k")","Tokens of methods, fields, types and strings are written."
  end
::method token4
  use arg t
  return d2c(t,4)~reverse
::method number                            /* text -> integer, or "" */
  use arg t
  t=t~strip; sign=1
  if t~left(1)=="-" then do; sign=-1; t=t~substr(2); end
  if t~left(2)~upper=="0X" then do
    h=t~substr(3)
    if h=="" | \h~datatype("X") | h~pos(" ")>0 then return ""
    return sign*x2d(h)
  end
  if t=="" | verify(t,"0123456789")>0 then return ""
  return sign*t
::method variable                          /* the number of an argument or a local variable: written, or by its name */
  use arg m,l,text
  text=text~strip
  v=self~number(text)
  if v\=="" then return v
  if l~mnemonic~pos("arg")>0 then do; names=m~argNames; word="argument"; end
  else do; names=m~localNames; word="local variable"; end
  text=text~strip("B","'")
  do k=1 to names~items
    if names[k]==text then return k-1
  end
  call fault "UNKNOWN_VARIABLE",m~name "has no" word "with the name" text,"It has:" names~toString("L",", ")
::method distance                          /* from the instruction that follows to a label, or the number that is written */
  use arg m,l,text,labels,next
  v=self~number(text)
  if v\=="" then return v
  if \labels~hasIndex(text) then call fault "UNKNOWN_LABEL",l~mnemonic "names the label" text", which" m~name "does not have","A label is in the method that uses it."
  return labels[text]-next
::method stringToken
  expose program stringByText
  use arg rest
  text=self~stringOf(rest)
  t=stringByText[text]
  if t==.nil then do
    t=1879048192+stringByText~items+1            /* 70000000: a user string */
    stringByText[text]=t; program~strings[t]=text
  end
  return t
::method stringOf                          /* "text" with the escapes of ilasm; parts may be joined with + */
  use arg rest
  rest=rest~strip; out=""
  if rest~left(1)\=='"' then call fault "BAD_OPERAND","ldstr needs a text in quotes","A text written as bytes (bytearray) is not read in this release."
  do forever
    k=2; done=.false
    do while k<=rest~length
      c=rest~subchar(k)
      if c=='"' then do; done=.true; leave; end
      if c=="\" then do
        k=k+1; e=rest~subchar(k)
        select
          when e=="n" then out=out||"0A"x
          when e=="t" then out=out||"09"x
          when e=="r" then out=out||"0D"x
          when e=="0" then out=out||"00"x
          when e=="a" then out=out||"07"x
          when e=="b" then out=out||"08"x
          when e=="f" then out=out||"0C"x
          when e=="v" then out=out||"0B"x
          when e=='"' | e=="\" | e=="'" | e=="?" then out=out||e
          otherwise call fault "BAD_OPERAND","the text has the escape \"e", which is not known"
        end
      end
      else out=out||c
      k=k+1
    end
    if \done then call fault "BAD_OPERAND","the text has no closing quote"
    rest=rest~substr(k+1)~strip
    if rest=="" then leave
    if rest~left(1)\=="+" then call fault "BAD_OPERAND","after the text stands" rest
    rest=rest~substr(2)~strip
    if rest~left(1)\=='"' then call fault "BAD_OPERAND","after + a text in quotes is needed"
  end
  return out
/* [instance] ReturnType [assembly]Type::Name(types)   or   ReturnType Name(types) */
::method methodToken
  expose program outsideByText
  use arg l,rest
  rest=rest~space(1)
  close=rest~lastPos(")")
  if close=0 then call fault "BAD_OPERAND",l~mnemonic "needs a method with its parameter types in ( )"
  open=self~opens(rest,close)
  kinds=.array~new
  do p over self~split(rest~substr(open+1,close-open-1))
    kinds~append(self~typeText(self~typeAndName(p)[1]))
  end
  before=rest~left(open-1)~space(1)
  if before~pos("<")>0 then call fault "NOT_MODELLED","a call of a generic method","Generics come in a later release."
  ref=before~word(before~words)
  words=before~subword(1,before~words-1)
  instance=(words~wordpos("instance")>0)
  do while words\=="" & wordpos(words~word(1),"instance explicit default vararg")>0
    words=words~subword(2)
  end
  if words=="" then call fault "BAD_OPERAND",l~mnemonic "needs the return type before the name of the method"
  returns=self~type(words)
  outside=(ref~left(1)=="[")
  if outside then parse var ref "]" ref
  parse var ref owner "::" name
  if name=="" then do; name=owner; owner=""; end
  name=name~strip("B","'")
  full=name; if owner\=="" then full=owner"::"name
  signature=full"("kinds~toString("L",",")")"
  if \outside then do
    do m over program~methodList
      if m~signature==signature then return m~token
    end
    if owner=="" | self~ownsClass(owner) then do
      near=""
      do m over program~methodList
        if m~name==full then near=near"," m~signature
      end
      if near\=="" then call fault "UNKNOWN_METHOD","the program has no method" signature,"It has:" near~substr(3)
      call fault "UNKNOWN_METHOD","the program has no method" signature,"A method of another assembly is written with its assembly: [mscorlib]System.Console::WriteLine(string)."
    end
  end
  key=instance returns signature
  t=outsideByText[key]
  if t==.nil then do
    t=167772160+outsideByText~items+1            /* 0A000000: the MemberRef table */
    outsideByText[key]=t
    program~outsideMethods[t]=.CilOutsideMethod~new(full,instance,returns,kinds,rest)
  end
  return t
::method ownsClass
  expose program
  use arg owner
  if program~classes~hasIndex(owner) then return .true
  do m over program~methodList
    parse value m~name with o "::" .
    if o==owner then return .true
  end
  return .false
::method typeToken
  expose program typeByName
  use arg rest
  name=self~type(rest)
  if name~left(1)=="?" then if program~classes~hasIndex(rest~strip) then do                          /* a class of the program by its bare name */
    name="class" rest~strip
    if program~classes[rest~strip]~isValueType then name="valuetype" rest~strip
  end
  t=typeByName[name]
  if t==.nil then do
    own=.false
    if name~left(6)=="class " then own=self~ownsClass(name~substr(7))
    if name~left(10)=="valuetype " then own=self~ownsClass(name~substr(11))
    if own then t=33554432+typeByName~items+2      /* 02000000: the TypeDef table; row 1 is <Module> */
    else t=16777216+typeByName~items+1             /* 01000000: the TypeRef table */
    typeByName[name]=t; program~types[t]=name
  end
  return t
::method fieldToken
  expose program fieldByName outsideByText
  use arg rest
  rest=rest~space(1)
  name=rest~word(rest~words)
  if name~pos("::")=0 then call fault "BAD_OPERAND","a field is written Type Class::name, and the line has" rest
  if name~left(1)=="[" then do                   /* a field of another assembly */
    parse var name "]" name
    t=outsideByText["field" name]
    if t==.nil then do
      t=167772160+outsideByText~items+1          /* 0A000000: the MemberRef table */
      outsideByText["field" name]=t; program~fields[t]=name
    end
    return t
  end
  t=fieldByName[name]
  if t==.nil then do
    parse var name owner "::" .
    have=""
    if program~classes~hasIndex(owner) then do f over program~classes[owner]~fields; have=have"," f~name; end
    if have=="" then call fault "UNKNOWN_FIELD","the program has no field" name,"A field is declared in its class: .field int32 count"
    call fault "UNKNOWN_FIELD","the program has no field" name,owner "has:" have~substr(3)
  end
  return t
