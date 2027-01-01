/* CilCompare.cls - oorexx_asm_machine_dotnet v0.1-dev23
 *
 * CompareTo and Equals of the types of the base library as a generic method asks for them (IComparable<T>, IEquatable<T>),
 * Comparer<T>.Default, EqualityComparer<T>.Default, and new T() of a type of the base library.  What they ask of the
 * classes of the program is entered by CilCpu (compares).  Measured: tests/assemblies/csharp43.cs.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilGuid.cls"
::requires "CilCollections.cls"
::requires "CilDateTime.cls"
::requires "CilDecimal.cls"
::requires "CilNumbers.cls"
::options digits 20

::class CilCompare public
::constant module_version "0.1-dev33"
::constant module_lastChanged "2027-01-01"
::method init
  expose env
  use arg env
::method has class
  use arg name
  if name~left(20)=="System.IComparable`1" | name~left(20)=="System.IEquatable`1<" then return .true
  if name~left(35)=="System.Collections.Generic.Comparer" | name~left(43)=="System.Collections.Generic.EqualityComparer" then return .true
  if name=="System.Activator::CreateInstance" | name=="System.IComparable::CompareTo" then return .true
  if name~right(11)\=="::CompareTo" then return .false
  return wordpos(name~left(name~length-11),"System.Int32 System.Int64 System.Int16 System.Byte System.SByte System.UInt16 System.UInt32 System.UInt64 System.Char System.Boolean System.Double System.Single")>0
::method int
  use arg n
  return .CilValue~new("I4",n)
::method made                              /* an object of a class of the base library, without a value for its constructor (dev26) */
  expose env
  use arg o,type
  cpu=env~cpu; why=""
  if type=="string" | type=="class System.String" then why="Uninitialized Strings cannot be created."
  else if type~right(2)=="[]" then why="Type is not supported."
  if why\=="" then cpu~throw("System.MissingMethodException","no object of" type,"Cannot dynamically create an instance of type '"cilRuntimeName(type)"'. Reason:" why)
  name=type; if type~left(6)=="class " then name=type~substr(7)
  if name=="object" then name="System.Object"
  this=.CilValue~new("O",cpu~heap~newObject(name))
  if name=="System.Object" then return this
  if \env~makes(name) & cilBaseParent(name)=="" then call fault "NOT_MODELLED","new T() of" name", a class of another assembly","Classes and structs of the program, numbers, the structs of the base library, and the classes newobj makes are made."
  env~serve(.CilOutsideMethod~new(name"::.ctor",.true,"void",.array~new,o~text),.array~of(this))
  return this
::method serve
  expose env
  use arg o,args
  at=o~name~lastPos("::"); owner=o~name~left(at-1); member=o~name~substr(at+2)
  heap=env~cpu~heap
  if member=="CreateInstance" then do
    type=o~methodTypes[1]
    given=(type==.nil)
    if given then do                           /* CreateInstance(Type) (dev26) */
      if o~signature\=="System.Activator::CreateInstance(class System.Type)" then env~refuse(o)
      type=heap~object(args[1]~v)~text
    end
    if cilIsReference(type) then return self~made(o,type)
    z=cilZero(env~cpu~program~storageOf(type))
    if given then return env~cpu~boxOf(type,z)
    return z
  end
  if o~name=="System.IComparable::CompareTo" then return self~int(self~boxes(o,args[1],args[2]))      /* dev31 */
  s=.CilTypeNames~split(owner)
  if s\==.nil then type=s[2][1]
  else type=word("int32 int64 int16 uint8 int8 uint16 uint32 uint64 char bool float64 float32",wordpos(owner,"System.Int32 System.Int64 System.Int16 System.Byte System.SByte System.UInt16 System.UInt32 System.UInt64 System.Char System.Boolean System.Double System.Single"))
  select
    when member=="get_Default" then do
      n=heap~at("CMP."owner)                   /* the runtime has one for each type */
      if n==.nil then do; n=heap~newObject(owner); heap~set("CMP."owner,n); end
      return .CilValue~new("O",n)
    end
    when member==".ctor" then return .nil        /* a comparer of the program extends Comparer<T> (dev24) */
    when member=="CompareTo" & args~items=2 then return self~int(self~order(o,type,self~value(o,args[1]),args[2],.true))
    when member=="Compare" & args~items=3 & args[2]~kind=="O" & type\=="string" then do
      if args[2]~v=0 | args[3]~v=0 then return self~int(sign((args[2]~v\=0)-(args[3]~v\=0)))
      if args[2]~v=args[3]~v then return self~int(0)
      if env~cpu~program~classes[.CilTypeNames~bare(type)]==.nil then return self~int(self~order(o,type,args[2],args[3],.false))
      if env~cpu~implementationOn(args[3],"System.IComparable","CompareTo(object)")\==.nil then env~refuse(o)
      env~cpu~throw("System.ArgumentException","neither can be compared","At least one object must implement IComparable.")
    end
    when member=="Compare" & args~items=3 then return self~int(self~order(o,type,args[2],args[3],.false))
    when member=="Equals" & o~paramTypes~items=1 then return self~int(self~equal(o,self~value(o,args[1]),args[2]))
    when member=="Equals" & args~items=3 then return self~int(self~equal(o,args[2],args[3]))
    when member=="GetHashCode" & args~items=2 then do
      if args[2]~kind=="O" then if args[2]~v=0 then return self~int(0)
      return self~hash(o,type,args[2])
    end
    otherwise env~refuse(o)
  end
::method number private                    /* an enum: the integer it is made of */
  expose env
  use arg type
  if type~left(10)\=="valuetype " then return type
  if cilBaseEnum(type~substr(11))\==.nil then return "int32"
  return env~cpu~program~storageOf(type)
::method hash                              /* GetHashCode of a number, as the runtime makes it (measured: csharp46.cs) */
  expose env
  use arg o,type,v
  numeric digits 45
  type=self~number(type)
  select
    when wordpos(type,"int32 int16 int8 uint8 uint16 bool")>0 then return v
    when type=="uint32" then return self~int(signed(wrap(v~v,4),4))
    when type=="char" then return self~int(v~v*65537)
    when type=="int64" | type=="uint64" then do
      x=wrap(v~v,8); return self~int(signed(c2d(bitxor(d2c(x%4294967296,4),d2c(x//4294967296,4))),4))
    end
    when type=="valuetype System.DateTime" | type=="valuetype System.TimeSpan" then return .CilDates~new(env)~hashOf(o,v)      /* dev27 */
    /* floats, decimals and Guids (dev32, measured: csharp116.cs): a zero and a NaN keep their exponent alone; of a decimal the zeros at its end do not count */
    when type=="float64" then do
      x=v~v; e=x//2**63; if e=0 | e>2047*2**52 then x=e%2**52*2**52
      return self~int(signed(c2d(bitxor(d2c(x%4294967296,4),d2c(x//4294967296,4))),4))
    end
    when type=="float32" then do
      x=v~v; e=x//2**31; if e=0 | e>255*2**23 then x=e%2**23*2**23
      return self~int(signed(x,4))
    end
    when type=="valuetype System.Decimal" then do
      d=.CilDecimals~new(env)~decimalOf(o,v); n=d[2]; scale=d[3]
      if n=0 then return self~int(0)
      do while scale>0; if n//10\=0 then leave; n=n%10; scale=scale-1; end
      flags=scale*65536; if d[1] then flags=flags+2**31
      x=d2c(flags,4)
      do 3; x=bitxor(x,d2c(n//4294967296,4)); n=n%4294967296; end
      return self~int(signed(c2d(x),4))
    end
    when type=="valuetype System.Guid" then do
      h=.CilGuids~new(env)~hexOf(o,v); x=h~left(8)~x2c
      do part over .array~of(h~substr(13,4)h~substr(9,4),h~substr(23,2)h~substr(21,2)h~substr(19,2)h~substr(17,2),h~substr(31,2)h~substr(29,2)h~substr(27,2)h~substr(25,2)); x=bitxor(x,part~x2c); end
      return self~int(signed(c2d(x),4))
    end
    when v~kind=="O" then do                       /* a text, or an object without one of its own (dev33) */
      if v~v=0 then return self~int(0)
      if env~cpu~heap~object(v~v)~type~left(4)=="box " then return self~hash(o,env~cpu~heap~object(v~v)~type~substr(5),env~cpu~heap~boxed(v~v))
      return env~cpu~hashOf(v)
    end
    otherwise call fault "NOT_MODELLED","GetHashCode of" type "("o~signature")","The integers, char, bool and enums have one; the one of a text is another in every run of .NET."
  end
::method value private                     /* the object of a method of a number is a pointer to it */
  expose env
  use arg o,v
  if v~kind=="O" then if v~v\=0 then do        /* a number in a box, through IComparable<int> (dev31: the number of the object was compared) */
    if env~cpu~heap~object(v~v)~type~left(4)=="box " then return env~cpu~heap~boxed(v~v)
  end
  if v~kind\=="&" then return v
  return v~v~get
::method equal private
  expose env
  use arg o,a,b
  if a~kind=="O" & b~kind=="O" then if a~v=0 | b~v=0 then return a~v=b~v
  if a~kind=="O" & b~kind=="O" then do
    x=env~cpu~heap~object(a~v)~type; y=env~cpu~heap~object(b~v)~type
    if x~left(4)=="box " & x==y then return .CilCollections~new(env)~same(o,env~cpu~heap~boxed(a~v),env~cpu~heap~boxed(b~v))
    if x\==y then return .false
  end
  return .CilCollections~new(env)~same(o,a,b)
/* IComparable.CompareTo(object) of a number, a text or an enum in a box (dev31) */
::method boxes private
  expose env
  use arg o,a,b
  heap=env~cpu~heap
  if a~kind\=="O" | b~kind\=="O" then env~refuse(o)
  type=heap~object(a~v)~type
  if type~left(4)=="box " then type=type~substr(5); else if type\=="string" then env~refuse(o)
  if b~v=0 then return 1
  other=heap~object(b~v)~type; other=other~substr(1+4*(other~left(4)=="box "))
  if other\==type then do
    name=cilRuntimeName(type); why="Object must be of type" name~substr(name~lastPos(".")+1)"."
    if name=="System.Guid" then why="Object must be of type GUID. (Parameter 'value')"
    if type~left(10)=="valuetype " then if env~cpu~program~isEnum(type) | cilBaseEnum(type~substr(11))\==.nil then
      why="Object must be the same type as the enum. The type passed in was '"cilRuntimeName(other)"'; the enum type was '"name"'."
    env~cpu~throw("System.ArgumentException","a" type "is compared with a" other,why)
  end
  if type=="string" then return self~order(o,type,a,b,.true)
  return self~order(o,type,heap~boxed(a~v),heap~boxed(b~v),.true)
/* The number CompareTo gives: -1, 0 or 1; for a char and the small integers the difference. */
::method order private
  expose env
  use arg o,type,a,b,own
  if type~left(10)=="valuetype " then if self~number(type)\==type then return sign(self~order(o,self~number(type),a,b,own))
  select
    when type=="string" then do
      if a~v=0 | b~v=0 then return sign((a~v\=0)-(b~v\=0))
      r=env~serve(.CilOutsideMethod~new("System.String::CompareTo",.true,"int32",.array~of("string"),""),.array~of(a,b))
      return r~v
    end
    when wordpos(type,"int32 int64 uint32 uint64")>0 then do
      n=cilTypeBytes(type); x=a~v; y=b~v
      if type~left(1)=="u" then do; x=wrap(x,n); y=wrap(y,n); end
      return sign(x-y)
    end
    when wordpos(type,"int8 uint8 int16 uint16 char")>0 then return a~v-b~v
    when type=="bool" then return sign((a~v\=0)-(b~v\=0))
    when type=="float64" then return .CilNumbers~new(env)~orderFloat(a~v,b~v,8)
    when type=="float32" then return .CilNumbers~new(env)~orderFloat(a~v,b~v,4)
    when type=="valuetype System.Decimal" then do
      d=.CilDecimals~new(env)
      return .CilDecimal~compare(d~decimalOf(o,a),d~decimalOf(o,b))
    end
    when type=="valuetype System.DateTime" | type=="valuetype System.TimeSpan" then do
      d=.CilDates~new(env)
      return sign(d~ticksOf(o,a)-d~ticksOf(o,b))
    end
    when type=="valuetype System.Guid" then do      /* its parts in their order: as the digits (dev31) */
      g=.CilGuids~new(env); x=g~hexOf(o,a)~lower; y=g~hexOf(o,b)~lower
      return (x>>y)-(x<<y)
    end
    otherwise call fault "NOT_MODELLED",o~signature "of" type,"Numbers, char, bool, text, decimal, DateTime, TimeSpan and the classes of the program that are IComparable of themselves are compared."
  end
