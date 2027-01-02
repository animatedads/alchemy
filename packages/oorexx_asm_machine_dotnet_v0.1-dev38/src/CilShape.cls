/* CilShape.cls - what JsonSerializer has to know of a type: of which kind it is, its properties, fields, constructors and their attributes (dev37).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * It is read from the metadata of the assembly (II.22: Property, PropertyMap, MethodSemantics, CustomAttribute, Param, Constant), when it is asked for.
 */
::class CilShape public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::constant SIMPLE "System.DateTime System.Decimal System.Guid System.TimeSpan System.DateTimeOffset System.DateOnly System.TimeOnly System.Uri System.Version System.Text.Json.JsonElement System.Text.Json.JsonDocument System.Half System.Int128 System.UInt128"
::constant LISTS "List`1 IList`1 ICollection`1 IEnumerable`1 IReadOnlyList`1 IReadOnlyCollection`1 HashSet`1 ISet`1 IReadOnlySet`1 Queue`1 Stack`1 LinkedList`1 SortedSet`1"
::constant MAKES "List List List List List List HashSet HashSet HashSet Queue Stack LinkedList SortedSet"
::method init
  expose cpu program
  use arg cpu
  program=cpu~program
::method no private
  use arg what,why
  call fault "NOT_MODELLED",what,why
/* ---- what guest/Json.cs asks of the chip ---- */
::method serve
  expose cpu program
  use arg what,args
  heap=cpu~heap; runtime=program~runtime; t1=""
  if wordpos(what,"JsonIs JsonPlace JsonMark")=0 then if args[1]~v\=0 then t1=heap~object(args[1]~v)~text
  select case what
    when "JsonRead" then do
      j=.CilJson~read(t1,args[2]~v,args[3]~v); l=j~tokens
      if j~fault\=="" then do; l=l~copy; l~append(0); l~append(j~at); l~append(j~at); l~append(0); end
      return self~numbers(l)
    end
    when "JsonFault" then return self~given(.CilJson~read(t1,args[2]~v,args[3]~v)~fault)
    when "JsonPlace" then return self~numbers(.CilJson~lineOf(heap~object(args[1]~v)~text,args[2]~v))
    when "JsonText" then do
      t=t1~substr(args[2]~v+1,args[3]~v-args[2]~v); if args[4]~v=0 then return self~given(t)
      return self~given(.CilJson~plain(t))
    end
    when "JsonHalf" then return self~given(.CilJson~half(t1~substr(args[2]~v+1,args[3]~v-args[2]~v)))
    when "JsonQuote" then return self~given(.CilJson~quote(t1,args[2]~v,runtime))
    when "JsonName" then return self~given(.CilJson~name(t1,heap~object(args[2]~v)~text))
    when "JsonDate" then do; l=.CilJson~date(t1); if l==.nil then return .CilValue~new("O",0); return self~numbers(l); end
    when "JsonKey" then return self~given(t1)
    when "JsonShape" then return self~list(self~kind(t1))
    when "JsonMembers" then do
      l=.array~new; do e over self~members(t1); l~appendAll(e); end
      return self~list(l)
    end
    when "JsonMaker" then return self~list(self~constructor(t1))
    when "JsonHelper" then do
      a=heap~object(args[2]~v)~text; if args[3]~v\=0 then a=a","heap~object(args[3]~v)~text
      name=t1"<"a">"; program~generics~ensure("class" name); return .CilValue~new("O",heap~newObject(name))
    end
    when "JsonMark" then do                        /* an exception of Utf8JsonReader, which JsonSerializer puts into one of its own (dev38) */
      if args[2]~v=1 then do; heap~setField(args[1]~v,"System.Exception::_json",.CilValue~new("I4",1)); return .CilValue~new("I4",1); end
      v=heap~field(args[1]~v,"System.Exception::_json","int32"); return .CilValue~new("I4",v~v)
    end
    when "JsonBase" then do
      b=self~under(t1); if b==.nil then return .CilValue~new("O",0)
      return .CilTypes~new(cpu~environment)~typeObject(b)
    end
    when "JsonIs" then return .CilValue~new("I4",cpu~isType(args[1]~v,heap~object(args[2]~v)~text))
  end
::method given private
  expose cpu
  use arg t
  if t==.nil then return .CilValue~new("O",0)
  return .CilValue~new("O",cpu~heap~newString(t))
::method numbers private
  expose cpu
  use arg l
  heap=cpu~heap; a=heap~newArray("int32",l~items)
  do k=1 to l~items; heap~setElement(a,k-1,.CilValue~new("I4",l[k])); end
  return .CilValue~new("O",a)
::method list private                          /* texts, numbers, types (in an array of one) -> object[] */
  expose cpu
  use arg l
  heap=cpu~heap; a=heap~newArray("object",l~items); types=.CilTypes~new(cpu~environment)
  do k=1 to l~items
    x=l[k]
    select
      when x==.nil then v=.CilValue~new("O",0)
      when x~isA(.array) then v=types~typeObject(x[1])
      when datatype(x,"W") & self~countsAt(l,k) then v=.CilValue~new("O",heap~newBox("int32",.CilValue~new("I4",x)))
      otherwise v=.CilValue~new("O",heap~newString(x))
    end
    heap~setElement(a,k-1,v)
  end
  return .CilValue~new("O",a)
::method countsAt private                      /* a name cannot be a number, the default of a parameter has its letter before it */
  return .true
/* JsonBind<D>(object, class, method): a delegate; JsonField<P>(object, class, field); JsonPut<P>(object, class, field, value) */
::method access
  expose cpu program
  use arg what,type,args
  heap=cpu~heap; n=args[1]~v; owner=heap~object(args[2]~v)~text; m=self~actual(owner,args[3]~v)
  if what=="JsonBind" then do
    name=.CilTypeNames~bare(heap~object(n)~type~changeStr("box ","")); target=m
    if name\==owner then target=program~resolveVirtual(name,m)
    d=heap~newObject(.CilTypeNames~bare(type)); heap~set("DG."d,.array~of(.array~of(n,target~token)))
    return .CilValue~new("O",d)
  end
  c=program~classes[owner]; name=program~fieldInfo[args[3]~v]; if name\==.nil then name=name~name
  do f over c~fields; if f~name==name then leave; end
  if heap~object(n)~type~left(4)=="box " then do
    box=heap~boxed(n)
    if what=="JsonField" then do; v=box~v~field(f~key); if v==.nil then v=cilZero(f~type); return v; end
    heap~set("V."n,.CilValue~new("S",box~v~with(f~key,cilStore(args[4],f~type)))); return .CilValue~new("I4",0)
  end
  if what=="JsonField" then return heap~field(n,f~key,f~type)
  heap~setField(n,f~key,cilStore(args[4],f~type)); return .CilValue~new("I4",0)
/* -> array: the kind, and what belongs to it.  Types are in arrays of one. */
::method kind
  expose program cpu
  use arg t
  if wordpos(t,"bool char int8 uint8 int16 uint16 int32 uint32 int64 uint64 float32 float64 string object")>0 then return .array~of(t)
  if t=="uint8[]" then return .array~of("bytes")
  if t~right(2)=="[]" then return .array~of("array",.array~of(t~left(t~length-2)))
  if t~left(18)=="class Alchemy.Grid" | pos("native",t)=1 then return .array~of("none")
  value=(t~left(10)=="valuetype "); name=.CilTypeNames~bare(t)
  if name~left(23)=="System.Text.Json.Nodes." then do
    k=name~substr(24); if wordpos(k,"JsonNode JsonObject JsonArray")=0 then k="JsonValue"; return .array~of("node",k)
  end
  if wordpos(name,self~SIMPLE)>0 then return .array~of(name)
  s=.CilTypeNames~split(name); short=name
  if s\==.nil then short=s[1]
  if short=="System.Nullable`1" then return .array~of("nullable",.array~of(s[2][1]))
  if short=="System.Collections.Generic.KeyValuePair`2" then return .array~of("pair",.array~of(s[2][1]),.array~of(s[2][2]))
  if short~left(27)=="System.Collections.Generic." then do
    k=wordpos(short~substr(28),self~LISTS)
    if k>0 then return .array~of("list",.array~of(s[2][1]),self~MAKES~word(k))
    if wordpos(short~substr(28),"Dictionary`2 IDictionary`2 IReadOnlyDictionary`2")>0 then return .array~of("dictionary",.array~of(s[2][1]),.array~of(s[2][2]),"Dictionary")
    if short~substr(28)=="SortedDictionary`2" | short~substr(28)=="SortedList`2" then return .array~of("dictionary",.array~of(s[2][1]),.array~of(s[2][2]),short~substr(28)~left(short~substr(28)~length-2))
  end
  if wordpos(name,"System.Type System.RuntimeType")>0 then return .array~of("none","System.Type")
  if cpu~delegateType(name) then return .array~of("none")
  program~generics~ensure(t)
  c=program~classes[name]
  if c==.nil then do
    if value then do; c=cilBaseEnum(name); if c\==.nil then return .array~of("enum",c~enumType,0); end
    if name~left(7)=="System." then if name=="System.IntPtr" | name=="System.UIntPtr" then return .array~of("none")
    self~no("JsonSerializer with the type" name,"The classes of the program, the collections and the plain types of the base library are served.")
  end
  if c~enumType\=="" then do
    a=self~attributesOf(c); k=self~converter(a); if k<2 then return .array~of("enum",c~enumType,k)
    return .array~of("enum",c~enumType,2,.array~of(self~converterOf(c,a)))
  end
  if c~parent=="System.MulticastDelegate" | c~parent=="System.Delegate" then return .array~of("none")
  if self~placed(c) then do; a=self~attributesOf(c); if self~converter(a)=2 then return .array~of("own",.array~of(self~converterOf(c,a))); end
  e=self~collection(name)
  if e\==.nil then return e
  a=self~attributesOf(c)
  do x over a
    if wordpos(x[1],"JsonUnmappedMemberHandlingAttribute JsonObjectCreationHandlingAttribute")>0 then self~no("JsonSerializer with ["||x[1]~left(x[1]~length-9)"] on" name,"Attributes of JSON that are served: PropertyName, PropertyOrder, Ignore, Include, Required, Constructor, NumberHandling, ExtensionData.")
  end
  numbers=-1; do x over a; if x[1]=="JsonNumberHandlingAttribute" then numbers=self~int(x[2],3); end
  how="class"; if value then how="struct"; if c~isInterface then how="interface"; else if c~abstract then how="abstract"
  out=.array~of(how,numbers); self~derived(c,a,out)
  return out
/* [JsonPolymorphic] and [JsonDerivedType] -> behind the kind: the name of the property, what to do with an unknown type, are unknown names passed over,
   and for each derived type itself and its name ("S" text, "I" number, "") */
::method derived private
  use arg c,a,out
  some=.false; do x over a; if x[1]=="JsonDerivedTypeAttribute" then some=.true; end
  if \some then return
  image=self~placeOf(c)[1]; name="$type"; unknown=0; lax=0
  do x over a
    if x[1]\=="JsonPolymorphicAttribute" then iterate
    d=self~named(image,x[2],3)
    if d["TypeDiscriminatorPropertyName"]\==.nil then name=d["TypeDiscriminatorPropertyName"]
    if d["UnknownDerivedTypeHandling"]\==.nil then unknown=d["UnknownDerivedTypeHandling"]
    if d["IgnoreUnrecognizedTypeDiscriminators"]\==.nil then lax=d["IgnoreUnrecognizedTypeDiscriminators"]
  end
  out~append(name); out~append(unknown); out~append(lax); types=.array~new
  do x over a
    if x[1]\=="JsonDerivedTypeAttribute" then iterate
    b=x[2]; n=image~compressed(b,3); t=self~typeOf(b~substr(n[2],n[1])); at=n[2]+n[1]; tag=""
    sig=x[3]                                    /* the constructor: (Type), (Type, string), (Type, int) */
    if c2d(sig~substr(2,1))=2 then do
      if sig~right(1)=="0E"x then do; n=image~compressed(b,at); tag="S"||b~substr(n[2],n[1]); end
      else tag="I"self~int(b,at)
    end
    types~append(.array~of(t)); types~append(tag)
  end
  out~appendAll(types)
::method named private                          /* the values with names of an attribute (II.23.3) */
  use arg image,b,at
  d=.directory~new; count=c2d(b~substr(at,2)~reverse); at=at+2
  do count
    kind=c2d(b~substr(at+1,1)); at=at+2
    if kind=85 then do; n=image~compressed(b,at); at=n[2]+n[1]; end
    n=image~compressed(b,at); name=b~substr(n[2],n[1]); at=n[2]+n[1]
    select
      when kind=14 then do; n=image~compressed(b,at); d[name]=b~substr(n[2],n[1]); at=n[2]+n[1]; end
      when kind=2 then do; d[name]=c2d(b~substr(at,1)); at=at+1; end
      otherwise d[name]=self~int(b,at); at=at+4
    end
  end
  return d
::method typeOf private                         /* "Name.Space.Outer+Inner, assembly" -> the type as the chip writes it */
  expose program
  use arg text
  if text~pos("[")>0 then self~no("an attribute of JSON with the type" text,"A type without parameters of its own is served.")
  parse var text name "," .; name=name~strip~changeStr("+","/")
  program~generics~ensure("class" name); c=program~classes[name]
  if c==.nil then self~no("an attribute of JSON with the type" name,"A type of the program is served.")
  if c~isValueType then return "valuetype" name
  return "class" name
::method converterOf private
  use arg c,a
  do x over a; if x[1]=="JsonConverterAttribute" then return self~typeOf(self~textIn(self~placeOf(c)[1],x[2])); end
::method placed private                         /* is its metadata at hand */
  expose program
  use arg c
  t=c; if c~template\==.nil then t=c~template
  do image over .array~of(program~image,program~generics~image); if image\==.nil then if image~rowOfType(t~name)>0 then return .true; end
  return .false
/* JsonSerializer writes an object under the nearest class, or interface, that names its type with [JsonDerivedType] */
::method under private
  expose program
  use arg t
  if t~left(6)\=="class " | t~right(2)=="[]" then return .nil
  name=.CilTypeNames~bare(t); at=name; chain=.array~new
  do while at\==""; c=program~classes[at]; if c==.nil then leave; chain~append(at); at=c~parent; end
  do i over self~faces(name); if \chain~hasItem(i) then if program~classes[i]\==.nil then chain~append(i); end
  do at over chain
    c=program~classes[at]; if \self~placed(c) then iterate
    l=.array~new; self~derived(c,self~attributesOf(c),l)
    do k=4 to l~items by 2; if .CilTypeNames~bare(l[k][1])==name then do; if c~isInterface | at\==name then return "class" at; return "class" at; end; end
  end
  return .nil
/* a class with IDictionary<K,V> or IEnumerable<T> */
::method collection private
  expose program
  use arg name
  best=.nil
  do i over self~faces(name)
    s=.CilTypeNames~split(i); if s==.nil then iterate
    if wordpos(s[1],"System.Collections.Generic.IDictionary`2 System.Collections.Generic.IReadOnlyDictionary`2")>0 then return .array~of("dictionary",.array~of(s[2][1]),.array~of(s[2][2]),self~own(name,"System.Collections.Generic.IDictionary`2"))
    if s[1]=="System.Collections.Generic.IEnumerable`1" & best==.nil then best=s[2][1]
  end
  if best==.nil then do
    if self~faces(name)~hasItem("System.Collections.IEnumerable") then self~no("JsonSerializer with" name", a collection without the type of its elements","Give it IEnumerable<T>.")
    return .nil
  end
  return .array~of("list",.array~of(best),self~own(name,"System.Collections.Generic.ICollection`1"))
/* can it be filled: a class with a constructor without parameters and the interface */
::method own private
  expose program
  use arg name,face
  c=program~classes[name]
  if c~isInterface | c~abstract then return ""
  m=c~find(".ctor()"); if m==.nil then return ""
  if \m~open then return ""
  do i over self~faces(name); if i~left(face~length+1)==face"<" then return "own"; end
  return ""
::method faces private
  expose program
  use arg name
  out=.array~new; todo=.array~of(name)
  do while todo~items>0
    at=todo[1]; todo~delete(1)
    if out~hasItem(at) then iterate
    out~append(at)
    c=program~classes[at]; if c==.nil then do i over base(at); todo~append(i); end
    else do; do i over c~interfaces; todo~append(i); end; if c~parent\=="" then todo~append(c~parent); end
  end
  return out
::routine base                                 /* the interfaces of the collections of the base library have IEnumerable<T> behind them */
  use arg name
  s=.CilTypeNames~split(name); if s==.nil then return .array~new
  g="System.Collections.Generic."
  if wordpos(s[1],g"Dictionary`2" g"IDictionary`2")>0 then return .array~of(g"IDictionary`2<"s[2]~toString("L",",")">")
  if s[1]==g"List`1" then return .array~of(g"ICollection`1<"s[2][1]">",g"IEnumerable`1<"s[2][1]">")
  if wordpos(s[1],g"IList`1" g"ICollection`1" g"ISet`1" g"IReadOnlyList`1" g"IReadOnlyCollection`1" g"IReadOnlySet`1" g"List`1")=0 then return .array~new
  return .array~of(g"IEnumerable`1<"s[2][1]">")
/* ---- the metadata ---- */
::method placeOf private                       /* a class -> array(image, row of its TypeDef, its template) */
  expose program
  use arg c
  t=c; if c~template\==.nil then t=c~template
  do image over .array~of(program~image,program~generics~image)
    if image==.nil then iterate
    r=image~rowOfType(t~name)
    if r>0 then return .array~of(image,r,t)
  end
  self~no("JsonSerializer with the type" c~name,"Its metadata is not at hand.")
::method attributesOf private
  use arg c
  p=self~placeOf(c)
  return p[1]~attributes("02" p[2])
::method int private                           /* four bytes of an attribute */
  use arg blob,at
  numeric digits 12
  v=c2d(blob~substr(at,4)~reverse); if v>=2147483648 then v=v-4294967296
  return v
::method decimal private                       /* II: scale, sign, high, middle, low */
  use arg b
  numeric digits 40
  v=c2d(b~substr(5,4)~reverse)*2**64+c2d(b~substr(9,4)~reverse)*2**32+c2d(b~substr(13,4)~reverse); n=c2d(b~substr(3,1))
  if n>0 then do; v=v~right(max(v~length,n+1),"0"); v=v~left(v~length-n)"."v~right(n); end
  if c2d(b~substr(4,1))>0 then v="-"v
  return v
::method textIn private                        /* the first value of an attribute, a text; .nil for null */
  use arg image,blob
  if blob~substr(3,1)=="FF"x then return .nil
  n=image~compressed(blob,3)
  return blob~substr(n[2],n[1])
/* 0 none, 1 JsonStringEnumConverter, 2 another */
::method converter private
  use arg attributes
  do a over attributes
    if a[1]\=="JsonConverterAttribute" then iterate
    if a[2]~pos("System.Text.Json.Serialization.JsonStringEnumConverter")>0 then return 1
    return 2
  end
  return 0
/* The properties and fields, those of the class first and then those of the classes it comes from, as .NET has them.
   -> for each: name, name in JSON or .nil, type, get, set, field (tokens or 0), flags, order, numbers (-1: not said), the class it stands in.
   flags: 1 public get, 2 public set, 4 JsonInclude, 8 required, 16 never, 32 ignored, 64 when null, 128 when default, 256 extension data,
          512 enums as texts, (eleventh: a converter of the program) 1024 a field that is readonly, 2048 when writing, 4096 when reading */
::method members
  expose program
  use arg t
  out=.array~new; name=.CilTypeNames~bare(t); seen=.set~new; queue=.array~of(name)
  do while queue~items>0
    name=queue[1]; queue~delete(1); c=program~classes[name]
    if c==.nil then iterate
    p=self~placeOf(c); image=p[1]
    shift=image~shift
    do q over image~properties(p[2])           /* name, get, set (rows), type, static */
      if seen~hasIndex(q[1]) then iterate
      a=image~attributes("17" q[6]); e=self~entry(image,a,q[1])
      if q[5] then iterate
      if q[2]>0 then if image~access(q[2])=6 then e[7]=e[7]+1
      if q[3]>0 then if image~access(q[3])=6 then e[7]=e[7]+2
      e[3]=.array~of(.CilTypeNames~put(q[4],c~types)); e[10]=name
      if q[2]>0 then e[4]=100663296+shift+q[2]
      if q[3]>0 then e[5]=100663296+shift+q[3]
      if e[7]//8=0 & \(e[7]%8//2=1) then iterate      /* neither is public, and nothing asks for it */
      seen~put(q[1]); out~append(e)
    end
    do f over image~fieldsOf(p[2])             /* name, row, type, flags */
      if seen~hasIndex(f[1]) | f[4]%16//2=1 then iterate
      a=image~attributes("04" f[2]); e=self~entry(image,a,f[1])
      if f[4]//8=6 then e[7]=e[7]+3; else if e[7]%4//2=0 then iterate
      if f[4]%32//2=1 then e[7]=e[7]+1024
      e[3]=.array~of(.CilTypeNames~put(f[3],c~types)); e[10]=name; e[6]=67108864+shift+f[2]
      seen~put(f[1]); out~append(e)
    end
    if c~isInterface then do i over c~interfaces; queue~append(i); end
    else if c~parent\=="" then queue~append(c~parent)
  end
  return out
::method entry private
  use arg image,attributes,name
  e=.array~of(name,.nil,"",0,0,0,0,0,-1,"",.nil); flags=0
  do a over attributes
    b=a[2]
    select case a[1]
      when "JsonPropertyNameAttribute" then e[2]=self~textIn(image,b)
      when "JsonPropertyOrderAttribute" then e[8]=self~int(b,3)
      when "JsonNumberHandlingAttribute" then e[9]=self~int(b,3)
      when "JsonIncludeAttribute" then flags=flags+4
      when "JsonRequiredAttribute" then flags=flags+8
      when "RequiredMemberAttribute" then if flags%8//2=0 then flags=flags+8
      when "JsonExtensionDataAttribute" then flags=flags+256
      when "JsonIgnoreAttribute" then do
        k=1; if c2d(b~substr(3,2)~reverse)>0 then k=self~int(b,b~length-3)
        if k>5 | k<0 then self~no("[JsonIgnore] with the condition" k,"Conditions 0 to 5 are known.")
        flags=flags+word("16 32 128 64 2048 4096",k+1)
      end
      when "JsonConverterAttribute" then do
        if self~converter(attributes)=2 then e[11]=.array~of(self~typeOf(self~textIn(image,b))); else flags=flags+512
      end
      when "JsonObjectCreationHandlingAttribute" then self~no("[JsonObjectCreationHandling] on" name,"A collection is made new.")
      otherwise nop
    end
  end
  e[7]=flags
  return e
/* The constructor .NET takes -> array(token, 0 | count, then for each parameter name, type, has it a default, the default as a text); token 0: none that does; -1: the zero of a struct */
::method constructor
  expose program
  use arg t
  name=.CilTypeNames~bare(t); c=program~classes[name]; p=self~placeOf(c); image=p[1]
  named=.nil; empty=.nil; lone=.nil; public=0
  do m over image~constructors(p[2])           /* row, is it public, parameters */
    marked=.false
    do a over image~attributes("06" m[1]); if a[1]=="JsonConstructorAttribute" then marked=.true; end
    if marked then do
      if named\==.nil then return .array~of(-2)
      named=m
    end
    if \m[2] then iterate
    public=public+1; if m[3]~items=0 then empty=m; lone=m
  end
  if public\=1 then lone=.nil
  if named\==.nil then m=named
  else if c~isValueType then return .array~of(-1)
  else if empty\==.nil then m=empty
  else m=lone
  if m==.nil then return .array~of(0)
  out=.array~of(100663296+image~shift+m[1])
  do x over m[3]                               /* name, type, row of Param */
    out~append(x[1]); out~append(.array~of(.CilTypeNames~put(x[2],c~types))); d=image~constant("08" x[3])
    do a over image~attributes("08" x[3]); if a[1]=="DecimalConstantAttribute" then d="D" self~decimal(a[2]); end
    if d==.nil then do; out~append(0); out~append(""); end
    else do; out~append(1); out~append(d); end
  end
  return out
/* the method or field of a token, in the class with its types */
::method actual
  expose program
  use arg name,token
  c=program~classes[name]
  if c\==.nil then if c~ofTemplate\==.nil then if c~ofTemplate[token]\==.nil then return c~ofTemplate[token]
  m=program~methods[token]
  if m==.nil then do; c~methods; m=program~methods[token]; if c~ofTemplate[token]\==.nil then return c~ofTemplate[token]; end
  return m
::requires "CilCore.cls"
::requires "CilJson.cls"
::requires "CilTypes.cls"
::requires "CilUnicode.cls"
