/* CilTypes.cls - oorexx_asm_machine_dotnet v0.1-dev14
 *
 * System.Type and System.Enum: what a program asks about a type, and the methods that go between the names of an enum
 * and its values.
 *
 * A type object is an object of the heap of the class System.RuntimeType whose text is the type as this flavour names
 * it ("int32", "class Shop.Dog", "valuetype Shop.Colour", "int32[]").  There is one object for a type (heap key
 * TYPE.name), as in the runtime, so two type objects are the same type when they are the same object.
 *   typeof(T)        ldtoken T, then Type.GetTypeFromHandle
 *   o.GetType()      the type the object was made as; of a boxed value the type of the value
 *
 * What the runtime answers for the names of a type follows from the metadata (ECMA-335 II.22.37, II.22.38) and from
 * the rules of System.Type: Name, FullName ("+" before a nested type), Namespace (null without one), ToString.
 * The FullName of a generic type names the assembly of every type argument with its version: that version is the
 * version of the runtime, so it is personality-dependent (program~runtime).  It is given when every argument is a
 * type of the base library, and refused by name for others.
 *
 * System.Enum: Parse, TryParse, IsDefined, GetName, GetNames, GetValues, GetUnderlyingType, HasFlag, CompareTo and
 * ToString(format), for the enums of the program and the enums of the base library this flavour knows.  The names of
 * an enum are in the order of their values as unsigned numbers (CilProgram~enumSorted, dev7), which is the order
 * GetNames gives and the order in which Parse looks.
 *
 * Every rule and every text of an exception here was read from the output of the .NET runtimes 8 to 11
 * (tests/assemblies/csharp17.cs, csharp18.cs; tests/witness/real_dotnet.rex part K).
 *
 * dev14: IsAssignableFrom, IsInstanceOfType, IsSubclassOf; GetHashCode of an enum of int16 (it is its number).
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2); dev14: Claude (Sonnet 5.6).
 */
::requires "CilCore.cls"
::requires "CilHeap.cls"
::requires "CilLetters.cls"
::options digits 45

::class CilTypes public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::method init
  expose env
  use arg env
::method cpu
  expose env
  return env~cpu
::method heap
  expose env
  return env~cpu~heap
::method has
  use arg o
  parse value o~name with owner "::" .
  if owner=="System.Type" | owner=="System.Enum" | owner=="System.Reflection.MemberInfo" | o~name=="System.Nullable::GetUnderlyingType" then return .true
  return o~name~right(9)=="::GetType" & o~paramTypes~items=0      /* Object.GetType, however the compiler names the class */
::method bool
  use arg b
  if b then return .CilValue~new("I4",1)
  return .CilValue~new("I4",0)
::method text                              /* a new string object */
  use arg t
  return .CilValue~new("O",self~heap~newString(t))
::method null
  return .CilValue~new("O",0)

/* ---------- type objects ---------- */
::method canonical                         /* one name for a type, however the program wrote it: "class System.Int32" is int32 */
  use arg name
  if name~right(2)=="[]" then return self~canonical(name~left(name~length-2))"[]"
  select
    when name~left(6)=="class " then r=name~substr(7)
    when name~left(10)=="valuetype " then r=name~substr(11)
    otherwise return name
  end
  known="System.SByte int8 System.Byte uint8 System.Int16 int16 System.UInt16 uint16 System.Char char System.Boolean bool System.Int32 int32 System.UInt32 uint32 System.Int64 int64 System.UInt64 uint64"
  known=known "System.Single float32 System.Double float64 System.IntPtr native_int System.UIntPtr native_uint System.String string System.Object object"
  p=wordpos(r,known)
  if p>0 then return known~word(p+1)~translate(" ","_")
  c=self~cpu~program~classes[r]
  if c\==.nil then do
    if c~isValueType then return "valuetype" r
    return "class" r
  end
  if cilBaseStruct(r) | cilGuestStruct(r) then return "valuetype" r
  if cilBaseEnum(r)\==.nil then return "valuetype" r
  return name
::method typeObject                        /* -> the one object of the type with this name */
  use arg name
  heap=self~heap
  name=self~canonical(name)
  n=heap~at("TYPE."name)
  if n==.nil then do
    n=heap~allocate(.CilObject~new("class System.RuntimeType",0,name))
    heap~set("TYPE."name,n)
  end
  return .CilValue~new("O",n)
::method typeOfObject                      /* the type object n was made as */
  use arg n
  heap=self~heap
  t=heap~object(n)~type
  if t~left(4)=="box " then return t~substr(5)
  if t~right(2)=="[]" then do                  /* an array of an enum keeps the integers; what it was made as is kept beside it */
    declared=heap~at("ET."n)
    if declared\==.nil then return declared"[]"
  end
  return t
::method typeName                          /* the type a type object stands for; null: the exception */
  expose env
  use arg o,value
  if value~kind\=="O" then env~refuse(o)
  if value~v=0 then self~cpu~throw("System.NullReferenceException",o~signature "of a type that is null")
  ob=self~heap~object(value~v)
  if ob~type\=="class System.RuntimeType" then self~cpu~badTypes("needs a type object for" o~signature", and has" self~heap~describe(value~v))
  return ob~text
::method arguments                         /* "a,b<c,d>" -> the parts between the commas that are not inside <> */
  use arg list
  out=.array~new; depth=0; from=1
  do k=1 to list~length
    c=list~subchar(k)
    if c=="<" then depth=depth+1
    if c==">" then depth=depth-1
    if c=="," & depth=0 then do; out~append(list~substr(from,k-from)); from=k+1; end
  end
  out~append(list~substr(from))
  return out
/* What is known of a type -> a Directory:
 *   NAME, TEXT (ToString), FULL (.nil: not modelled), SPACE (.nil: the type has no namespace),
 *   KIND   primitive | struct | enum | class | interface | array | value? | class?   (the last two: of another assembly, not known here)
 *   BASE   the type it extends as this flavour names it; "": it has none; .nil: not known
 *   CORE   .true: a type of the base library (System.Private.CoreLib) that is no generic and no array */
::method facts
  use arg o,t
  program=self~cpu~program
  d=.directory~new
  d~core=.false
  if t~right(2)=="[]" then do
    e=self~facts(o,t~left(t~length-2))
    d~name=e~name"[]"; d~text=e~text"[]"; d~space=e~space; d~kind="array"; d~base="class System.Array"
    d~full=e~full; if d~full\==.nil then d~full=d~full"[]"
    return d
  end
  if t~left(18)=="class Alchemy.Grid" then do      /* int[,] (dev32) */
    e=self~facts(o,.CilTypeNames~split(t)[2][1]); tail="["copies(",",t~substr(19,1)-1)"]"
    d~name=e~name||tail; d~text=e~text||tail; d~space=e~space; d~kind="array"; d~base="class System.Array"
    d~full=e~full; if d~full\==.nil then d~full=d~full||tail
    return d
  end
  select
    when t~left(10)=="valuetype " then do; r=t~substr(11); value=.true; end
    when t~left(6)=="class " then do; r=t~substr(7); value=.false; end
    otherwise
      r=cilSystemName(t)
      if r==t then call fault "NOT_MODELLED","the type" t "as a type object ("o~signature")","Types of the program, of the base library, and arrays of them have a type object. A pointer and a type parameter have none here."
      d~name=r~substr(8); d~text=r; d~full=r; d~space="System"; d~core=.true
      d~kind="primitive"; d~base="class System.ValueType"
      if t=="string" then do; d~kind="class"; d~base="object"; end
      if t=="object" then do; d~kind="class"; d~base=""; end
      return d
  end
  list=""; outer=r
  s=.CilTypeNames~split(r); p=0                /* a name the compiler makes has < and > of its own: P/<Main>d__0 (dev24) */
  if s\==.nil then do; p=1; outer=s[1]; list=s[2]~toString("L",","); end
  parse var outer top "/" .
  lastDot=top~lastPos(".")
  d~space=.nil; if lastDot>0 then d~space=top~left(lastDot-1)
  if outer~pos("/")>0 then d~name=outer~substr(outer~lastPos("/")+1)
  else d~name=outer~substr(lastDot+1)
  plus=outer~changeStr("/","+")
  d~text=plus; d~full=plus
  if p>0 then do
    texts=.array~new; fulls=.array~new
    do a over self~arguments(list)
      f=self~facts(o,a)
      texts~append(f~text)
      if f~core then fulls~append("["f~full", System.Private.CoreLib, Version="program~runtime".0.0.0, Culture=neutral, PublicKeyToken=7cec85d7bea7798e]")
      else fulls=.nil
      if fulls==.nil then leave
    end
    if fulls==.nil then do                     /* the texts of all, also when a full name is not modelled */
      texts=.array~new
      do a over self~arguments(list); texts~append(self~facts(o,a)~text); end
      d~full=.nil
    end
    else d~full=plus"["fulls~toString("L",",")"]"
    d~text=plus"["texts~toString("L",",")"]"
  end
  c=program~classes[r]; if c==.nil then c=program~classes[outer]        /* a generic class with its types (dev23) */
  if c\==.nil then if c~hidden then call fault "NOT_MODELLED","the type of this object ("o~signature"): a class of the inside of the .NET library, as a query of LINQ is","Ask for the type of what ToList or ToArray gives."
  select
    when value & c\==.nil then do
      d~kind="struct"; d~base="class System.ValueType"
      if c~enumType\=="" then do; d~kind="enum"; d~base="class System.Enum"; end
      if outer~left(7)=="System." then d~core=.true        /* an enum of the base library that every program has */
    end
    when value & cilBaseEnum(outer)\==.nil then do; d~kind="enum"; d~base="class System.Enum"; d~core=.true; end
    when value & cilBaseStruct(outer) then do; d~kind="struct"; d~base="class System.ValueType"; d~core=.true; end
    when value then do; d~kind="value?"; d~base=.nil; end
    when c\==.nil then do
      if c~isInterface then do; d~kind="interface"; d~base=""; end
      else do
        d~kind="class"; d~base="class" c~parent
        if c~parent=="System.Object" then d~base="object"
      end
    end
    when cilBaseParent(outer)\=="" then do
      d~kind="class"; d~base="class" cilBaseParent(outer); d~core=.true
      if cilBaseParent(outer)=="System.Object" then d~base="object"
    end
    when outer=="System.Enum" then do; d~kind="class"; d~base="class System.ValueType"; d~core=.true; end
    when outer=="System.Type" then do; d~kind="class"; d~base="class System.Reflection.MemberInfo"; d~core=.true; end
    when wordpos(outer,"System.ValueType System.Array System.Text.StringBuilder System.Reflection.MemberInfo System.Collections.Generic.List`1 System.Collections.Generic.Dictionary`2 System.ArrayEnumerator")>0 then do
      d~kind="class"; d~base="object"; d~core=(p=0)
    end
    when outer=="System.RuntimeType" then do; d~kind="class"; d~base=.nil; d~core=.true; end
    otherwise d~kind="class?"; d~base=.nil
  end
  return d
::method known                             /* the kind of a type, or the refusal by name: the type is of another assembly and not known here */
  use arg o,t
  f=self~facts(o,t)
  if f~kind~right(1)=="?" then call fault "NOT_MODELLED",o~signature "of the type" f~text", a type of another assembly that this flavour does not know","Known: the types of the program, the primitive types, string, object, Decimal, DateTime, TimeSpan, the exceptions of the base library, DayOfWeek, DateTimeKind, Enum, ValueType, Array, List and Dictionary."
  return f

/* ---------- the calls ---------- */
::method serve
  expose env
  use arg o,args
  parse value o~name with owner "::" member
  key=member"("o~paramTypes~toString("L",",")")"
  if owner=="System.Enum" then return self~serveEnum(o,key,member,args)
  cpu=self~cpu; heap=self~heap
  select
    when member=="GetUnderlyingType" then do         /* of Nullable (dev25); that of Enum is in serveEnum */
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","GetUnderlyingType of null","Value cannot be null. (Parameter 'nullableType')")
      t=self~typeName(o,args[1])
      if t~left(28)\=="valuetype System.Nullable`1<" then return .CilValue~new("O",0)
      return self~typeObject(.CilTypeNames~split(t~substr(11))[2][1])
    end
    when member=="GetType" & o~paramTypes~items=0 then do
      if args[1]~kind\=="O" then env~refuse(o)
      if args[1]~v=0 then cpu~throw("System.NullReferenceException","GetType of null")
      return self~typeObject(self~typeOfObject(args[1]~v))
    end
    when key=="GetTypeFromHandle(valuetype System.RuntimeTypeHandle)" then do
      if args[1]~kind\=="H" then env~refuse(o)
      t=cpu~program~declaredTypes[args[1]~v]            /* an array of an enum by the name of the enum */
      if t==.nil then t=cpu~program~types[args[1]~v]
      if t==.nil then call fault "NOT_MODELLED","Type.GetTypeFromHandle of the handle 0x"d2x(args[1]~v,8)", which is no handle of a type","ldtoken of a type gives the handle of a type."
      return self~typeObject(self~open(t))
    end
    when key=="MakeGenericType(class System.Type[])" then do      /* dev38 */
      t=self~typeName(o,args[1]); n=self~parameters(t); called="instantiation"; if cpu~program~runtime>=10 then called="typeArguments"
      if n=0 then cpu~throw("System.InvalidOperationException","MakeGenericType of a type that is no definition",self~facts(o,t)~text "is not a GenericTypeDefinition. MakeGenericType may only be called on a type for which Type.IsGenericTypeDefinition is true.")
      if args[2]~v=0 then cpu~throw("System.ArgumentNullException","MakeGenericType of null","Value cannot be null. (Parameter '"called"')")
      given=heap~object(args[2]~v)~length; l=""
      do k=0 to given-1
        v=heap~element(args[2]~v,k); if v~v=0 then cpu~throw("System.ArgumentNullException","MakeGenericType with a null","Value cannot be null.")
        a=self~typeName(o,v); if self~parameters(a)>0 then call fault "NOT_MODELLED",o~signature "with a type that is a definition itself","Closed types are served."
        if k>0 then l=l","; l=l||a
      end
      if given\=n then cpu~throw("System.ArgumentException","MakeGenericType with another number of types","The number of generic arguments provided doesn't equal the arity of the generic type definition. (Parameter '"called"')")
      cpu~program~generics~ensure(t"<"l">")
      return self~typeObject(t"<"l">")
    end
    when key=="op_Equality(class System.Type,class System.Type)" then return self~bool(args[1]~v=args[2]~v)
    when key=="op_Inequality(class System.Type,class System.Type)" then return self~bool(args[1]~v\=args[2]~v)
    /* ---- one type against another (dev14); the first argument is the type that is asked ---- */
    when key=="IsAssignableFrom(class System.Type)" then do
      t=self~typeName(o,args[1])
      if args[2]~kind\=="O" then env~refuse(o)
      if args[2]~v=0 then return self~bool(.false)
      return self~bool(self~assignable(o,t,self~typeName(o,args[2])))
    end
    when key=="IsInstanceOfType(object)" then do
      t=self~typeName(o,args[1])
      if args[2]~kind\=="O" then env~refuse(o)
      if args[2]~v=0 then return self~bool(.false)
      return self~bool(self~assignable(o,t,self~canonical(self~typeOfObject(args[2]~v))))
    end
    when key=="IsSubclassOf(class System.Type)" then do
      t=self~typeName(o,args[1])
      if args[2]~kind\=="O" then env~refuse(o)
      if args[2]~v=0 then cpu~throw("System.ArgumentNullException","Type.IsSubclassOf of null","Value cannot be null. (Parameter 'type')")
      other=self~typeName(o,args[2])
      if t==other then return self~bool(.false)
      /* as measured: an interface has no base type, and IsSubclassOf(typeof(object)) of it is true all the same */
      if other=="object" then if right(t,2)\=="[]" then if self~facts(o,t)~kind=="interface" then return self~bool(.true)
      return self~bool(self~hasBase(o,t,other))
    end
    when key=="Equals(class System.Type)" | key=="Equals(object)" then do
      t=self~typeName(o,args[1])
      return self~bool(args[1]~v=args[2]~v)
    end
    otherwise nop
  end
  if args~items\=1 then env~refuse(o)
  t=self~typeName(o,args[1])
  select
    when key=="get_Assembly()" then do                  /* dev18: only of the types of System.Data.SqlClient, whose version was measured */
      if t~left(28)\=="class System.Data.SqlClient." then call fault "NOT_MODELLED","the assembly of" self~facts(o,t)~text "("o~signature")","The assembly is given for the types of System.Data.SqlClient."
      return .CilValue~new("O",heap~newObject("System.Reflection.Assembly"))
    end
    when key=="get_Name()" then return self~text(self~facts(o,t)~name)
    when key=="ToString()" then return self~text(self~facts(o,t)~text)
    when key=="get_FullName()" then do
      f=self~facts(o,t)
      if f~full==.nil then call fault "NOT_MODELLED","the FullName of" f~text": it names the assembly of every type argument, and one of them is not a plain type of the base library","The FullName of a generic type is given when its arguments are primitive types, string, object, Decimal, DateTime, TimeSpan or an exception of the base library. Name and ToString() are given for every type."
      return self~text(f~full)
    end
    when key=="get_Namespace()" then do
      f=self~facts(o,t)
      if f~space==.nil then return self~null
      return self~text(f~space)
    end
    when key=="get_IsEnum()" then return self~bool(self~known(o,t)~kind=="enum")
    when key=="get_IsValueType()" & self~parameters(t)>0 then return self~bool(t~left(10)=="valuetype ")
    when key=="get_IsValueType()" then return self~bool(wordpos(self~known(o,t)~kind,"enum struct primitive")>0)
    when key=="get_IsClass()" then return self~bool(wordpos(self~known(o,t)~kind,"class array")>0)
    when key=="get_IsInterface()" then return self~bool(self~known(o,t)~kind=="interface")
    when key=="get_IsArray()" then return self~bool(t~right(2)=="[]" | t~left(18)=="class Alchemy.Grid")
    when key=="get_IsPrimitive()" then return self~bool(self~known(o,t)~kind=="primitive")
    when key=="get_BaseType()" then do
      f=self~known(o,t)
      if f~base==.nil then call fault "NOT_MODELLED","the BaseType of" f~text,"The base type is given for the types of the program, the primitive types, string, object, arrays, Decimal, DateTime, TimeSpan, the exceptions of the base library, Enum, ValueType, Array, Type, List and Dictionary."
      if f~base=="" then return self~null
      return self~typeObject(f~base)
    end
    /* ---- types with types (dev38) ---- */
    when key=="get_IsGenericType()" then return self~bool(self~parameters(t)>0 | self~split(t)\==.nil)
    when key=="get_IsGenericTypeDefinition()" | key=="get_ContainsGenericParameters()" then return self~bool(self~parameters(t)>0)
    when key=="get_IsConstructedGenericType()" then return self~bool(self~split(t)\==.nil)
    when key=="GetGenericTypeDefinition()" then do
      if self~parameters(t)>0 then return args[1]
      s=self~split(t); if s==.nil then self~cpu~throw("System.InvalidOperationException","GetGenericTypeDefinition of a type without types","This operation is only valid on generic types.")
      return self~typeObject(self~open(s[1]))
    end
    when key=="GetGenericArguments()" | key=="get_GenericTypeArguments()" then do
      l=.array~new
      if self~parameters(t)>0 then do; if key=="GetGenericArguments()" then call fault "NOT_MODELLED",o~signature "of a definition","The types of a closed type are given."; end
      else do; if key=="GetGenericArguments()" then do while t~right(2)=="[]"; t=t~left(t~length-2); end; s=self~split(t); if s\==.nil then l=s[2]; end      /* of an array: those of its elements, as measured */
      a=heap~newArray("class System.Type",l~items); do k=1 to l~items; heap~setElement(a,k-1,self~typeObject(l[k])); end
      return .CilValue~new("O",a)
    end
    when key=="GetElementType()" then do
      if t~right(2)\=="[]" then return self~null
      return self~typeObject(t~left(t~length-2))
    end
    otherwise env~refuse(o)
  end

::method split private                     /* "class N<a,b>" -> array("class N", array(a, b)); .nil for an array or a type without types */
  use arg t
  if t~right(1)\==">" then return .nil
  return .CilTypeNames~split(t)
::method parameters private                /* of a definition (List<>): how many types it takes; 0: it is none */
  use arg t
  k=t~lastPos("`"); if k=0 then return 0
  n=t~substr(k+1); if datatype(n,"W") then return n
  return 0
::method open private                      /* a definition has one name, whether it is a struct or not */
  use arg t
  if self~parameters(t)=0 then return t
  name=.CilTypeNames~bare(t); program=self~cpu~program; c=program~classes[name]
  value=(name=="System.Nullable`1" | name=="System.Collections.Generic.KeyValuePair`2" | name~left(18)=="System.ValueTuple`")
  if \value then if cilGuestStruct(name)=1 then value=.true
  if \value & c\==.nil then value=c~isValueType
  if value then return "valuetype" name
  return "class" name
/* Is wanted among the types that t comes from?  Every step of the way must be known. */
::method hasBase
  use arg o,t,wanted
  current=t
  do forever
    base=self~known(o,current)~base
    if base==.nil then call fault "NOT_MODELLED",o~signature": the base type of" self~facts(o,current)~text,"The base type is not given for this type."
    if base=="" then return .false
    current=self~canonical(base)
    if current==wanted then return .true
  end
/* May a value of the type source stand where the type target is asked for (Type.IsAssignableFrom)? */
::method assignable
  use arg o,target,source
  if target==source then return .true
  if target=="object" then return .true
  if target~right(2)=="[]" then do
    if source~right(2)\=="[]" then return .false
    /* an array of another type: int[] takes a uint[] and an array of an int enum, object[] takes a string[] */
    call fault "NOT_MODELLED",o~signature "of an array of one type against an array of another","An array type against itself, object and System.Array is modelled."
  end
  wanted=self~known(o,target)
  /* a type object comes from TypeInfo, Type, MemberInfo and object; only the last three can be named here */
  if source=="class System.RuntimeType" then return target=="class System.Type" | target=="class System.Reflection.MemberInfo"
  if wanted~kind=="interface" then do          /* an interface of the program: only a type of the program can have it */
    if source~right(2)=="[]" then return .false
    program=self~cpu~program
    parse value source with . rest
    if rest=="" then return .false
    if program~classes[rest]==.nil then return .false
    return program~isA(rest,substr(target,7))
  end
  return self~hasBase(o,source,target)

/* ---------- System.Enum ---------- */
::method enumClass                         /* the enum a type object names -> its name; or the exception the runtime throws */
  expose env
  use arg o,value
  cpu=self~cpu
  if value~kind\=="O" then env~refuse(o)
  if value~v=0 then cpu~throw("System.ArgumentNullException",o~signature "of a type that is null","Value cannot be null. (Parameter 'enumType')")
  t=self~typeName(o,value)
  if t~left(10)=="valuetype " then do
    c=cpu~program~classes[t~substr(11)]
    if c\==.nil then if c~enumType\=="" then return t~substr(11)
    if c==.nil then if \cilBaseStruct(t~substr(11)) then call fault "NOT_MODELLED",o~signature "of" t~substr(11)", a type of another assembly that this flavour does not know","The enums of the program, System.DayOfWeek and System.DateTimeKind are known."
  end
  if t~left(6)=="class " then if cpu~program~classes[t~substr(7)]==.nil then if self~facts(o,t)~kind=="class?" then call fault "NOT_MODELLED",o~signature "of" t~substr(7)", a type of another assembly that this flavour does not know","The enums of the program, System.DayOfWeek and System.DateTimeKind are known."
  cpu~throw("System.ArgumentException",o~signature "of" t", which is no enum","Type provided must be an Enum. (Parameter 'enumType')")
::method genericEnum                       /* the enum a generic method is used with: Enum.Parse<Colour> */
  expose env
  use arg o
  if o~methodTypes~items\=1 then env~refuse(o)
  t=o~methodTypes[1]
  if t~left(10)=="valuetype " then do
    c=self~cpu~program~classes[t~substr(11)]
    if c\==.nil then if c~enumType\=="" then return t~substr(11)
  end
  call fault "NOT_MODELLED",o~signature "used with" t,"The method is modelled for the enums of the program, System.DayOfWeek and System.DateTimeKind."
::method stackValue                        /* the unsigned value u of an enum as the stack has it */
  use arg name,u
  type=self~cpu~program~classes[name]~enumType
  n=cilTypeBytes(type)
  if cilTypeSigned(type) then u=signed(u,n)
  if n=8 then return .CilValue~new("I8",signed(wrap(u,8),8))
  return .CilValue~new("I4",signed(wrap(u,4),4))
::method unsignedOf                        /* a value from the stack as the unsigned number of the enum's size */
  use arg name,value
  return wrap(value~v,cilTypeBytes(self~cpu~program~classes[name]~enumType))
::method boxOf                             /* a boxed value of the enum */
  use arg name,u
  return .CilValue~new("O",self~heap~newBox("valuetype" name,self~stackValue(name,u)))
::method enumBox                           /* a boxed enum -> array(name, unsigned value); anything else -> .nil */
  use arg value
  if value~kind\=="O" then return .nil
  if value~v=0 then return .nil
  t=self~heap~object(value~v)~type
  if t~left(14)\=="box valuetype " then return .nil
  name=t~substr(15)
  c=self~cpu~program~classes[name]
  if c==.nil then return .nil
  if c~enumType=="" then return .nil
  return .array~of(name,self~unsignedOf(name,self~heap~boxed(value~v)))
::method sorted                            /* array(values, names) in the order of the runtime, or the refusal */
  use arg o,name
  s=self~cpu~program~enumSorted(name)
  if s==.nil then call fault "NOT_MODELLED",o~signature "of the enum" name": the order of its names is not modelled","Names with one value are sorted by the runtime; the sort of an enum with very many names that are far out of order is not modelled."
  return s
::method definedIndex                      /* where the value is among the sorted values, as the runtime looks: 0 when it is not there */
  use arg values,u
  count=values~items
  if count<=32 then do
    do k=1 to count
      if values[k]=u then return k
    end
    return 0
  end
  lo=0; hi=count-1                             /* a search by halves, as SpanHelpers.BinarySearch does it */
  do while lo<=hi
    mid=lo+(hi-lo)%2
    if values[mid+1]=u then return mid+1
    if values[mid+1]<u then lo=mid+1
    else hi=mid-1
  end
  return 0
::method typeText                          /* a type as a text of the runtime names it */
  use arg o,t
  return self~facts(o,t)~text
/* White space as System.Char.IsWhiteSpace knows it, in UTF-8. */
::method whiteAt                           /* how many bytes of white space begin at k: 0 when none */
  use arg t,k
  c=t~subchar(k)
  if c=="" then return 0
  if c==" " | (c>>="09"x & c<<="0D"x) then return 1      /* the strict comparison: the other one drops blanks and tabs first */
  if c<<"C2"x then return 0
  two=t~substr(k,2); three=t~substr(k,3)
  if two=="C285"x | two=="C2A0"x then return 2
  if three=="E19A80"x | three=="E280A8"x | three=="E280A9"x | three=="E280AF"x | three=="E2819F"x | three=="E38080"x then return 3
  if three>>="E28080"x & three<<="E2808A"x then return 3
  return 0
::method trimStart
  use arg t
  k=1
  do forever
    n=self~whiteAt(t,k)
    if n=0 then leave
    k=k+n
  end
  return t~substr(k)
::method trimEnd
  use arg t
  do forever
    n=t~length; cut=0
    if n>=1 then if self~whiteAt(t,n)=1 then cut=1
    if cut=0 then if n>=2 then if self~whiteAt(t,n-1)=2 then cut=2
    if cut=0 then if n>=3 then if self~whiteAt(t,n-2)=3 then cut=3
    if cut=0 then leave
    t=t~left(n-cut)
  end
  return t
/* Two texts without regard to case, as the ordinal comparison of the runtime does it (dev36: with the table of all characters): 1 the same, 0 not */
::method sameFolded
  use arg one,two
  return .CilLetters~folded(.CilLetters~wide(one))==.CilLetters~folded(.CilLetters~wide(two))
::method units                             /* UTF-8 -> its characters, one entry for every UTF-16 code unit (a second, empty one beyond U+FFFF) */
  use arg t
  out=.array~new; k=1
  do while k<=t~length
    c=t~subchar(k)
    select
      when c<<"80"x then n=1
      when c<<"E0"x then n=2
      when c<<"F0"x then n=3
      otherwise n=4
    end
    out~append(t~substr(k,n)); if n=4 then out~append("")
    k=k+n
  end
  return out
::method bitOr
  use arg a,b
  return c2d(bitor(d2c(a,8),d2c(b,8)))
/* Enum.Parse and Enum.TryParse: the text of an enum -> array(status, value, the text as the exception names it).
 *   OK        value is the unsigned number
 *   EMPTY     nothing but white space
 *   OVERFLOW  a number that the type of the enum does not hold
 *   NOTFOUND  a name the enum does not have
 * The rules, as measured: the white space before the text is dropped.  A text that begins with a digit or a sign
 * is read as a number of the enum's type (white space and NUL characters may follow it); a number that does not fit
 * is an overflow; a text that is no number after all is looked up as names.  Names stand between commas, each
 * without the white space around it; the result has the bits of all of them.  A name is looked for from the lowest
 * value up, and the first that fits is taken. */
::method parsed
  use arg o,name,text,ignoreCase
  c=self~cpu~program~classes[name]
  bytes=cilTypeBytes(c~enumType)
  v=self~trimStart(text)
  if v=="" then return .array~of("EMPTY",0,v)
  first=v~left(1)
  if pos(first,"0123456789-+")>0 then do
    body=v; if first=="-" | first=="+" then body=v~substr(2)
    k=verify(body,"0123456789")
    if k=0 then do; digits_=body; rest=""; end
    else do; digits_=body~left(k-1); rest=body~substr(k); end
    k=verify(rest,"090A0B0C0D20"x); if k=0 then rest=""; else rest=rest~substr(k)
    if digits_\=="" & verify(rest,"00"x)=0 then do
      d=digits_~strip("L","0"); if d=="" then d=0
      if d~length>30 then return .array~of("OVERFLOW",0,v)
      if first=="-" then d=-d
      if cilTypeSigned(c~enumType) then do; low=-(2**(8*bytes-1)); high=2**(8*bytes-1)-1; end
      else do; low=0; high=2**(8*bytes)-1; end
      if d<low | d>high then return .array~of("OVERFLOW",0,v)
      return .array~of("OK",wrap(d,bytes),v)
    end
  end
  s=self~sorted(o,name); values=s[1]; names=s[2]
  result=0; rest=v
  do forever
    p=rest~pos(",")
    if p=0 then do; part=rest; rest=""; end
    else do; part=rest~left(p-1); rest=rest~substr(p+1); end      /* nothing behind the last comma: an empty name, which no enum has */
    part=self~trimEnd(self~trimStart(part))
    found=0
    do k=1 to names~items
      if names[k]==part then found=k
      else if ignoreCase then do
        same=self~sameFolded(part,names[k])
        if same<0 then call fault "NOT_MODELLED",o~signature 'of "'text'" without regard to case, for the enum' name": whether" '"'part'" is the name' names[k] "depends on the upper case of a letter that is not ASCII","Upper and lower case are modelled for the letters of ASCII."
        if same=1 then found=k
      end
      if found>0 then leave
    end
    if found=0 then return .array~of("NOTFOUND",0,v)
    result=self~bitOr(result,values[found])
    if p=0 then leave
  end
  return .array~of("OK",result,v)
::method overflowText
  use arg type
  select case type
    when "int8" then what="a signed byte"
    when "uint8" then what="an unsigned byte"
    when "int16" then what="an Int16"
    when "uint16" then what="a UInt16"
    when "int32" then what="an Int32"
    when "uint32" then what="a UInt32"
    when "int64" then what="an Int64"
    otherwise what="a UInt64"
  end
  return "Value was either too large or too small for" what"."
::method parseOrThrow                      /* Enum.Parse -> the unsigned value */
  use arg o,name,textValue,ignoreCase
  cpu=self~cpu
  if textValue~v=0 then cpu~throw("System.ArgumentNullException","Enum.Parse of a string that is null","Value cannot be null. (Parameter 'value')")
  r=self~parsed(o,name,self~heap~object(textValue~v)~text,ignoreCase)
  select case r[1]
    when "EMPTY" then cpu~throw("System.ArgumentException","Enum.Parse of a text with nothing in it","Must specify valid information for parsing in the string. (Parameter 'value')")
    when "OVERFLOW" then cpu~throw("System.OverflowException",'"'r[3]'" does not fit in the type of the enum' name,self~overflowText(cpu~program~classes[name]~enumType))
    when "NOTFOUND" then cpu~throw("System.ArgumentException",'the enum' name 'has no "'r[3]'"',"Requested value '"r[3]"' was not found.")
    otherwise nop
  end
  return r[2]
::method serveEnum
  expose env
  use arg o,key,member,args
  cpu=self~cpu; heap=self~heap; program=cpu~program
  select
    /* ---- text -> value ---- */
    when key=="Parse(class System.Type,string)" | key=="Parse(class System.Type,string,bool)" then do
      name=self~enumClass(o,args[1])
      ignore=.false; if args~items=3 then ignore=args[3]~v\=0
      return self~boxOf(name,self~parseOrThrow(o,name,args[2],ignore))
    end
    when key=="Parse(string)" | key=="Parse(string,bool)" then do
      name=self~genericEnum(o)
      ignore=.false; if args~items=2 then ignore=args[2]~v\=0
      return self~stackValue(name,self~parseOrThrow(o,name,args[1],ignore))
    end
    when key=="TryParse(string,!!0&)" | key=="TryParse(string,bool,!!0&)" then do
      name=self~genericEnum(o)
      place=args[args~items]
      if place~kind\=="&" then env~refuse(o)
      ignore=.false; if args~items=3 then ignore=args[2]~v\=0
      r=.array~of("NULL",0)
      if args[1]~v\=0 then r=self~parsed(o,name,heap~object(args[1]~v)~text,ignore)
      if r[1]\=="OK" then do; place~v~put(self~stackValue(name,0)); return self~bool(.false); end
      place~v~put(self~stackValue(name,r[2]))
      return self~bool(.true)
    end
    /* ---- the names and the values ---- */
    when key=="GetNames(class System.Type)" | key=="GetNames()" then do
      if args~items=1 then name=self~enumClass(o,args[1]); else name=self~genericEnum(o)
      names=self~sorted(o,name)[2]
      a=heap~newArray("string",names~items)
      do k=1 to names~items; heap~setElement(a,k-1,self~text(names[k])); end
      return .CilValue~new("O",a)
    end
    when key=="GetValues(class System.Type)" | key=="GetValues()" then do
      if args~items=1 then name=self~enumClass(o,args[1]); else name=self~genericEnum(o)
      values=self~sorted(o,name)[1]
      type=program~classes[name]~enumType
      a=heap~newArray(type,values~items)
      heap~set("ET."a,"valuetype" name)
      do k=1 to values~items; heap~setElement(a,k-1,cilStore(self~stackValue(name,values[k]),type)); end
      return .CilValue~new("O",a)
    end
    when key=="GetUnderlyingType(class System.Type)" then return self~typeObject(program~classes[self~enumClass(o,args[1])]~enumType)
    when key=="IsDefined(!!0)" | key=="GetName(!!0)" then do
      name=self~genericEnum(o)
      s=self~sorted(o,name)
      k=self~definedIndex(s[1],self~unsignedOf(name,args[1]))
      if member=="IsDefined" then return self~bool(k>0)
      if k=0 then return self~null
      return self~text(s[2][k])
    end
    when key=="IsDefined(class System.Type,object)" then do
      /* as measured: a value of the enum itself; a name; an integer or a char of exactly the enum's type.  Another enum,
         another integer and everything else are three different exceptions. */
      name=self~enumClass(o,args[1])
      if args[2]~v=0 then cpu~throw("System.ArgumentNullException","Enum.IsDefined of null","Value cannot be null. (Parameter 'value')")
      s=self~sorted(o,name)
      b=self~enumBox(args[2])
      if b\==.nil then do
        if b[1]\==name then cpu~throw("System.ArgumentException","Enum.IsDefined of a" b[1] "for the enum" name,"Object must be the same type as the enum. The type passed in was '"self~typeText(o,"valuetype" b[1])"'; the enum type was '"self~typeText(o,"valuetype" name)"'.")
        return self~bool(self~definedIndex(s[1],b[2])>0)
      end
      t=heap~object(args[2]~v)~type
      if t=="string" then do                   /* a name, letter for letter */
        do n over s[2]; if n==heap~object(args[2]~v)~text then return self~bool(.true); end
        return self~bool(.false)
      end
      if t~left(4)=="box " then if wordpos(t~substr(5),"int8 uint8 int16 uint16 int32 uint32 int64 uint64 char")>0 then do
        inner=t~substr(5); under=program~classes[name]~enumType
        if inner\==under then cpu~throw("System.ArgumentException","Enum.IsDefined of" inner "for the enum" name "of" under,"Enum underlying type and the object must be same type or object must be a String. Type passed in was '"cilSystemName(inner)"'; the enum underlying type was '"cilSystemName(under)"'.")
        return self~bool(self~definedIndex(s[1],self~unsignedOf(name,heap~boxed(args[2]~v)))>0)
      end
      cpu~throw("System.InvalidOperationException","Enum.IsDefined of" heap~describe(args[2]~v),"Unknown enum type.")
    end
    when key=="GetName(class System.Type,object)" then do
      /* as measured: the value of any enum, any integer or a char.  It is the value of a name when, made as long as
         64 bits with its sign, it is what the value of the name is at 64 bits: -1 as int32 is the highest uint64. */
      name=self~enumClass(o,args[1])
      if args[2]~v=0 then cpu~throw("System.ArgumentNullException","Enum.GetName of null","Value cannot be null. (Parameter 'value')")
      s=self~sorted(o,name)
      under=program~classes[name]~enumType
      b=self~enumBox(args[2])
      t=heap~object(args[2]~v)~type
      inner=""
      if b\==.nil then inner=program~classes[b[1]]~enumType
      else if t~left(4)=="box " then if wordpos(t~substr(5),"int8 uint8 int16 uint16 int32 uint32 int64 uint64 char")>0 then inner=t~substr(5)
      if inner=="" then cpu~throw("System.ArgumentException","Enum.GetName of" heap~describe(args[2]~v),"The value passed in must be an enum base or an underlying type for an enum, such as an Int32. (Parameter 'value')")
      n=cilTypeBytes(inner)
      x=wrap(heap~boxed(args[2]~v)~v,n)
      if cilTypeSigned(inner) then x=signed(x,n)
      x=wrap(x,8)                              /* at 64 bits */
      m=cilTypeBytes(under)
      if cilTypeSigned(under) then do
        x=signed(x,8)
        if x< -(2**(8*m-1)) | x>2**(8*m-1)-1 then return self~null
      end
      else if x>2**(8*m)-1 then return self~null
      k=self~definedIndex(s[1],wrap(x,m))
      if k=0 then return self~null
      return self~text(s[2][k])
    end
    when key=="TryParse(class System.Type,string,object&)" | key=="TryParse(class System.Type,string,bool,object&)" then do
      name=self~enumClass(o,args[1])
      place=args[args~items]
      if place~kind\=="&" then env~refuse(o)
      ignore=.false; if args~items=4 then ignore=args[3]~v\=0
      r=.array~of("NULL",0)
      if args[2]~v\=0 then r=self~parsed(o,name,heap~object(args[2]~v)~text,ignore)
      if r[1]\=="OK" then do; place~v~put(self~null); return self~bool(.false); end
      place~v~put(self~boxOf(name,r[2]))
      return self~bool(.true)
    end
    when member=="ToObject" & args~items=2 & wordpos(o~paramTypes[2],"int8 uint8 int16 uint16 int32 uint32 int64 uint64")>0 then do
      name=self~enumClass(o,args[1])           /* the integer, cut to the size of the enum */
      return self~boxOf(name,self~unsignedOf(name,args[2]))
    end
    when key=="ToObject(class System.Type,object)" then do
      name=self~enumClass(o,args[1])
      t=""; if args[2]~v\=0 then t=heap~object(args[2]~v)~type
      if t=="string" then cpu~throw("System.ArgumentException","Enum.ToObject of a string","The value passed in must be an enum base or an underlying type for an enum, such as an Int32. (Parameter 'value')")
      integer=self~enumBox(args[2])\==.nil
      if \integer then if t~left(4)=="box " then integer=wordpos(t~substr(5),"int8 uint8 int16 uint16 int32 uint32 int64 uint64")>0
      if \integer then call fault "NOT_MODELLED","Enum.ToObject of" heap~describe(args[2]~v),"Modelled: an integer, a value of an enum, and what the runtime throws for a string."
      return self~boxOf(name,self~unsignedOf(name,heap~boxed(args[2]~v)))
    end
    when key=="GetHashCode()" then do          /* what the integer of the enum gives: itself; of 64 bits the two halves, one xor the other */
      me=self~enumBox(args[1])
      if me==.nil then env~refuse(o)
      type=program~classes[me[1]]~enumType; n=cilTypeBytes(type)
      u=me[2]
      if n=8 then u=c2d(bitxor(d2c(u%4294967296,4),d2c(u//4294967296,4)))
      else if cilTypeSigned(type) then u=wrap(signed(u,n),4)
      return .CilValue~new("I4",signed(u,4))
    end
    /* ---- of a value ---- */
    when key=="HasFlag(class System.Enum)" then do
      me=self~enumBox(args[1])
      if me==.nil then env~refuse(o)
      if args[2]~v=0 then cpu~throw("System.ArgumentNullException","HasFlag of null","Value cannot be null. (Parameter 'flag')")
      flag=self~enumBox(args[2])
      if flag==.nil then env~refuse(o)
      if flag[1]\==me[1] then cpu~throw("System.ArgumentException","HasFlag of a" flag[1] "on a" me[1],"The argument type, '"self~typeText(o,"valuetype" flag[1])"', is not the same as the enum type '"self~typeText(o,"valuetype" me[1])"'.")
      return self~bool(c2d(bitand(d2c(me[2],8),d2c(flag[2],8)))=flag[2])
    end
    when key=="CompareTo(object)" then do
      me=self~enumBox(args[1])
      if me==.nil then env~refuse(o)
      if args[2]~v=0 then return .CilValue~new("I4",1)
      other=self~enumBox(args[2])
      same=.false; if other\==.nil then same=other[1]==me[1]
      if \same then cpu~throw("System.ArgumentException","CompareTo of" heap~describe(args[2]~v) "on a" me[1],"Object must be the same type as the enum. The type passed in was '"self~typeText(o,self~typeOfObject(args[2]~v))"'; the enum type was '"self~typeText(o,"valuetype" me[1])"'.")
      type=program~classes[me[1]]~enumType; n=cilTypeBytes(type)
      a=me[2]; b=other[2]
      if cilTypeSigned(type) then do; a=signed(a,n); b=signed(b,n); end
      if n<4 then return .CilValue~new("I4",a-b)     /* the small integers give the difference, as their own CompareTo does */
      return .CilValue~new("I4",sign(a-b))
    end
    when key=="ToString()" then do
      me=self~enumBox(args[1])
      if me==.nil then env~refuse(o)
      return self~text(env~enumText(o,me[1],heap~boxed(args[1]~v)))
    end
    when key=="ToString(string)" then do
      me=self~enumBox(args[1])
      if me==.nil then env~refuse(o)
      f="G"; if args[2]~v\=0 then f=heap~object(args[2]~v)~text
      if f=="" then f="G"
      return self~text(self~formatted(o,me[1],heap~boxed(args[1]~v),f))
    end
    otherwise env~refuse(o)
  end
/* The text of a value of an enum in a format: G the name (or the names of its bits for an enum with flags), F the
   names of its bits for every enum, D the number, X the number in hexadecimal with two digits for every byte. */
::method formatted
  expose env
  use arg o,name,value,f
  type=self~cpu~program~classes[name]~enumType; n=cilTypeBytes(type)
  u=wrap(value~v,n)
  select
    when f=="G" | f=="g" then return env~enumText(o,name,value)
    when f=="F" | f=="f" then do
      t=self~cpu~program~enumText(name,value~v,.true)
      if t==.nil then call fault "NOT_MODELLED","the text of the value" value~v "of the enum" name "("o~signature"): the order of its names is not modelled"
      return t
    end
    when f=="D" | f=="d" then do
      if cilTypeSigned(type) then return signed(u,n)
      return u
    end
    when f=="X" | f=="x" then return d2x(u,2*n)
    otherwise self~cpu~throw("System.FormatException",'the format "'f'" of an enum','Format string can be only "G", "g", "X", "x", "F", "f", "D" or "d".')
  end
