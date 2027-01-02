/* CilBlocks.cls - oorexx_asm_machine_dotnet v0.1-dev31
 *
 * Memory that is no array, and what Span<T> (guest/Spans.cs) needs of the chip:
 *   a block of bytes - localloc (stackalloc of C#) and the data of a field (constants) -, a pointer into one, and the array
 *   that a span over a block gets;
 *   Unsafe.Add, Unsafe.As, Unsafe.AsRef and Unsafe.AreSame on managed pointers;
 *   the elements of a struct with [InlineArray], and a pointer to an item of a List<T>.
 *
 * State, in the heap module:
 *   O.n         the block: a CilObject of the type "block" with its length
 *   B.n         its bytes, one string; a store makes a new one
 *   BA.n        array(number of the array, element type, offset, length): the span that the block became
 *   DATA.token  the block with the data of this field; its bytes never change
 *   CH.n        the array with the chars of string n: the same one each time, so that two spans of one text are equal
 *
 * A block that has become a span is its array from then on: a pointer into the block is refused after that, since a store
 * through it would not be seen in the span.  C# without "unsafe" never does this.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilHeap.cls"
::requires "CilStrings.cls"
::options digits 45

/* A pointer into a block: where, and how far from its beginning. */
::class CilBytePlace public subclass CilPlace
::constant module_version "0.1-dev31"
::constant module_lastChanged "2027-01-01"
::attribute block get
::attribute offset get
::attribute fixed get                      /* the data of a field: it cannot be written */
::method init
  expose block offset fixed heap
  use arg heap,block,offset,fixed=.false
  self~init:super(heap,"B."block,"block","byte" offset "of a block of memory",0)
::method moved
  expose heap block offset fixed
  use arg by
  return .CilBytePlace~new(heap,block,offset+by,fixed)
::method bytes                             /* n bytes from here */
  expose heap block offset fixed
  use arg n,mnemonic
  size=heap~object(block)~length
  if offset<0 | n<0 | offset+n>size then call fault "OUTSIDE_BLOCK",mnemonic "takes" n "byte(s) at offset" offset "of a block of" size,".NET would read or write what lies behind it."
  if \fixed then if heap~at("BA."block)\==.nil then call fault "NOT_MODELLED",mnemonic "through a pointer into a block that a Span was made of","Use the span."
  return heap~at("B."block)~substr(offset+1,n)
::method store
  expose heap block offset fixed
  use arg data,mnemonic
  self~bytes(data~length,mnemonic)
  if fixed then call fault "NOT_MODELLED",mnemonic "into the data of a field","It is constant."
  heap~set("B."block,heap~at("B."block)~overlay(data,offset+1))

/* A pointer to item i of a List<T>: its items are one array in the heap, which is never changed. */
::class CilItemPlace public subclass CilPlace
::constant module_version "0.1-dev31"
::constant module_lastChanged "2027-01-01"
::attribute list get
::attribute index get
::method init
  expose heap list index
  use arg heap,list,index,type
  self~init:super(heap,"C."list,type,"item" index "of list" list,0)
::method get
  expose heap list index
  return heap~at("C."list)[index+1]
::method put
  expose heap list index
  use arg value
  items=heap~at("C."list)~copy; items[index+1]=value
  heap~set("C."list,items)

::class CilBlocks public
::constant module_version "0.1-dev31"
::constant module_lastChanged "2027-01-01"
::constant MOST 8000000                    /* bytes of one localloc: the stack of a Linux thread has 8 MiB */
::method init
  expose cpu heap
  use arg cpu
  heap=cpu~heap
::method make                              /* localloc -> a pointer */
  expose heap
  use arg n
  if n<0 | n>self~MOST then call fault "STACK_OVERFLOW","localloc of" n "byte(s)","On .NET the program ends here with a stack overflow, which cannot be caught."
  b=heap~allocate(.CilObject~new("block",n)); heap~set("B."||b,"00"x~copies(n))
  return .CilValue~new("&",.CilBytePlace~new(heap,b,0))
::method data                              /* the data of a field -> a pointer */
  expose cpu heap
  use arg token
  b=heap~at("DATA."token)
  if b==.nil then do
    bytes=cpu~program~fieldData[token]
    b=heap~allocate(.CilObject~new("block",bytes~length)); heap~set("B."||b,bytes); heap~set("DATA."token,b)
  end
  return .CilValue~new("&",.CilBytePlace~new(heap,b,0,.true))
/* the bytes a value of this type takes, or 0: not known here */
::method size
  expose cpu
  use arg type
  type=cpu~program~storageOf(type)
  if type=="float32" then return 4
  if type=="float64" then return 8
  n=cilTypeBytes(type); if n>0 then return n
  return self~layout(type)[1]
::method layout                            /* -> size, alignment: fields in their order, each at a multiple of its own size (II.10.7) */
  expose cpu
  use arg type
  type=cpu~program~storageOf(type)
  n=cilTypeBytes(type); if type=="float32" then n=4; if type=="float64" then n=8
  if n>0 then return .array~of(n,n)
  if type~left(10)\=="valuetype " then return .array~of(0,1)
  name=type~substr(11)
  w=wordpos(name,"System.DateTime System.TimeSpan System.Decimal System.Guid")
  if w>0 then return .array~of(word("8 8 16 16",w),word("8 8 8 4",w))
  c=cpu~program~classes[name]
  if c==.nil then return .array~of(0,1)
  if c~laidOut then return .array~of(0,1)
  at=0; most=1
  do f over c~fields
    if f~static then iterate
    l=self~layout(f~type); if l[1]=0 then return .array~of(0,1)
    at=(at+l[2]-1)%l[2]*l[2]+l[1]; most=max(most,l[2])
  end
  if at=0 then at=1
  return .array~of((at+most-1)%most*most,most)
/* Span<T>(void*, int32) and RuntimeHelpers.CreateSpan<T>: the span over n values of a block.  name: of the class of the span */
::method span
  expose cpu heap
  use arg name,pointer,n
  type=.CilTypeNames~split(name)[2][1]
  if n<0 then cpu~throw("System.ArgumentOutOfRangeException","a span of" n "elements","Specified argument was out of the range of valid values.")
  if pointer~kind\=="&" then do
    if pointer~v=0 & n=0 then return self~spanValue(name,0,0)
    call fault "NOT_MODELLED","a span over an unmanaged pointer","Over stackalloc, constant data and arrays it is modelled."
  end
  place=pointer~v
  if \place~isA(.CilBytePlace) then call fault "NOT_MODELLED","a span over a pointer to" place~what,"new Span<T>(ref x) is modelled."
  size=self~size(type)
  if size=0 then call fault "NOT_MODELLED","a span over a block of" cilRuntimeName(type)", whose layout is not known here","Integers, floats, bool, char, enums and structs of these are modelled."
  b=place~block; key="BA."||b
  if place~fixed then key=key"."place~offset"."type"."n      /* constant data may be seen in several ways */
  was=heap~at(key)
  if was\==.nil then do
    if was[2]==type & was[3]=place~offset & was[4]=n then return self~spanValue(name,was[1],n)
    call fault "NOT_MODELLED","a second span, of another type or place, over the same block","Take a slice of the first."
  end
  a=self~array(type,place~bytes(n*size,"newobj"),n,size)
  heap~set(key,.array~of(a,type,place~offset,n))
  return self~spanValue(name,a,n)
::method spanValue
  expose cpu
  use arg name,a,n
  cpu~program~generics~ensure("valuetype" name)
  d=.directory~new
  d[name"::a"]=.CilValue~new("O",a); d[name"::o"]=.CilValue~new("I4",0); d[name"::n"]=.CilValue~new("I4",n)
  return .CilValue~new("S",.CilStruct~new(name,d))
::method array                             /* an array of these values, which lie in the bytes one behind the other */
  expose cpu heap
  use arg type,bytes,n,size
  kept=cpu~program~storageOf(type)
  a=heap~newArray(kept,n)
  if type\==kept then heap~set("ET."a,type)
  zero="00"x~copies(size)
  do k=0 to n-1
    part=bytes~substr(k*size+1,size)
    if part==zero then iterate                 /* an element that was never stored is zero */
    heap~setElement(a,k,self~value(part,kept))
  end
  return a
::method value                             /* bytes, the lowest first -> what the stack has */
  use arg part,type
  n=part~length; v=c2d(part~reverse)
  select
    when type~left(5)=="float" then return .CilValue~new("R"n,v)
    when type~left(10)=="valuetype " then call fault "NOT_MODELLED","a struct out of the bytes of a block","Store in the span."
    when n=8 then do
      kind="I8"; if type~left(6)=="native" then kind="I"
      return .CilValue~new(kind,signed(v,8))
    end
    when n=4 | cilTypeSigned(type) then return .CilValue~new("I4",signed(v,n))
    otherwise return .CilValue~new("I4",v)
  end
::method load                              /* ldind and ldobj through a pointer into a block */
  use arg place,type,mnemonic
  n=self~size(type)
  if n=0 then call fault "NOT_MODELLED",mnemonic "of" type "out of a block"
  return self~value(place~bytes(n,mnemonic),type)
::method save                              /* stind and stobj */
  use arg place,type,v,mnemonic
  n=self~size(type)
  if n=0 | v~kind=="S" | v~kind=="O" | v~kind=="&" then call fault "NOT_MODELLED",mnemonic "of" type "into a block","Integers and floats are stored in one."
  if v~isFloat then bits=cilStore(v,type)~v; else bits=wrap(v~v,n)
  place~store(d2c(bits,n)~reverse,mnemonic)
::method copy                              /* cpblk (III.3.30) */
  use arg target,from,n
  if \target~isA(.CilBytePlace) | \from~isA(.CilBytePlace) then call fault "NOT_MODELLED","cpblk between" from~what "and" target~what,"Between blocks (stackalloc, constant data) it is modelled."
  target~store(from~bytes(n,"cpblk"),"cpblk")

/* ---- managed pointers that move ---- */
::method serve                             /* System.Runtime.CompilerServices.Unsafe; .nil: it is not here */
  expose cpu heap
  use arg o,args
  parse value o~name with "::" member
  select
    when member=="AsRef" & args~items=1 then if args[1]~kind=="&" then return args[1]
    when member=="AreSame" then return .CilValue~new("I4",self~same(args[1]~v,args[2]~v))
    when member=="Add" & args~items=2 then if args[1]~kind=="&" then return .CilValue~new("&",self~step(args[1]~v,args[2]~v))
    when member=="Subtract" & args~items=2 then if args[1]~kind=="&" then return .CilValue~new("&",self~step(args[1]~v,-args[2]~v))
    when member=="As" & o~methodTypes~items=1 then return args[1]      /* of an object: the same */
    when member=="As" then if args[1]~kind=="&" then return .CilValue~new("&",self~seenAs(args[1]~v,o~methodTypes[2]))
    when member=="SizeOf" then do
      n=self~size(o~methodTypes[1]); if cilIsReference(o~methodTypes[1]) then n=8
      if n>0 then return .CilValue~new("I4",n)
    end
    otherwise nop
  end
  return .nil
::method same
  use arg a,b
  if a~key\==b~key | a~frame\=b~frame then return .false
  if a~isA(.CilItemPlace) then return b~isA(.CilItemPlace) & a~index=b~index
  if a~parent==.nil | b~parent==.nil then return a~parent==b~parent
  return self~same(a~parent,b~parent)
::method step                              /* n elements further */
  expose cpu heap
  use arg place,n
  if n=0 then return place
  select
    when place~isA(.CilItemPlace) then do
      k=place~index+n
      if k>=0 then if k<heap~at("C."place~list)~items then return .CilItemPlace~new(heap,place~list,k,place~type)
    end
    when place~parent==.nil & place~key~left(2)=="E." then do
      parse value place~key with "E." a "." k
      k=k+n
      if k>=0 then if k<heap~object(a)~length then return .CilPlace~new(heap,"E."a"."k,place~type,"element" k "of array" a,0)
    end
    when place~parent\==.nil then do          /* an element of a struct with [InlineArray]: the field, then field#1, field#2 */
      parse value place~key with field "#" k
      if k=="" then k=0
      k=k+n; key=field; if k>0 then key=field"#"k
      if k>=0 then return .CilPlace~new(.nil,key,place~type,"element" k "of the field" field,place~frame,place~parent)
    end
    otherwise nop
  end
  call fault "NOT_MODELLED","a pointer" n "element(s) from" place~what,"Pointers move inside an array, a List and a struct with [InlineArray]."
::method seenAs                            /* a struct with one field as its first element: what C# does with [InlineArray] */
  expose cpu
  use arg place,type
  want=cpu~program~storageOf(type)
  if place~type==want then return place
  if place~type~left(10)=="valuetype " then do
    c=cpu~program~classes[place~type~substr(11)]; only=.nil; n=0
    if c\==.nil then do f over c~fields; if f~static then iterate; only=f; n=n+1; end
    if n=1 then if only~type==want then return .CilPlace~new(.nil,only~key,only~type,"the field" only~key "of" place~what,place~frame,place)
  end
  call fault "NOT_MODELLED","Unsafe.As from" place~type "to" type,"A struct with [InlineArray] is seen as its elements."
::method chars                             /* the array with the chars of a text */
  expose heap
  use arg s
  if s~v=0 then return s
  a=heap~at("CH."s~v)
  if a==.nil then do
    ob=heap~object(s~v); n=ob~length; w=.CilStrings~wide(ob~text)
    a=heap~newArray("char",n)
    do k=0 to n-1; heap~setElement(a,k,.CilValue~new("I4",c2d(w~substr(2*k+1,2)))); end
    heap~set("CH."s~v,a)
  end
  return .CilValue~new("O",a)
::method item
  expose heap
  use arg list,i,type
  return .CilValue~new("&",.CilItemPlace~new(heap,list~v,i~v,type))
::method resize
  expose cpu heap
  use arg list,count,type
  items=heap~at("C."list~v); n=count~v; new=.array~new(n)
  zero=cilZero(type)
  do k=1 to n; if k<=items~items then new[k]=items[k]; else new[k]=zero; end
  heap~set("C."list~v,new); heap~set("CV."list~v,heap~at("CV."list~v)+1)
  return .CilValue~new("I4",n)
