/* CilCore.cls - what the .NET flavour of oorexx_asm_machine keeps: values, the evaluation stack, frames, methods, programs.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * The flavour stands beside oorexx_asm_machine and changes nothing in it.  It uses the contracts of AsmMachineCore.cls:
 * a CPU is an AsmCpu, state changes only through set(), so every change is on the tape and a step can be taken back.
 *
 * Everything here that is kept in the state of a module is immutable: a value, a cell of the evaluation stack, a frame.
 * A change makes a new object and sets it.  That is what lets the tape put the old one back.
 *
 * Source: ECMA-335, 6th edition, Partition I (12.1: the types on the evaluation stack; 12.3: the method state),
 * Partition II (23.2.12: the types in a signature) and Partition III (1.5: the operand type tables; 1.6: implicit conversion).
 */
::requires "AsmMachineCore.cls"
::requires "AsmAssembler.cls"
::options digits 45
::requires "CilFloat.cls"

/* ---------- a value on the evaluation stack (I.12.1) ----------
 *   I4  int32            v is the signed number
 *   I8  int64            v is the signed number
 *   I   native int       v is the signed number; this machine has 8 bytes
 *   R4  float32          v is the IEEE 754 bit pattern as a whole number (dev7); arithmetic of two float32 is float32
 *   R8  float64          v is the bit pattern (dev7).  The stack type F of the standard is one of the two: the .NET
 *                        runtime keeps a float32 as float32 until it meets a float64, and so does the chip
 *   O   object reference v is the number of the object in the heap, 0 is null
 *   &   managed pointer  v is a CilPlace
 *   F   a method pointer (what ldftn gives), v is the token of the method (dev15)
 *   H   a handle of the runtime (what ldtoken gives), v is the metadata token (dev2)
 *   S   a value of a value type (a struct), v is a CilStruct (dev6)
 *   T   a struct that a constructor is filling: v is the key of the place; it is the struct when it is taken (dev6) */
::class CilValue public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute kind get
::attribute v get
::method init
  expose kind v
  use arg kind,v
::method bytes                             /* how many bytes its integer has */
  expose kind
  if kind=="I4" then return 4
  return 8
::method isInteger
  expose kind
  return kind=="I4" | kind=="I8" | kind=="I"
::method isFloat
  expose kind
  return kind=="R4" | kind=="R8"
::method floatBytes
  expose kind
  if kind=="R4" then return 4
  return 8
::method string
  expose kind v
  select
    when kind=="O" then if v=0 then return "null"; else return "object" v
    when kind=="&" then return "&"v~string
    when kind=="I4" then return "int32" v
    when kind=="I8" then return "int64" v
    when kind=="I" then return "native int" v
    when kind=="H" then return "handle 0x"d2x(v,8)
    when kind=="F" then return "method 0x"d2x(v,8)
    when kind=="S" then return v~string
    when kind=="R4" then return "float32" cilFloatText(v,4)
    when kind=="R8" then return "float64" cilFloatText(v,8)
    otherwise return kind v
  end
::method kindName
  expose kind v
  select
    when kind=="I4" then return "int32"
    when kind=="I8" then return "int64"
    when kind=="I" then return "native int"
    when kind=="R4" then return "float32"
    when kind=="R8" then return "float64"
    when kind=="O" then return "an object reference"
    when kind=="H" then return "a handle"
    when kind=="F" then return "a method pointer"
    when kind=="S" then return "a value of" v~typeName
    otherwise return "a managed pointer"
  end

/* Where a managed pointer points: a key in the state of a module, and the type that was declared for that place. */
/* A value of a value type (a struct): its type and its fields (dev6).  It never changes: with() gives a new one, which
   is what makes a struct a value: a copy is the same object until one of the two is changed. */
::class CilStruct public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute typeName get
::attribute fields get                     /* key -> CilValue; a field that was never stored is not there */
::method init
  expose typeName fields
  use arg typeName,fields=(.directory~new)
::method field
  expose fields
  use arg key
  return fields[key]
::method with
  expose typeName fields
  use arg key,value
  new=fields~copy; new[key]=value
  return .CilStruct~new(typeName,new)
::method baseName                          /* the type without its generic arguments */
  expose typeName
  parse var typeName name "<" .
  return name
::method string
  expose typeName fields
  t=""
  do k over fields~allIndexes~sort
    t=t k"="fields[k]~string
  end
  return typeName"{"t~strip"}"

::class CilPlace public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute module get
::attribute key get
::attribute type get
::attribute what get                       /* for a person: "local 2 of Program::Main" */
::attribute frame get                      /* the number of the frame it lies in, or 0: it lies in the heap */
::attribute parent get                     /* for a field of a struct: the place of the struct (dev6) */
::method init
  expose module key type what frame parent
  use arg module,key,type,what,frame=0,parent=.nil
/* What the place holds, or .nil when nothing was stored.  A field of a struct is read out of the struct. */
::method get
  expose module key type parent
  if parent==.nil then return module~at(key)
  s=parent~get
  if s==.nil then s=cilZero(parent~type)
  if s==.nil then return .nil
  v=s~v~field(key)
  if v==.nil then return cilZero(type)
  return v
/* A store.  A field of a struct: the struct with that field changed is stored where the struct is. */
::method put
  expose module key parent
  use arg value
  if parent==.nil then do; module~set(key,value); return; end
  s=parent~get
  if s==.nil then s=cilZero(parent~type)
  parent~put(.CilValue~new("S",s~v~with(key,value)))
::method string
  expose what
  return what

/* One cell of the evaluation stack.  The stack is the top cell, or .nil when it is empty. */
::class CilCell public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute value get
::attribute below get
::method init
  expose value below
  use arg value,below

/* A method that is running (I.12.3).  Its arguments and local variables are in the state of the CPU under its number. */
::class CilFrame public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute parent get
::attribute method get
::attribute number get                     /* 1 is the method the program began with; a number is never used twice */
::attribute depth get                      /* how many frames there are with this one */
::attribute returnPc get
::attribute callerStack get                /* the evaluation stack of the caller without the arguments */
::attribute callerDepth get
::attribute line get                       /* source line of the call */
::attribute callSite get                   /* the address of the instruction that called; -1 for the first method (dev5) */
::method init
  expose parent method number returnPc callerStack callerDepth line depth callSite
  use arg parent,method,number,returnPc,callerStack,callerDepth,line=0,depth=1,callSite=(-1)

/* A method of the program. */
/* One exception clause of a method (I.12.4.2, II.25.4.6) (dev5).  A range is from its start up to, not with, its end. */
::class CilClause public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute kind get                       /* catch, filter, finally, fault */
::attribute tryStart
::attribute tryEnd
::attribute handlerStart
::attribute handlerEnd
::attribute type                           /* of a catch: the type it takes */
::attribute filterStart                    /* of a filter: where its test begins */
::method init
  expose kind tryStart tryEnd handlerStart handlerEnd type filterStart
  use arg kind,tryStart,tryEnd,handlerStart,handlerEnd,type="",filterStart=0
::method protects
  expose tryStart tryEnd
  use arg a
  return a>=tryStart & a<tryEnd
::method handles
  expose handlerStart handlerEnd
  use arg a
  return a>=handlerStart & a<handlerEnd

/* A field of a class of the program (dev4). */
::class CilField public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute owner get                      /* the class that declares it */
::attribute name get
::attribute type
::attribute static get
::attribute token get
::attribute ofThread                       /* [ThreadStatic] (dev28) */
::method init
  expose owner name type static token ofThread
  use arg owner,name,type,static,token
  ofThread=.false
::method key                               /* what the heap keeps it under: an object has the fields of all the classes it comes from */
  expose owner name
  return owner"::"name

/* What an Async method of the surroundings gives: of which type the yield of its task is ("": none), the yield, the
   exception, and whether the task is complete at once (dev28). */
::class CilLater public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute type get
::attribute yield get
::attribute fault get
::attribute atOnce get
::method init
  expose type yield fault atOnce
  use arg type,yield,fault,atOnce

/* A class or an interface of the program (dev4). */
::class CilClass public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute name get
::attribute parent                         /* the name of the class it extends; "" for an interface */
::attribute interfaces                     /* the names it implements */
::attribute isInterface
::attribute abstract                       /* dev26 */
::attribute isValueType                    /* a struct or an enum (dev6) */
::attribute enumType                       /* for an enum: the integer type its values are kept as (II.14.3); else "" */
::attribute enumNames                      /* for an enum: its names with their values, (name, value) in the order of the program (dev7) */
::attribute enumFlags                      /* for an enum: it has System.FlagsAttribute, so a value can be several names */
::attribute beforeFieldInit                /* II.10.1.6: its initializer may run as late as the first use of a static field */
::attribute fields                         /* array of CilField */
::attribute later                          /* of the second assembly: where its methods are read when somebody asks for them, or .nil (dev30) */
::method methods                           /* array of CilMethod */
  expose methods
  if self~later\==.nil then self~arrive
  return methods
::method arrive private
  w=self~later; self~later=.nil
  w[1]~methodsOf(w[2],self,w[3],w[4])
::attribute generic                        /* how many types it takes itself (II.22.20); a class with its types takes none (dev23) */
::attribute hidden                         /* it has another name on .NET: its name is refused (dev24) */
::attribute template                       /* of a class with its types: the generic class it was made of */
::attribute types                          /*   and its types */
::attribute laidOut                        /* a struct with a layout of its own: [StructLayout] with Explicit, Pack or Size (dev31) */
::attribute ofTemplate                     /*   token of a method there -> the CilMethod here */
::method overrides                         /* "Interface::Method(types)" -> the CilMethod that implements it by name (II.22.27) */
  expose overrides
  if self~later\==.nil then self~arrive
  return overrides
::method init
  expose name parent interfaces isInterface beforeFieldInit fields methods overrides
  use arg name
  self~later=.nil; overrides=.directory~new
  parent=""; interfaces=.array~new; isInterface=.false; beforeFieldInit=.false; fields=.array~new; methods=.array~new
  self~abstract=.false; self~isValueType=.false; self~enumType=""; self~enumNames=.array~new; self~enumFlags=.false
  self~laidOut=.false; self~hidden=.false; self~generic=0; self~template=.nil; self~types=.nil; self~ofTemplate=.directory~new;
::method find                              /* its own method with this name and these parameter types, or .nil */
  use arg shortSignature
  do m over self~methods
    if m~shortSignature==shortSignature then return m
  end
  return .nil

::class CilMethod public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute name                           /* Type::Name, or Name for a global method */
::attribute token
::attribute address                        /* of its first instruction */
::attribute codeSize
::attribute maxStack
::attribute returnType                     /* "void" or a type */
::attribute argTypes                       /* array; the this pointer first, when it has one */
::attribute argNames
::attribute localTypes
::attribute localNames
::attribute initLocals
::attribute hasThis
::attribute signature                      /* its name with the types of its parameters: what a call names */
::attribute owner                          /* the class it belongs to, "" for a global method (dev4) */
::attribute shortSignature                 /* Name(types) without the class: what an override shares with what it overrides */
::attribute virtual
::attribute newSlot
::attribute abstract
::attribute open                           /* public (dev26) */
::attribute static
::attribute clauses                        /* array of CilClause, the innermost first as the file has them (dev5) */
::attribute line
::attribute generic                        /* how many types it takes itself (dev23) */
::attribute template                       /* of a copy with types: the method it was made of, .nil for all others */
::attribute types                          /*   the types of its own, or .nil */
::attribute job                            /*   what is needed to make its instructions; .nil: they are made */
::attribute shift                          /* what is added to the tokens in its instructions: 0, or that of the second assembly (dev24) */
::attribute standIn                        /* does it stand in for a member of the base library that has an object? (dev24) */
::attribute code                           /*   its instructions; those of the others lie in the memory */
::attribute boundaries                     /* directory: the addresses where an instruction begins */
::method init
  expose name token address codeSize maxStack returnType argTypes argNames localTypes localNames initLocals hasThis signature line boundaries
  use arg name
  token=0; address=0; codeSize=0; maxStack=8; returnType="void"; argTypes=.array~new; argNames=.array~new
  localTypes=.array~new; localNames=.array~new; initLocals=.false; hasThis=.false; signature=name; line=0; boundaries=.nil
  self~open=.true; self~owner=""; self~shortSignature=name; self~virtual=.false; self~newSlot=.false; self~abstract=.false; self~static=.true
  self~clauses=.array~new; self~generic=0; self~template=.nil; self~types=.nil; self~job=.nil; self~code=.nil; self~shift=0; self~standIn=.false
::method contains
  expose address codeSize
  use arg a
  return a>=address & a<address+codeSize

/* A method of another assembly, as a call names it. */
::class CilOutsideMethod public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute name get                       /* System.Console::WriteLine */
::attribute instance get
::attribute returnType get
::attribute paramTypes get
::attribute text get                       /* as the source wrote it */
::attribute methodTypes                    /* for a generic method: the types it is used with (II.22.29 MethodSpec) (dev6) */
::method init
  expose name instance returnType paramTypes text
  use arg name,instance,returnType,paramTypes,text
  self~methodTypes=.array~new; self~token=0; self~asked=.nil
::attribute token
::attribute asked                          /* what an object of the program is asked for: see CilProgram~asked (dev23) */
::method signature
  expose name paramTypes
  return name"("paramTypes~toString("L",",")")"

/* A program for the CIL chip: an AsmProgram with what the metadata of an assembly says. */
::class CilProgram public subclass AsmProgram
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::attribute methods                        /* token -> CilMethod */
::attribute methodList                     /* in the order of the source */
::attribute outsideMethods                 /* token -> CilOutsideMethod */
::attribute strings                        /* token -> text */
::attribute types                          /* token -> name of a type */
::attribute declaredTypes                  /* token of a TypeSpec -> its name with every enum by its name: what typeof gives (dev13) */
::attribute fields                         /* token -> Type::name */
::attribute classes                        /* name -> CilClass (dev4) */
::attribute fieldInfo                      /* token -> CilField (dev4) */
::attribute fieldData                      /* token -> the bytes a field begins with (II.22.18 FieldRVA): what an array is filled from (dev2) */
::attribute entryMethod
::attribute runtime                        /* the .NET runtime it is run as: its major version (dev8).  What depends on it: castRule */
::method init
  expose methods methodList outsideMethods strings types entryMethod
  self~variance=.directory~new; self~generics=.nil
  self~init:super
  self~image=.nil
  self~runtime=8
  methods=.directory~new; methodList=.array~new; outsideMethods=.directory~new; strings=.directory~new; types=.directory~new
  self~declaredTypes=.directory~new
  self~fields=.directory~new; self~fieldData=.directory~new; self~classes=.directory~new; self~fieldInfo=.directory~new
  entryMethod=.nil
  self~chip="cil"
/* ---- the runtime personality (dev8) ---- */
/* What a cast of a float to an integer gives when the integer cannot hold it.  The standard leaves it open (III.3.27);
   each .NET runtime lays it down, and they differ.  Measured (tests/assemblies/csharp11.cs):
     X64   .NET 8 and before, on x64: what the processor gives.  int and long: the smallest number.  uint: the low
           half of the long.  ulong: by way of the long, 2**63 taken off first for a large one.  The small types:
           the low bytes of the int.
     WIDE  .NET 9 and 10: int, uint, long and ulong stop at their ends and NaN is 0; the small types are the low
           bytes of that int.
     ALL   .NET 11: every integer type stops at its ends, and NaN is 0. */
::method castRule
  expose runtime
  if runtime>=11 then return "ALL"
  if runtime>=9 then return "WIDE"
  return "X64"
::method personality                       /* the name under which a run is journalled */
  expose runtime
  if runtime<=8 then return "net"runtime"-x64"
  return "net"runtime
/* ---- classes (dev4) ---- */
::method isA                               /* is a class this class, one it comes from, or one that implements this interface? */
  expose classes
  use arg name,target
  do while name\==""
    if name==target then return .true
    if name~right(1)==">" then if self~varies(name,target) then return .true
    c=classes[name]
    if c==.nil then if name~pos("`")>0 then do        /* a class that comes from List or Dictionary (dev37) */
      list=cilBaseInterfaces("class" name)
      if list\==.nil then do i over list; if i==target then return .true; if self~varies(i,target) then return .true; end
    end
    if c==.nil then do; name=cilBaseParent(name); iterate; end      /* a class of the base library: what it comes from */
    do i over c~interfaces
      if self~isA(i,target) then return .true
    end
    name=c~parent
  end
  return .false
/* I.8.7.1: IEnumerable<string> is an IEnumerable<object>, because T comes out of it and never goes in.  Such a parameter
   varies with classes only.  variance: template -> "+" out, "-" in, "." neither, one for each parameter (dev23) */
::attribute variance
::attribute image                          /* the CilImage it was read from, or .nil (dev37) */
::attribute generics                       /* the CilGenerics that makes the copies, or .nil */
::method varies
  expose variance
  use arg name,target
  if name~pos("`")=0 | target~pos("`")=0 then return .false
  if name~left(name~pos("`"))\==target~left(target~pos("`")) then return .false
  a=.CilTypeNames~split(name); b=.CilTypeNames~split(target)
  if a==.nil | b==.nil then return .false
  if a[1]\==b[1] then return .false
  how=variance[a[1]]
  if how==.nil then do
    p=wordpos(a[1]~substr(a[1]~lastPos(".")+1),"IEnumerable`1 IEnumerator`1 IReadOnlyList`1 IReadOnlyCollection`1 IComparable`1 IComparer`1 IEqualityComparer`1")
    if p=0 | a[1]~left(7)\=="System." then return .false
    how=word("+ + + + - - -",p)
  end
  do k=1 to a[2]~items
    x=a[2][k]; y=b[2][k]
    if x==y then iterate
    if \cilIsReference(x) | \cilIsReference(y) then return .false
    select
      when how~substr(k,1)=="+" then if \self~goesInto(x,y) then return .false
      when how~substr(k,1)=="-" then if \self~goesInto(y,x) then return .false
      otherwise return .false
    end
  end
  return .true
/* is every object of the class type x also one of type y? */
::method goesInto
  use arg x,y
  if x==y | y=="object" then return .true
  if x=="object" then return .false
  if x~right(2)=="[]" & y~right(2)=="[]" then do
    x=x~left(x~length-2); y=y~left(y~length-2)
    if \cilIsReference(x) | \cilIsReference(y) then return x==y
    return self~goesInto(x,y)
  end
  if x~left(6)=="class " & y~left(6)=="class " then if self~isA(x~substr(7),y~substr(7)) then return .true
  if y~left(6)\=="class " then return .false
  list=cilBaseInterfaces(x)
  if list==.nil then return .false
  do i over list; if i==y~substr(7) then return .true; if self~varies(i,y~substr(7)) then return .true; end
  return .false
/* The type a place has for a named type: an enum is kept as its integer type; every other type is itself (dev6). */
::method storageOf
  expose classes
  use arg type
  if type~left(10)\=="valuetype " then return type
  c=classes[type~substr(11)]
  if c==.nil then do                           /* an enum of the base library becomes one of the program's classes when it is used (dev26) */
    c=cilBaseEnum(type~substr(11)); if c==.nil then return type
    classes[type~substr(11)]=c
  end
  if c~enumType=="" then return type
  return c~enumType
/* The text of a value of an enum, as Enum.ToString gives it.  Measured on the .NET runtime 8.0.34, 9.0.23, 10.0.16 and
   11.0.1, which all write the same (tests/assemblies/csharp12.cs):
   the name that has the value; without one the number.  An enum with [Flags]: the names whose bits make up the value,
   the largest taken first, written from the smallest, with ", " between; the number when bits are left over.
   A value that several names have (dev8): the runtime sorts the names by their values and then looks one up, so the
   name it writes is laid down by how it sorts and how it looks.  Both are done here as the runtime does them:
   enumSorted, and then the first place in the sorted names for up to 32 names, a search by halves for more;
   with [Flags] the last place.  -> the text; .nil when the sort is one that is not modelled (see enumSorted). */
::method enumText                          /* asFlags .true: as an enum with flags, whatever it is (the format F, dev13) */
  expose classes
  use arg name,v,asFlags=.nil
  c=classes[name]
  if asFlags==.nil then asFlags=c~enumFlags
  n=cilTypeBytes(c~enumType); u=wrap(v,n)
  number=u; if cilTypeSigned(c~enumType) then number=signed(u,n)
  sorted=self~enumSorted(name)
  if sorted==.nil then return .nil
  values=sorted[1]; names=sorted[2]; count=values~items
  if \asFlags then do
    if count<=32 then do k=1 to count
      if values[k]=u then return names[k]
    end
    else do                                    /* a search by halves, as SpanHelpers.BinarySearch does it */
      lo=0; hi=count-1
      do while lo<=hi
        mid=lo+(hi-lo)%2
        if values[mid+1]=u then return names[mid+1]
        if values[mid+1]<u then lo=mid+1
        else hi=mid-1
      end
    end
    return number
  end
  if u=0 then do
    if count>0 then if values[1]=0 then return names[1]
    return number
  end
  k=count                                      /* from the largest: one name that is the whole value */
  do while k>=1
    if values[k]=u then return names[k]
    if values[k]<u then leave
    k=k-1
  end
  rest=u; taken=""
  do while k>=1
    w=values[k]
    if k=1 & w=0 then leave
    has=.true
    do b=0 to 8*n-1
      if w%2**b//2=1 then if rest%2**b//2=0 then do; has=.false; leave; end
    end
    if has then do
      rest=rest-w
      if taken=="" then taken=names[k]; else taken=names[k]", "taken
    end
    k=k-1
  end
  if rest\=0 then return number
  return taken
/* The values of an enum (without a sign, as the runtime keeps them) and its names, sorted by value as the runtime
   sorts them -> array(values, names).  When the values are in order already nothing is moved.  Else it is the sort of
   System.Array for keys with items (IntroSort): 2 and 3 names by compare and swap, up to 16 by insertion, more by
   quicksort with the middle of three as the pivot.  It does not keep names with one value in their order, which is
   why the name of a value that several names have looks arbitrary and is not.  The heap sort it falls back to when
   the quicksort goes too deep is not modelled: -> .nil, and the text is refused by name. */
::method enumSorted
  expose classes
  use arg name
  c=classes[name]
  n=cilTypeBytes(c~enumType)
  keys=.array~new; items=.array~new; ordered=.true
  do pair over c~enumNames
    keys~append(wrap(pair[2],n)); items~append(pair[1])
    if keys~items>1 then if keys[keys~items]<keys[keys~items-1] then ordered=.false
  end
  if ordered then return .array~of(keys,items)
  depth=0; size=keys~items
  do while size>=1; depth=depth+1; size=size%2; end
  if \self~introSort(keys,items,1,keys~items,2*depth) then return .nil
  return .array~of(keys,items)
::method swapIfGreater
  use arg keys,items,a,b
  if keys[a]>keys[b] then self~swapPair(keys,items,a,b)
::method swapPair
  use arg keys,items,a,b
  if a=b then return
  k=keys[a]; keys[a]=keys[b]; keys[b]=k
  t=items[a]; items[a]=items[b]; items[b]=t
::method introSort                         /* keys[lo..hi] with their items; -> .false when it would need the heap sort */
  use arg keys,items,lo,hi,depthLimit
  size=hi-lo+1
  do while size>1
    if size<=16 then do
      if size=2 then do; self~swapIfGreater(keys,items,lo,hi); return .true; end
      if size=3 then do
        self~swapIfGreater(keys,items,lo,hi-1); self~swapIfGreater(keys,items,lo,hi); self~swapIfGreater(keys,items,hi-1,hi)
        return .true
      end
      do i=lo to hi-1                          /* insertion */
        k=keys[i+1]; t=items[i+1]; j=i
        do while j>=lo
          if \(k<keys[j]) then leave
          keys[j+1]=keys[j]; items[j+1]=items[j]; j=j-1
        end
        keys[j+1]=k; items[j+1]=t
      end
      return .true
    end
    if depthLimit=0 then return .false
    depthLimit=depthLimit-1
    middle=lo+(hi-lo)%2
    self~swapIfGreater(keys,items,lo,middle); self~swapIfGreater(keys,items,lo,hi); self~swapIfGreater(keys,items,middle,hi)
    pivot=keys[middle]
    self~swapPair(keys,items,middle,hi-1)
    left=lo; right=hi-1
    do while left<right
      left=left+1
      do while keys[left]<pivot; left=left+1; end
      right=right-1
      do while pivot<keys[right]; right=right-1; end
      if left>=right then leave
      self~swapPair(keys,items,left,right)
    end
    if left\=hi-1 then self~swapPair(keys,items,left,hi-1)
    if \self~introSort(keys,items,left+1,hi,depthLimit) then return .false
    hi=left-1; size=hi-lo+1
  end
  return .true
::method isEnum
  expose classes
  use arg type
  if type~left(10)\=="valuetype " then return .false
  c=classes[type~substr(11)]
  if c==.nil then return .false
  return c~enumType\==""
/* What a call of a method of the base library asks of an object of the program: array(the interface or class, the method
   with the types it has there): IComparable`1<class P>::CompareTo(!0) asks for CompareTo(class P) (dev23). */
::method asked
  use arg o
  if o~asked\==.nil then return o~asked
  at=o~name~lastPos("::"); owner=o~name~left(at-1); shown=.array~new
  s=.nil; if owner~pos("`")>0 then s=.CilTypeNames~split(owner)
  do t over o~paramTypes
    if s\==.nil then t=.CilTypeNames~put(t,s[2])
    tail=""
    if t~right(1)=="&" then do; tail="&"; t=t~left(t~length-1); end
    shown~append(self~storageOf(t)tail)
  end
  o~asked=.array~of(owner,o~name~substr(at+2)"("shown~toString("L",",")")")
  return o~asked
/* The method with which an object of class name implements a method of an interface (I.12.2): the first class from its
   own upward that says it implements the interface; there an implementation by name, else a method with that name and
   those types from there upward; and then what overrides that one.  .nil: none (dev23). */
::method implementation
  expose classes
  use arg name,interface,short,asked=.nil
  at=name; key=interface"::"short
  do while at\==""
    c=classes[at]
    if c==.nil then return .nil
    says=.false
    do i over c~interfaces until says; says=(i==interface); end
    if \says then do i over c~interfaces until says
      says=self~isA(i,interface)
      if says then if i~right(1)==">" then if self~varies(i,interface) then do        /* the same method, with the types the class has */
        if asked~isA(.CilMethod) then do
          token=classes[interface]~ofTemplate~index(asked)
          if token\==.nil then short=classes[i]~ofTemplate[token]~shortSignature
        end
        if asked~isA(.CilOutsideMethod) then short=self~asked(.CilOutsideMethod~new(i"::"asked~name~substr(asked~name~lastPos("::")+2),.true,"",asked~paramTypes,""))[2]
        key=i"::"short
      end
    end
    if says then do
      up=at
      if c~overrides[key]\==.nil then return c~overrides[key]
      do while up\==""
        c=classes[up]
        if c==.nil then leave
        m=c~find(short)
        if m\==.nil then if \m~static then do
          if m~virtual then return self~resolveVirtual(name,m)
          return m
        end
        up=c~parent
        if up\=="" then if classes[up]\==.nil then if classes[up]~overrides[key]\==.nil then return classes[up]~overrides[key]
      end
      return .nil
    end
    at=c~parent
  end
  return .nil
::method findUp                            /* the first method with this short signature, from a class upward; or .nil */
  expose classes
  use arg name,shortSignature
  do while name\==""
    c=classes[name]
    if c==.nil then return .nil
    m=c~find(shortSignature)
    if m\==.nil then if \m~static then return m
    name=c~parent
  end
  return .nil
/* callvirt (III.4.2, I.8.10.4): the method that an object of this class has in the place of the method that was named.
   From the class that declares it down to the class of the object, a virtual method with the same name and parameters
   takes its place; one that says newslot begins a place of its own, and the search ends.  -> CilMethod, or .nil for a
   method of an interface that no class on the way has. */
::method resolveVirtual
  expose classes
  use arg name,m
  if m~types\==.nil then self~generics~overridesOf(name,m)      /* dev23 */
  declaring=classes[m~owner]
  if declaring\==.nil then if declaring~isInterface then do
    r=self~implementation(name,m~owner,m~shortSignature,m)
    if r\==.nil then return r
    return self~defaultOf(name,m)
  end
  if \m~virtual then return m
  chain=.array~new
  do while name\=="" & name\==m~owner
    c=classes[name]
    if c==.nil then leave
    chain~append(c); name=c~parent
  end
  now=m
  do k=chain~items to 1 by -1
    r=chain[k]~find(m~shortSignature)
    if r==.nil then iterate
    if \r~virtual | r~static then iterate
    if r~newSlot then leave
    now=r
  end
  return now
/* The static method with which a class implements one of an interface (dev32), or .nil */
::method staticOf
  expose classes
  use arg name,face,short
  do while name\==""
    c=classes[name]; if c==.nil then return .nil
    if c~overrides[face"::"short]\==.nil then return c~overrides[face"::"short]
    m=c~find(short); if m\==.nil then if m~static then return m
    name=c~parent
  end
  return .nil
/* A method of an interface with a body of its own (II.12.2, default interface methods) that the class leaves as it is (dev32):
   that of the interface, or of the one interface below it that overrides it. */
::method defaultOf
  expose classes
  use arg name,m
  key=m~owner"::"m~shortSignature; have=.array~new; seen=.set~new; wait=.array~new
  do while name\==""
    c=classes[name]; if c==.nil then leave
    wait~appendAll(c~interfaces); name=c~parent
  end
  do while wait~items>0
    i=.CilTypeNames~bare(wait~delete(1)); if seen~hasIndex(i) then iterate
    seen~put(i); c=classes[i]; if c==.nil then iterate
    wait~appendAll(c~interfaces)
    if c~overrides[key]\==.nil then have~append(c)
  end
  best=.nil
  do c over have
    below=.false; do d over have; if d\==c then if self~isInterfaceOf(d,c~name) then below=.true; end
    if below then iterate
    if best\==.nil then call fault "NOT_MODELLED","two interfaces that both override" m~signature,".NET throws an AmbiguousImplementationException here."
    best=c
  end
  if best\==.nil then m=best~overrides[key]
  if m~abstract | m~codeSize=0 then return .nil
  return m
::method isInterfaceOf                     /* does the interface d extend, by any way, the one with this name? */
  expose classes
  use arg d,name
  do i over d~interfaces
    i=.CilTypeNames~bare(i); if i==name then return .true
    if classes[i]\==.nil then if self~isInterfaceOf(classes[i],name) then return .true
  end
  return .false
::method initializerOf                     /* the .cctor of a class, or .nil */
  expose classes
  use arg name
  c=classes[name]
  if c==.nil then return .nil
  return c~find(".cctor()")
::method methodAt                          /* the method an address lies in, or .nil; of methods that share their place, the first */
  expose methodList blocks indexed
  use arg a
  if \var("BLOCKS") then do; blocks=.directory~new; indexed=0; end
  do while indexed<methodList~items            /* a block of 256 bytes -> the methods that have a part of it (dev24) */
    indexed=indexed+1; m=methodList[indexed]
    if m~codeSize>0 then do b=m~address%256 to (m~address+m~codeSize-1)%256
      if blocks[b]==.nil then blocks[b]=.array~new
      blocks[b]~append(m)
    end
  end
  list=blocks[a%256]
  if list==.nil then return .nil
  do m over list
    if m~contains(a) then return m
  end
  return .nil

/* ---------- the types of a signature (II.23.2.12), as far as dev1 goes ---------- */
::routine cilTypeName public               /* a type as written -> its one name here, or "" when it is not known */
  use arg t
  t=t~space(1)
  select
    when t=="int8" | t=="sbyte" then return "int8"
    when t=="unsigned int8" | t=="uint8" | t=="byte" then return "uint8"
    when t=="int16" then return "int16"
    when t=="unsigned int16" | t=="uint16" then return "uint16"
    when t=="char" then return "char"
    when t=="bool" then return "bool"
    when t=="int32" then return "int32"
    when t=="unsigned int32" | t=="uint32" then return "uint32"
    when t=="int64" then return "int64"
    when t=="unsigned int64" | t=="uint64" then return "uint64"
    when t=="native int" then return "native int"
    when t=="native unsigned int" | t=="native uint" then return "native uint"
    when t=="float32" | t=="float64" then return t
    when t=="string" | t=="object" | t=="void" then return t
    otherwise nop
  end
  if t~right(1)=="&" then do                   /* a managed pointer to a place of that type */
    e=cilTypeName(t~left(t~length-1)~strip)
    if e=="" then return ""
    return e"&"
  end
  if t~right(2)=="[]" then do
    e=cilTypeName(t~left(t~length-2))
    if e=="" then return ""
    return e"[]"
  end
  if t~left(6)=="class " then if t~words=2 then return "class" t~word(2)
  if t~left(10)=="valuetype " then return ""
  return ""
::routine cilSystemName public             /* the class of the base library that a primitive type is */
  use arg t
  names="int8 System.SByte uint8 System.Byte int16 System.Int16 uint16 System.UInt16 char System.Char bool System.Boolean int32 System.Int32 uint32 System.UInt32 int64 System.Int64 uint64 System.UInt64 string System.String object System.Object"
  p=wordpos(t,names)
  if p=0 | p//2=0 then do
    if t=="float32" then return "System.Single"
    if t=="float64" then return "System.Double"
    if t=="native int" then return "System.IntPtr"
    if t=="native uint" then return "System.UIntPtr"
    return t
  end
  return names~word(p+1)
::routine cilTypeBytes public              /* bytes of an integer type, or 0 */
  use arg t
  select
    when t=="int8" | t=="uint8" | t=="bool" then return 1
    when t=="int16" | t=="uint16" | t=="char" then return 2
    when t=="int32" | t=="uint32" then return 4
    when t=="int64" | t=="uint64" | t=="native int" | t=="native uint" then return 8
    otherwise return 0
  end
::routine cilTypeSigned public
  use arg t
  return wordpos(t~translate("_"," "),"int8 int16 int32 int64 native_int")>0
::routine cilIsReference public
  use arg t
  return t=="string" | t=="object" | t~right(2)=="[]" | t~left(6)=="class "
/* A value from the stack goes into a place of a declared type (III.1.6): an integer is cut to the size of the place,
 * and what the place then gives back is the value as the stack has it. -> the value the place holds, or .nil: it does not fit. */
::routine cilStore public
  use arg value,type
  if type~right(1)=="&" then do
    if value~kind=="I" then if value~v=0 then return value      /* a null pointer: what C# stores in a ref field that is not set (dev31) */
    if value~kind\=="&" then return .nil
    want=type~left(type~length-1)
    if want~left(1)=="!" then return value        /* a pointer to a place of a generic type: the surroundings look at it */
    have=value~v~type
    if have\==want then do
      parse var have have "<" .                    /* a generic value type: the same type with other arguments written out */
      parse var want want "<" .
      if have\==want then return .nil
    end
    return value
  end
  if type~left(10)=="valuetype " & type~right(2)\=="[]" then do      /* a struct goes where a struct of that type is wanted (dev6) */
    if value~kind\=="S" then return .nil
    parse value type~substr(11) with want "<" .
    if value~v~baseName\==want then return .nil
    return value
  end
  if type=="float32" | type=="float64" then do     /* a float is cut or widened to the place (III.1.6) (dev7) */
    if \value~isFloat then return .nil
    n=4; if type=="float64" then n=8
    if value~floatBytes=n then return value
    return .CilValue~new("R"n,.CilFloat~convert(value~v,value~floatBytes,n))
  end
  if type~right(1)=="*" then do                 /* an unmanaged pointer: into a block, or null (dev31) */
    if value~kind=="&" | value~kind=="I" then return value
    return .nil
  end
  n=cilTypeBytes(type)
  if n>0 then do
    if value~kind=="&" & n=8 & type~left(6)=="native" then return value      /* a pointer into a block, kept as native int (dev31) */
    if \value~isInteger then return .nil
    if n=8 then do
      if value~kind=="I4" then do              /* int32 widens to native int by its sign (III.1.6); to int64 it does not */
        if type=="int64" | type=="uint64" then return .nil
        return .CilValue~new("I",value~v)
      end
      if type=="int64" | type=="uint64" then do; if value~kind\=="I8" then return .nil; return value; end
      if value~kind\=="I" then return .nil
      return value
    end
    if value~kind=="I8" then return .nil       /* int64 does not shrink without conv */
    raw=wrap(value~v,n)
    if cilTypeSigned(type) then return .CilValue~new("I4",signed(raw,n))
    if n=4 then return .CilValue~new("I4",signed(raw,4))      /* unsigned int32 is int32 on the stack: the same bits */
    return .CilValue~new("I4",raw)
  end
  if cilIsReference(type) then do
    if value~kind\=="O" then return .nil
    return value
  end
  return .nil
::routine cilZero public                   /* what a place of this type holds before anything is stored: .nil when dev1 has no such type */
  use arg type
  n=cilTypeBytes(type)
  if n=8 then do
    if type=="int64" | type=="uint64" then return .CilValue~new("I8",0)
    return .CilValue~new("I",0)
  end
  if n>0 then return .CilValue~new("I4",0)
  if type=="float32" then return .CilValue~new("R4",0)
  if type=="float64" then return .CilValue~new("R8",0)
  if cilIsReference(type) then return .CilValue~new("O",0)
  if type~right(1)=="*" then return .CilValue~new("I",0)
  if type~left(10)=="valuetype " then return .CilValue~new("S",.CilStruct~new(type~substr(11)))
  return .nil
/* The structs of the base library that the surroundings keep (dev11; System.Decimal from dev10).  A token of such a
   type does not say that it is a value type, so the name decides. */
::routine cilBaseStruct public
  use arg name
  return wordpos(name,"System.Decimal System.DateTime System.TimeSpan System.Guid")>0
/* A struct of the base library that the second assembly has (dev28): where a token names it, nothing says that it is one. */
::routine cilGuestStruct public
  use arg name
  return wordpos(name,"System.Text.Json.Utf8JsonReader System.Text.Json.JsonReaderOptions System.Text.Json.JsonWriterOptions System.Text.Json.Nodes.JsonNodeOptions System.Text.Json.JsonElement System.Text.Json.JsonElement/ArrayEnumerator System.Text.Json.JsonElement/ObjectEnumerator System.Text.Json.JsonProperty System.Text.Json.JsonDocumentOptions System.Text.RegularExpressions.ValueMatch System.Text.RegularExpressions.Regex/ValueMatchEnumerator System.Int128 System.UInt128 System.Numerics.BigInteger System.Collections.Immutable.ImmutableArray`1 System.Collections.Immutable.ImmutableArray`1/Enumerator System.Collections.Immutable.ImmutableList`1/Enumerator System.Collections.Immutable.ImmutableDictionary`2/Enumerator System.Collections.Frozen.FrozenDictionary`2/Enumerator System.Collections.Frozen.FrozenSet`1/Enumerator System.Threading.Lock/Scope System.HashCode System.Runtime.InteropServices.OSPlatform System.Span`1 System.ReadOnlySpan`1 System.Span`1/Enumerator System.ReadOnlySpan`1/Enumerator System.Memory`1 System.ReadOnlyMemory`1 System.Index System.Range System.ArraySegment`1 System.ArraySegment`1/Enumerator System.Text.SpanLineEnumerator System.MemoryExtensions/SpanSplitEnumerator`1 System.DateTimeOffset System.DateOnly System.TimeOnly System.Threading.CancellationToken System.Threading.CancellationTokenRegistration System.Threading.Tasks.ValueTask System.Threading.Tasks.ValueTask`1 System.Threading.Tasks.Sources.ManualResetValueTaskSourceCore`1 System.Runtime.CompilerServices.TaskAwaiter System.Runtime.CompilerServices.TaskAwaiter`1 System.Runtime.CompilerServices.ConfiguredTaskAwaitable System.Runtime.CompilerServices.ConfiguredTaskAwaitable/ConfiguredTaskAwaiter System.Runtime.CompilerServices.ConfiguredTaskAwaitable`1 System.Runtime.CompilerServices.ConfiguredTaskAwaitable`1/ConfiguredTaskAwaiter System.Runtime.CompilerServices.YieldAwaitable System.Runtime.CompilerServices.YieldAwaitable/YieldAwaiter System.Runtime.CompilerServices.ValueTaskAwaiter System.Runtime.CompilerServices.ValueTaskAwaiter`1 System.Runtime.CompilerServices.ConfiguredValueTaskAwaitable System.Runtime.CompilerServices.ConfiguredValueTaskAwaitable/ConfiguredValueTaskAwaiter System.Runtime.CompilerServices.ConfiguredValueTaskAwaitable`1 System.Runtime.CompilerServices.ConfiguredValueTaskAwaitable`1/ConfiguredValueTaskAwaiter System.Runtime.CompilerServices.ConfiguredAsyncDisposable System.Runtime.CompilerServices.ConfiguredCancelableAsyncEnumerable`1 System.Runtime.CompilerServices.AsyncTaskMethodBuilder System.Runtime.CompilerServices.AsyncTaskMethodBuilder`1 System.Runtime.CompilerServices.AsyncValueTaskMethodBuilder System.Runtime.CompilerServices.AsyncValueTaskMethodBuilder`1 System.Runtime.CompilerServices.AsyncVoidMethodBuilder System.Runtime.CompilerServices.AsyncIteratorMethodBuilder System.Threading.SpinWait System.Threading.Tasks.ParallelLoopResult")>0
/* The enums of the base library whose names this flavour knows (dev11) -> a CilClass, or .nil */
::routine cilBaseEnum public
  use arg name
  select case name
    when "System.DayOfWeek" then names="Sunday Monday Tuesday Wednesday Thursday Friday Saturday"
    when "System.Globalization.NumberStyles" then names="None AllowLeadingWhite AllowTrailingWhite AllowLeadingSign Integer AllowTrailingSign AllowParentheses AllowDecimalPoint AllowThousands Number AllowExponent Float AllowCurrencySymbol Currency Any AllowHexSpecifier HexNumber AllowBinarySpecifier BinaryNumber"
    when "System.Base64FormattingOptions" then names="None InsertLineBreaks"
    when "System.Globalization.DateTimeStyles" then names="None AllowLeadingWhite AllowTrailingWhite AllowInnerWhite AllowWhiteSpaces NoCurrentDateDefault AdjustToUniversal AssumeLocal AssumeUniversal RoundtripKind"      /* dev27 */
    when "System.Globalization.TimeSpanStyles" then names="None AssumeNegative"
    when "System.TypeCode" then names="Empty Object DBNull Boolean Char SByte Byte Int16 UInt16 Int32 UInt32 Int64 UInt64 Single Double Decimal DateTime String"      /* dev26 */
    when "System.Collections.Specialized.NotifyCollectionChangedAction" then names="Add Remove Replace Move Reset"      /* dev33 */
    when "System.IO.SeekOrigin" then names="Begin Current End"
    when "System.Globalization.UnicodeCategory" then names="UppercaseLetter LowercaseLetter TitlecaseLetter ModifierLetter OtherLetter NonSpacingMark SpacingCombiningMark EnclosingMark DecimalDigitNumber LetterNumber OtherNumber SpaceSeparator LineSeparator ParagraphSeparator Control Format Surrogate PrivateUse ConnectorPunctuation DashPunctuation OpenPunctuation ClosePunctuation InitialQuotePunctuation FinalQuotePunctuation OtherPunctuation MathSymbol CurrencySymbol ModifierSymbol OtherSymbol OtherNotAssigned"
    when "System.Text.RegularExpressions.RegexOptions" then names="None IgnoreCase Multiline ExplicitCapture Compiled Singleline IgnorePatternWhitespace RightToLeft ECMAScript CultureInvariant NonBacktracking"
    when "System.Text.RegularExpressions.RegexParseError" then names="Unknown AlternationHasTooManyConditions AlternationHasMalformedCondition InvalidUnicodePropertyEscape MalformedUnicodePropertyEscape UnrecognizedEscape UnrecognizedControlCharacter MissingControlCharacter InsufficientOrInvalidHexDigits QuantifierOrCaptureGroupOutOfRange UndefinedNamedReference UndefinedNumberedReference MalformedNamedReference UnescapedEndingBackslash UnterminatedComment InvalidGroupingConstruct AlternationHasNamedCapture AlternationHasComment AlternationHasMalformedReference AlternationHasUndefinedReference CaptureGroupNameInvalid CaptureGroupOfZero UnterminatedBracket ExclusionGroupNotLast ReversedCharacterRange ShorthandClassInCharacterRange InsufficientClosingParentheses ReversedQuantifierRange NestedQuantifiersNotParenthesized QuantifierAfterNothing InsufficientOpeningParentheses UnrecognizedUnicodeProperty"
    when "System.Text.Json.JsonValueKind" then names="Undefined Object Array String Number True False Null"      /* dev37 */
    when "System.Text.Json.JsonTokenType" then names="None StartObject EndObject StartArray EndArray PropertyName Comment String Number True False Null"      /* dev38 */
    when "System.Text.Json.JsonCommentHandling" then names="Disallow Skip Allow"
    when "System.Text.Json.JsonSerializerDefaults" then names="General Web Strict"
    when "System.Text.Json.Serialization.JsonIgnoreCondition" then names="Never Always WhenWritingDefault WhenWritingNull WhenWriting WhenReading"
    when "System.Text.Json.Serialization.JsonNumberHandling" then names="Strict AllowReadingFromString WriteAsString AllowNamedFloatingPointLiterals"
    when "System.UriKind" then names="RelativeOrAbsolute Absolute Relative"
    when "System.UriPartial" then names="Scheme Authority Path Query"
    when "System.UriHostNameType" then names="Unknown Basic Dns IPv4 IPv6"
    when "System.Threading.Channels.BoundedChannelFullMode" then names="Wait DropNewest DropOldest DropWrite"
    when "System.Threading.LazyThreadSafetyMode" then names="None PublicationOnly ExecutionAndPublication"
    when "System.MidpointRounding" then names="ToEven AwayFromZero ToZero ToNegativeInfinity ToPositiveInfinity"
    when "System.DateTimeKind" then names="Unspecified Utc Local"
    when "System.Data.ConnectionState" then names="Closed Open Connecting Executing Fetching Broken"      /* bits, not 0 to 5 (dev16) */
    when "System.Data.CommandType" then names="Text StoredProcedure TableDirect"      /* dev20, from here to IsolationLevel */
    when "System.Data.CommandBehavior" then names="Default SingleResult SchemaOnly KeyInfo SingleRow SequentialAccess CloseConnection"
    when "System.Data.SqlDbType" then names="BigInt Binary Bit Char DateTime Decimal Float Image Int Money NChar NText NVarChar Real UniqueIdentifier SmallDateTime SmallInt SmallMoney Text Timestamp TinyInt VarBinary VarChar Variant Xml Udt Structured Date Time DateTime2 DateTimeOffset"
    when "System.Threading.Tasks.TaskStatus" then names="Created WaitingForActivation WaitingToRun Running WaitingForChildrenToComplete RanToCompletion Canceled Faulted"      /* dev22 */
    when "System.Threading.Tasks.TaskCreationOptions" then names="None PreferFairness LongRunning AttachedToParent DenyChildAttach HideScheduler RunContinuationsAsynchronously"      /* dev28 */
    when "System.Threading.Tasks.TaskContinuationOptions" then names="None PreferFairness LongRunning AttachedToParent DenyChildAttach HideScheduler LazyCancellation RunContinuationsAsynchronously NotOnRanToCompletion NotOnFaulted OnlyOnCanceled NotOnCanceled OnlyOnFaulted OnlyOnRanToCompletion ExecuteSynchronously"
    when "System.Threading.Tasks.ConfigureAwaitOptions" then names="None ContinueOnCapturedContext SuppressThrowing ForceYielding"
    when "System.Threading.ThreadState" then names="Running StopRequested SuspendRequested Background Unstarted Stopped WaitSleepJoin Suspended AbortRequested Aborted"
    when "System.Threading.ThreadPriority" then names="Lowest BelowNormal Normal AboveNormal Highest"
    when "System.StringComparison" then names="CurrentCulture CurrentCultureIgnoreCase InvariantCulture InvariantCultureIgnoreCase Ordinal OrdinalIgnoreCase"      /* dev29 */
    when "System.StringSplitOptions" then names="None RemoveEmptyEntries TrimEntries"
    when "System.Threading.LockRecursionPolicy" then names="NoRecursion SupportsRecursion"
    when "System.Threading.EventResetMode" then names="AutoReset ManualReset"
    when "System.Threading.Tasks.Sources.ValueTaskSourceStatus" then names="Pending Succeeded Faulted Canceled"
    when "System.Threading.Tasks.Sources.ValueTaskSourceOnCompletedFlags" then names="None UseSchedulingContext FlowExecutionContext"
    when "System.Data.DataRowState" then names="Detached Unchanged Added Deleted Modified"      /* dev21 */
    when "System.Data.IsolationLevel" then names="Chaos ReadUncommitted ReadCommitted RepeatableRead Serializable Snapshot Unspecified"
    otherwise return .nil
  end
  c=.CilClass~new(name); c~parent="System.Enum"; c~isValueType=.true; c~enumType="int32"; c~enumFlags=.false
  a=.array~new
  do k=1 to names~words
    value=k-1
    if name=="System.Globalization.DateTimeStyles" then value=word("0 1 2 4 7 8 16 32 64 128",k)
    if name=="System.Globalization.NumberStyles" then value=word("0 1 2 4 7 8 16 32 64 111 128 167 256 383 511 512 515 1024 1027",k)
    if name=="System.Text.RegularExpressions.RegexOptions" then value=word("0 1 2 4 8 16 32 64 256 512 1024",k)
    if name=="System.Text.Json.Serialization.JsonNumberHandling" then value=word("0 1 2 4",k)
    if name=="System.TypeCode" & k=18 then value=18
    if name=="System.Data.ConnectionState" then value=word("0 1 2 4 8 16",k)
    if name=="System.Data.CommandType" then value=word("1 4 512",k)
    if name=="System.Data.CommandBehavior" then value=word("0 1 2 4 8 16 32",k)
    if name=="System.Data.SqlDbType" then value=word("0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 25 29 30 31 32 33 34",k)
    if name=="System.Threading.Tasks.TaskCreationOptions" then value=word("0 1 2 4 8 16 64",k)
    if name=="System.Threading.Tasks.TaskContinuationOptions" then value=word("0 1 2 4 8 16 32 64 65536 131072 196608 262144 327680 393216 524288",k)
    if name=="System.Threading.Tasks.ConfigureAwaitOptions" then value=word("0 1 2 4",k)
    if name=="System.Threading.ThreadState" then value=word("0 1 2 4 8 16 32 64 128 256",k)
    if name=="System.Data.DataRowState" then value=word("1 2 4 8 16",k)
    if name=="System.Data.IsolationLevel" then value=word("16 256 4096 65536 1048576 16777216 -1",k)
    a~append(.array~of(names~word(k),value))
  end
  c~enumNames=a
  if name=="System.Globalization.DateTimeStyles" | name=="System.Base64FormattingOptions" | name=="System.Globalization.NumberStyles" | name=="System.Data.CommandBehavior" | name=="System.Data.DataRowState" | wordpos(name,"System.Text.RegularExpressions.RegexOptions System.StringSplitOptions System.Threading.Tasks.TaskCreationOptions System.Threading.Tasks.TaskContinuationOptions System.Threading.Tasks.ConfigureAwaitOptions System.Threading.ThreadState")>0 then c~enumFlags=.true
  return c
/* The exception classes of the base library that this flavour knows, and what each comes from (dev5).
   -> the parent, "System.Object" for System.Exception, "" for a class that is not known. */
::routine cilBaseParent public
  use arg name
  t="System.Exception System.Object System.SystemException System.Exception System.ApplicationException System.Exception"
  t=t "System.ArithmeticException System.SystemException System.DivideByZeroException System.ArithmeticException System.OverflowException System.ArithmeticException"
  t=t "System.ArgumentException System.SystemException System.ArgumentNullException System.ArgumentException System.ArgumentOutOfRangeException System.ArgumentException"
  t=t "System.InvalidOperationException System.SystemException System.ObjectDisposedException System.InvalidOperationException"
  t=t "System.NotSupportedException System.SystemException System.NotImplementedException System.SystemException"
  t=t "System.NullReferenceException System.SystemException System.IndexOutOfRangeException System.SystemException System.InvalidCastException System.SystemException"
  t=t "System.FormatException System.SystemException System.ArrayTypeMismatchException System.SystemException System.StackOverflowException System.SystemException"
  t=t "System.Data.SqlClient.SqlException System.Data.Common.DbException Microsoft.Data.SqlClient.SqlException System.Data.Common.DbException"      /* dev16 */
  t=t "System.Data.Common.DbException System.Runtime.InteropServices.ExternalException System.Runtime.InteropServices.ExternalException System.SystemException"
  t=t "System.Data.SqlTypes.SqlNullValueException System.Data.SqlTypes.SqlTypeException System.Data.SqlTypes.SqlTypeException System.SystemException"
  t=t "System.Data.DataException System.SystemException System.Data.DuplicateNameException System.Data.DataException System.Data.NoNullAllowedException System.Data.DataException"      /* dev21 */
  t=t "System.TypeInitializationException System.SystemException System.Reflection.TargetInvocationException System.ApplicationException"      /* dev26 */
  t=t "System.MemberAccessException System.SystemException System.MissingMemberException System.MemberAccessException System.MissingMethodException System.MissingMemberException System.MissingFieldException System.MissingMemberException"
  t=t "System.Threading.LockRecursionException System.Exception System.Threading.SynchronizationLockException System.SystemException System.Threading.ThreadStateException System.SystemException System.Threading.SemaphoreFullException System.SystemException"      /* dev28 */
  t=t "System.TimeoutException System.SystemException System.Collections.Generic.KeyNotFoundException System.SystemException"
  t=t "System.NotFiniteNumberException System.ArithmeticException System.InvalidProgramException System.SystemException System.OutOfMemoryException System.SystemException"      /* dev33 */
  t=t "System.InsufficientMemoryException System.OutOfMemoryException System.RankException System.SystemException System.MethodAccessException System.MemberAccessException"
  t=t "System.FieldAccessException System.MemberAccessException System.TypeLoadException System.SystemException System.DllNotFoundException System.TypeLoadException"
  t=t "System.EntryPointNotFoundException System.TypeLoadException System.UnauthorizedAccessException System.SystemException System.AccessViolationException System.SystemException"
  t=t "System.DataMisalignedException System.SystemException System.CannotUnloadAppDomainException System.SystemException System.ContextMarshalException System.SystemException"
  t=t "System.InsufficientExecutionStackException System.SystemException System.Threading.Tasks.TaskSchedulerException System.Exception System.Threading.ThreadInterruptedException System.SystemException"
  t=t "System.Threading.BarrierPostPhaseException System.Exception System.Threading.AbandonedMutexException System.SystemException System.Threading.WaitHandleCannotBeOpenedException System.ApplicationException"
  t=t "System.IO.IOException System.SystemException System.IO.FileNotFoundException System.IO.IOException System.IO.DirectoryNotFoundException System.IO.IOException"
  t=t "System.IO.EndOfStreamException System.IO.IOException System.IO.PathTooLongException System.IO.IOException System.IO.DriveNotFoundException System.IO.IOException"
  t=t "System.IO.InvalidDataException System.SystemException System.Runtime.Serialization.SerializationException System.SystemException System.Reflection.AmbiguousMatchException System.SystemException"
  t=t "System.Reflection.TargetException System.ApplicationException System.Reflection.TargetParameterCountException System.ApplicationException System.Reflection.InvalidFilterCriteriaException System.ApplicationException"
  t=t "System.Security.VerificationException System.SystemException System.Security.Cryptography.CryptographicException System.SystemException System.Runtime.InteropServices.MarshalDirectiveException System.SystemException"
  t=t "System.Diagnostics.UnreachableException System.Exception System.Resources.MissingManifestResourceException System.SystemException"
  t=t "System.Text.EncoderFallbackException System.ArgumentException System.Text.DecoderFallbackException System.ArgumentException"      /* dev35 */
  p=wordpos(name,t)
  do while p>0 & p//2=0; p=wordpos(name,t,p+1); end
  if p=0 then return ""
  return t~word(p+1)
/* The text an exception of the base library has when it was made without one.  Each was read from the output of the
   .NET runtime 8.0.34 (tests/assemblies/csharp5.cs), and those of dev33 from csharp126.cs (.NET 10, 11) and csharp132.cs (8, 9).  "" for a class without a text of its own: it has that of its parent. */
::routine cilDefaultMessage public
  use arg name,as=10
  select
    when name=="System.IO.DirectoryNotFoundException" & as>=11 then return "Unable to find the specified directory."
    when name=="System.ArgumentException" then return "Value does not fall within the expected range."
    when name=="System.ArgumentNullException" then return "Value cannot be null."
    when name=="System.ArgumentOutOfRangeException" then return "Specified argument was out of the range of valid values."
    when name=="System.ArithmeticException" then return "Overflow or underflow in the arithmetic operation."
    when name=="System.DivideByZeroException" then return "Attempted to divide by zero."
    when name=="System.OverflowException" then return "Arithmetic operation resulted in an overflow."
    when name=="System.NotFiniteNumberException" then return "Number encountered was not a finite quantity."
    when name=="System.ArrayTypeMismatchException" then return "Attempted to access an element as a type incompatible with the array."
    when name=="System.IndexOutOfRangeException" then return "Index was outside the bounds of the array."
    when name=="System.InvalidCastException" then return "Specified cast is not valid."
    when name=="System.InvalidOperationException" then return "Operation is not valid due to the current state of the object."
    when name=="System.InvalidProgramException" then return "Common Language Runtime detected an invalid program."
    when name=="System.NotImplementedException" then return "The method or operation is not implemented."
    when name=="System.NotSupportedException" then return "Specified method is not supported."
    when name=="System.NullReferenceException" then return "Object reference not set to an instance of an object."
    when name=="System.OutOfMemoryException" then return "Insufficient memory to continue the execution of the program."
    when name=="System.InsufficientMemoryException" then return "Insufficient memory to continue the execution of the program."
    when name=="System.StackOverflowException" then return "Operation caused a stack overflow."
    when name=="System.TimeoutException" then return "The operation has timed out."
    when name=="System.FormatException" then return "One of the identified items was in an invalid format."
    when name=="System.RankException" then return "Attempted to operate on an array with the incorrect number of dimensions."
    when name=="System.MemberAccessException" then return "Cannot access member."
    when name=="System.MethodAccessException" then return "Attempt to access the method failed."
    when name=="System.FieldAccessException" then return "Attempted to access a field that is not accessible by the caller."
    when name=="System.MissingMemberException" then return "Attempted to access a missing member."
    when name=="System.MissingMethodException" then return "Attempted to access a missing method."
    when name=="System.MissingFieldException" then return "Attempted to access a non-existing field."
    when name=="System.TypeLoadException" then return "Failure has occurred while loading a type."
    when name=="System.DllNotFoundException" then return "Dll was not found."
    when name=="System.EntryPointNotFoundException" then return "Entry point was not found."
    when name=="System.UnauthorizedAccessException" then return "Attempted to perform an unauthorized operation."
    when name=="System.ApplicationException" then return "Error in the application."
    when name=="System.SystemException" then return "System error."
    when name=="System.AccessViolationException" then return "Attempted to read or write protected memory. This is often an indication that other memory is corrupt."
    when name=="System.DataMisalignedException" then return "A datatype misalignment was detected in a load or store instruction."
    when name=="System.CannotUnloadAppDomainException" then return "Attempt to unload the AppDomain failed."
    when name=="System.ContextMarshalException" then return "Attempted to marshal an object across a context boundary."
    when name=="System.InsufficientExecutionStackException" then return "Insufficient stack to continue executing the program safely. This can happen from having too many functions on the call stack or function on the stack using too much stack space."
    when name=="System.Threading.Tasks.TaskSchedulerException" then return "An exception was thrown by a TaskScheduler."
    when name=="System.Threading.SynchronizationLockException" then return "Object synchronization method was called from an unsynchronized block of code."
    when name=="System.Threading.SemaphoreFullException" then return "Adding the specified count to the semaphore would cause it to exceed its maximum count."
    when name=="System.Threading.ThreadStateException" then return "Thread was in an invalid state for the operation being executed."
    when name=="System.Threading.ThreadInterruptedException" then return "Thread was interrupted from a waiting state."
    when name=="System.Threading.BarrierPostPhaseException" then return "The postPhaseAction failed with an exception."
    when name=="System.Threading.AbandonedMutexException" then return "The wait completed due to an abandoned mutex."
    when name=="System.Threading.WaitHandleCannotBeOpenedException" then return "No handle of the given name exists."
    when name=="System.Collections.Generic.KeyNotFoundException" then return "The given key was not present in the dictionary."
    when name=="System.IO.IOException" then return "I/O error occurred."
    when name=="System.IO.FileNotFoundException" then return "Unable to find the specified file."
    when name=="System.IO.DirectoryNotFoundException" then return "Attempted to access a path that is not on the disk."
    when name=="System.IO.EndOfStreamException" then return "Attempted to read past the end of the stream."
    when name=="System.IO.PathTooLongException" then return "The specified file name or path is too long, or a component of the specified path is too long."
    when name=="System.IO.DriveNotFoundException" then return "Could not find the drive. The drive might not be ready or might not be mapped."
    when name=="System.IO.InvalidDataException" then return "Found invalid data while decoding."
    when name=="System.Runtime.Serialization.SerializationException" then return "Serialization error."
    when name=="System.Reflection.AmbiguousMatchException" then return "Ambiguous match found."
    when name=="System.Reflection.TargetParameterCountException" then return "Number of parameters specified does not match the expected number."
    when name=="System.Reflection.InvalidFilterCriteriaException" then return "Specified filter criteria was invalid."
    when name=="System.Security.VerificationException" then return "Operation could destabilize the runtime."
    when name=="System.Security.Cryptography.CryptographicException" then return "Error occurred during a cryptographic operation."
    when name=="System.Runtime.InteropServices.ExternalException" then return "External component has thrown an exception."
    when name=="System.Runtime.InteropServices.MarshalDirectiveException" then return "Marshaling directives are invalid."
    when name=="System.Diagnostics.UnreachableException" then return "The program executed an instruction that was thought to be unreachable."
    when name=="System.Resources.MissingManifestResourceException" then return "Unable to find manifest resource."
    when name=="System.ObjectDisposedException" then return "Cannot access a disposed object."
    when name=="System.Reflection.TargetInvocationException" then return "Exception has been thrown by the target of an invocation."
    otherwise return ""
  end
/* The name the runtime has for a type of this flavour: int32 -> System.Int32, class X -> X, int32[] -> System.Int32[]. */
::routine cilRuntimeName public
  use arg type
  if type~left(4)=="box " then type=type~substr(5)
  if type~right(2)=="[]" then return cilRuntimeName(type~left(type~length-2))"[]"
  if type~left(6)=="class " then type=type~substr(7)
  else if type~left(10)=="valuetype " then type=type~substr(11)
  else return cilSystemName(type)
  s=.CilTypeNames~split(type)
  if s==.nil then return type~changeStr("/","+")
  if s[1]~left(12)=="Alchemy.Grid" then return cilRuntimeName(s[2][1])"["copies(",",s[1]~substr(13,1)-1)"]"      /* int[,] (dev32) */
  shown=.array~new                             /* Stack`1[System.Int32] (dev23) */
  do t over s[2]; shown~append(cilRuntimeName(t)); end
  return s[1]~changeStr("/","+")"["shown~toString("L",",")"]"
/* The interfaces of the types of the base library (dev23): what a cast or a test of a type asks for.  -> an array of their
   names, or .nil: not known here. */
::routine cilBaseInterfaces public
  use arg type
  c="System.Collections."; g=c"Generic."
  if type~right(2)=="[]" then do
    e=type~left(type~length-2)
    a=.array~of(c"IList",c"ICollection",c"IEnumerable","System.ICloneable",c"IStructuralComparable",c"IStructuralEquatable")
    do i over .array~of("IList","ICollection","IEnumerable","IReadOnlyList","IReadOnlyCollection"); a~append(g||i"`1<"e">"); end
    return a
  end
  if type=="string" then return .array~of("System.IComparable","System.IConvertible",c"IEnumerable","System.ICloneable","System.IComparable`1<string>","System.IEquatable`1<string>",g"IEnumerable`1<char>")
  if type~left(4)=="box " then do
    t=type~substr(5)
    own=.array~of("System.IComparable","System.IComparable`1<"t">","System.IEquatable`1<"t">")
    select
      when t=="bool" then own~append("System.IConvertible")
      when t~left(10)\=="valuetype " then do; own~append("System.IFormattable"); if t~left(6)\=="native" then own~append("System.IConvertible"); end
      when wordpos(t~substr(11),"System.Decimal System.DateTime")>0 then do; own~append("System.IFormattable"); own~append("System.IConvertible"); end
      when wordpos(t~substr(11),"System.TimeSpan System.Guid")>0 then own~append("System.IFormattable")
      when t~pos("/Enumerator<")>0 then do
        types=.CilTypeNames~split(t~substr(11))[2]; item=types[1]
        if types~items=2 then item="valuetype" g"KeyValuePair`2<"types~toString("L",",")">"
        own=.array~of(c"IEnumerator","System.IDisposable",g"IEnumerator`1<"item">")
        if types~items=2 then own~append(c"IDictionaryEnumerator")
      end
      when t~substr(11)~left(45)==g"KeyValuePair`2" then own=.array~new
      otherwise return .nil
    end
    return own
  end
  if type~left(6)\=="class " then return .nil
  s=.CilTypeNames~split(type~substr(7))
  if s\==.nil then select
    when s[1]==g"List`1" then do
      a=.array~of(c"IList",c"ICollection",c"IEnumerable")
      do i over .array~of("IList","ICollection","IEnumerable","IReadOnlyList","IReadOnlyCollection"); a~append(g||i"`1<"s[2][1]">"); end
      return a
    end
    when s[1]==g"Dictionary`2" then do
      k=s[2]~toString("L",","); item="valuetype" g"KeyValuePair`2<"k">"
      return .array~of(c"IDictionary",c"ICollection",c"IEnumerable","System.Runtime.Serialization.ISerializable",g"IDictionary`2<"k">",g"IReadOnlyDictionary`2<"k">",g"ICollection`1<"item">",g"IEnumerable`1<"item">",g"IReadOnlyCollection`1<"item">")
    end
    otherwise return .nil
  end
  name=type~substr(7)
  if name=="System.Object" then return .array~new
  if cilBaseParent(name)\=="" then return .array~of("System.Runtime.Serialization.ISerializable")
  return .nil
/* the interfaces that those lists tell about: one that is asked for and is not here is not known, and not "no" */
::routine cilKnownInterface public
  use arg name
  s=.CilTypeNames~split(name)
  if s\==.nil then name=s[1]
  p=name~lastPos("."); short=name~substr(p+1)
  if name~left(7)\=="System." then return .false
  return wordpos(short,"IList ICollection IEnumerable IEnumerator IDictionary IDictionaryEnumerator ICloneable IStructuralComparable IStructuralEquatable IComparable IConvertible IFormattable IDisposable ISerializable IList`1 ICollection`1 IEnumerable`1 IEnumerator`1 IReadOnlyList`1 IReadOnlyCollection`1 IDictionary`2 IReadOnlyDictionary`2 IComparable`1 IEquatable`1 IComparer`1 IEqualityComparer`1")>0
/* What the .NET runtime writes behind the name of an exception that no handler takes.  Each text was read from the
   runtime's own output (tests/witness/real_dotnet.rex, part B); an exception that is not here has "". (dev3) */
::routine cilRuntimeMessage public
  use arg name
  select
    when name=="System.DivideByZeroException" then return "Attempted to divide by zero."
    when name=="System.OverflowException" then return "Arithmetic operation resulted in an overflow."
    when name=="System.IndexOutOfRangeException" then return "Index was outside the bounds of the array."
    when name=="System.NullReferenceException" then return "Object reference not set to an instance of an object."
    otherwise return ""
  end
/* UTF-8 text: the UTF-16 code unit at an index from 0, or -1 when the text is shorter (dev2). */
::routine cilUtf16At public
  use arg text,index
  n=0; k=1
  do while k<=text~length
    c=c2d(text~subchar(k))
    select
      when c<128 then do; u=c; k=k+1; end
      when c<224 then do; u=(c-192)*64+c2d(text~subchar(k+1))-128; k=k+2; end
      when c<240 then do; u=(c-224)*4096+(c2d(text~subchar(k+1))-128)*64+c2d(text~subchar(k+2))-128; k=k+3; end
      otherwise                                 /* outside the first 65536: two code units */
        u=(c-240)*262144+(c2d(text~subchar(k+1))-128)*4096+(c2d(text~subchar(k+2))-128)*64+c2d(text~subchar(k+3))-128-65536
        k=k+4
        if n=index then return 55296+u%1024
        n=n+1; u=56320+u//1024
    end
    if n=index then return u
    n=n+1
  end
  return -1
/* UTF-8 text: how many UTF-16 code units it is, which is the Length of a System.String. */
::routine cilUtf16Length public
  use arg text
  n=0
  do i=1 to text~length
    c=c2d(text~subchar(i))
    if c<128 | c>=192 then n=n+1
    if c>=240 then n=n+1
  end
  return n

/* CompareTo and Sort of texts: the order of the ICU library for the culture without a country, en-GB and en-US alike, for the
   characters of ASCII from the blank to ~ (measured: csharp53.cs): first by the characters without regard to case, a mark before a digit before a
   letter, a text that ends before one that goes on; then a small letter before its capital.  -> -1, 0, 1; "": other characters (dev24) */
::routine cilTextOrder public
  use arg a,b
  if verify(a||b,xrange("20"x,"7E"x))>0 then return ""
  if a==b then return 0
  order=" _-,;:!?.'"||'"()[]{}@*/\&#%`^+<=>|~$0123456789abcdefghijklmnopqrstuvwxyz'
  ranks=xrange("01"x,d2c(order~length))
  x=a~lower~translate(ranks,order); y=b~lower~translate(ranks,order)
  if x\==y then do; if x<<y then return -1; return 1; end
  k=a~compare(b)
  if datatype(a~substr(k,1),"L") then return -1
  return 1

/* The names of generic types (dev23).  A generic class with its types is  template<type,type>.  A name the compiler makes
   has < and > too (P/<>c__0`1), so the list is found from the end. */
::class CilTypeNames public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
/* -> array(template, array of types), or .nil when there is no list */
::method split class
  use arg name
  if name~right(1)\==">" then return .nil
  depth=0
  do k=name~length to 1 by -1
    c=name~substr(k,1)
    if c==">" then depth=depth+1
    if c=="<" then do; depth=depth-1; if depth=0 then leave; end
  end
  if k<2 then return .nil
  inner=name~substr(k+1,name~length-k-1)
  list=.array~new; one=""; depth=0
  do n=1 to inner~length
    c=inner~substr(n,1)
    if c=="<" then depth=depth+1
    if c==">" then depth=depth-1
    if c=="," & depth=0 then do; list~append(one); one=""; iterate; end
    one=one||c
  end
  list~append(one)
  return .array~of(name~left(k-1),list)
/* !0 and !!0 in the text of a type -> the types they stand for */
::method put class
  use arg text,ofClass=.nil,ofMethod=.nil
  if text~pos("!")=0 then return text
  if ofMethod\==.nil then do n=ofMethod~items to 1 by -1; text=text~changeStr("!!"n-1,ofMethod[n]); end
  if ofClass\==.nil then do
    text=text~changeStr("!!","01"x)
    do n=ofClass~items to 1 by -1; text=text~changeStr("!"n-1,ofClass[n]); end
    text=text~changeStr("01"x,"!!")
  end
  return text
/* without the word class or valuetype, [] and & */
::method bare class
  use arg type
  do while type~right(1)=="&" | type~right(2)=="[]"
    if type~right(1)=="&" then type=type~left(type~length-1); else type=type~left(type~length-2)
  end
  if type~left(6)=="class " then return type~substr(7)
  if type~left(10)=="valuetype " then return type~substr(11)
  return type

