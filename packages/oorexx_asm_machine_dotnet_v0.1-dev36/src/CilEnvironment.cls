/* CilEnvironment.cls - what surrounds a CIL program: how it begins, and the methods of other assemblies that it calls.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * An AsmEnvironment.  Input is given beforehand and output is kept as state, as in every environment of oorexx_asm_machine,
 * so a step back also takes back what was printed.
 *
 * CilConsole has a small part of the base class library: the console, and a few methods of System.String and System.Int32.
 * A method it does not have is refused by its name (NOT_MODELLED).  The name of the assembly in a call ([mscorlib],
 * [System.Console], [System.Runtime]) is not looked at: the type and the method are.
 */
::requires "CilUnicode.cls"
::requires "AsmEnvironment.cls"
::requires "CilCore.cls"
::requires "CilBlocks.cls"
::requires "CilCollections.cls"
::requires "CilNumbers.cls"
::requires "CilDecimal.cls"
::requires "CilDateTime.cls"
::requires "CilGuid.cls"
::requires "CilCompare.cls"
::requires "CilDataTable.cls"
::requires "CilStrings.cls"
::requires "CilTypes.cls"
::requires "CilCulture.cls"
::requires "CilStyles.cls"
::requires "CilConvert.cls"
::options digits 45

::class CilConsole public subclass AsmEnvironment
::constant module_version "0.1-dev36"
::constant module_lastChanged "2027-01-01"
::attribute arguments                      /* the texts a program is started with: what Main(string[] args) gets (dev3) */
::attribute sqlServers                     /* the host: an object with houseFor(serverName), or .nil (dev16, CilSqlClient.cls) */
/* The culture (dev24): "", the one without a country, or en-GB.  It decides the order of day, month and year and the sign of the
   currency.  The one a call is given goes first (dev26), then the one the program has set (state), then that of the machine. */
::attribute asked private
::method culture
  expose culture
  if self~asked\==.nil then return self~asked
  now=self~at("CULTURE"); if now\==.nil then return now
  return culture
::method "culture="
  expose culture
  use arg name
  if name\=="" & name\=="en-GB" then call fault "BAD_OPERAND","the culture" name "is not modelled",'"" (the culture without a country) and en-GB are.'
  culture=name
::method init
  expose culture system
  culture=""; self~asked=.nil; system="linux"; self~folder=.nil; self~variables=.nil
  use arg input="",arguments=(.array~new)
  self~init:super("the console of the base class library",0,x2d("7FFFFFF0"),input)
  self~arguments=arguments
  self~sqlServers=.nil
/* The system a program finds itself on (dev32): "linux" or "windows".  It decides the rules of System.IO.Path, Environment.NewLine and the
   end of a line that is written, and what OperatingSystem says.  The host sets it before the program runs; a program cannot. */
::method system
  expose system
  return system
::method "system="
  expose system
  use arg name
  if name\=="linux" & name\=="windows" then call fault "BAD_OPERAND","the system" name "is not modelled","linux and windows are."
  system=name
::method newLine
  expose system
  if system=="windows" then return "0D0A"x
  return "0A"x
::attribute variables                      /* the environment variables, as the host says them: a Directory of texts, or .nil: there are none (dev33) */
::attribute folder                         /* the current folder, as the host says it, or .nil: a path that needs it is refused (dev32) */
::method printError                        /* Console.Error (dev32) */
  use arg text
  was=self~at("ERRORS"); if was==.nil then was=""
  self~set("ERRORS",was||text)
::method errors
  was=self~at("ERRORS"); if was==.nil then return ""
  return was
::method exitAdvice
  return "ret from the method that has .entrypoint"
::method prepare                           /* no stack in memory: the evaluation stack is state of the chip */
  use arg program
  self~cpu~bind(program)
  self~cpu~reset(program~entry,0,self~returnAddress)
::method modelled
  return "System.Console::Write and WriteLine of bool, char, int32, uint32, int64, uint64, string, object; WriteLine(); ReadLine(); System.String::Concat of 2 to 4 strings; System.String::get_Length(); System.String::get_Chars(int32); System.String::op_Equality and op_Inequality; System.Int32::Parse(string); System.Environment::Exit(int32); System.Runtime.CompilerServices.RuntimeHelpers::InitializeArray; System.Object::.ctor(), ToString(), Equals(object), ReferenceEquals; Write and WriteLine of float32 and float64, ToString() and ToString("F2") of numbers (F, N, D, X); the names of enum values; System.Math and System.MathF::Sqrt, Abs, Floor, Ceiling, Truncate, Round, Max, Min, Sign, and correctly rounded Pow, Exp, Log, Log2, Log10, Sin, Cos, Tan, Asin, Acos, Atan, Atan2, Sinh, Cosh, Tanh, Asinh, Acosh, Atanh, Cbrt; System.BitConverter::DoubleToInt64Bits, Int64BitsToDouble, SingleToInt32Bits, Int32BitsToSingle; System.Decimal (decimal of C#): its constructors, + - * / %, the comparisons, the conversions from and to integers, float64 and float32, Round, Floor, Ceiling, Truncate, Parse, TryParse, ToString() and ToString with F and N, GetBits, and Math and Convert of a decimal; System.DateTime and System.TimeSpan: their constructors, parts, Add..., + and -, the comparisons, ToString() and the formats, Parse, TryParse, Now, UtcNow and Today from the clock of the machine, the names of DayOfWeek; System.String::Substring, IndexOf, LastIndexOf, Contains, StartsWith, EndsWith, Replace, Trim, TrimStart, TrimEnd, PadLeft, PadRight, Insert, Remove, ToUpper, ToLower, Split, Join, ToCharArray, IsNullOrEmpty, IsNullOrWhiteSpace, Equals, CompareOrdinal, Compare and CompareTo of plain texts; System.Char::IsDigit, IsLetter and the other tests, ToUpper, ToLower; System.Text.StringBuilder; System.Array::Reverse; System.Double and System.Single::Parse, TryParse, IsNaN, IsInfinity, Equals; System.Int32 and System.Int64::Parse and TryParse; System.Convert::ToInt32(float64), ToDouble(int32), ToDouble(string), ToInt32(string); System.Collections.Generic.List<T> (Add, Insert, RemoveAt, Remove, Clear, Contains, IndexOf, Count, the indexer, Sort of integers and of plain texts, Reverse, ToArray, foreach); System.Collections.Generic.Dictionary<K,V> with keys that are integers, char, bool or string (Add, the indexer, ContainsKey, TryGetValue, Remove, Clear, Count, foreach); texts with holes ($"...") and System.String::Format with {0} holes; ToString() of Int32, Int64, UInt32, UInt64, Int16, UInt16, Byte, SByte, Boolean, Char, String; System.String::Concat of 2 to 4 objects and of string[] and object[]; the exception classes of System (Exception, ArgumentException, InvalidOperationException and the others of cilBaseParent): their constructors, get_Message, get_InnerException, ToString; System.Type (dev13): typeof, GetType, Name, FullName, Namespace, ToString, IsEnum, IsValueType, IsClass, IsInterface, IsArray, IsPrimitive, BaseType, GetElementType, ==, Equals, IsAssignableFrom, IsSubclassOf, IsInstanceOfType (dev14); foreach over a System.Array through IEnumerator (dev14); delegates and lambdas (dev15): ldftn, ldvirtftn, Action, Func, Predicate, Comparison and the delegate types of the program: Invoke, Delegate.Combine and Remove (+= and -=), == and !=, Equals; events (System.Threading.Interlocked::CompareExchange of references); System.Enum (dev13): Parse, TryParse, IsDefined, GetName, GetNames, GetValues, GetUnderlyingType, ToObject, HasFlag, CompareTo, GetHashCode, ToString with the formats G, F, D, X; with a database house given by the host, the first slice of System.Data.SqlClient and Microsoft.Data.SqlClient (dev16)"
/* A call of a method of another assembly.  o is the CilOutsideMethod, args the values (the object first, for an instance method).
 * -> the CilValue it returns, or .nil. */
::method serve
  use arg o,args
  before=self~asked
  if o~paramTypes~items>0 then do i over o~paramTypes      /* a provider among the parameters (dev26) */
    if \.CilCultures~provider(i) then iterate
    if .CilCultures~has(o~name) | wordpos(o~name,self~KEEPS)>0 then leave
    new=.CilCultures~new(self)~without(o,args)
    o=new[1]; args=new[2]
    if new[3]\==.nil then self~asked=new[3]
    leave
  end
  r=self~served(o,args)
  self~asked=before
  return r
::method fresh                              /* before a call of the program: an exception may have left a culture (dev26) */
  self~asked=.nil
/* these look at the provider themselves */
::constant KEEPS "System.Runtime.CompilerServices.DefaultInterpolatedStringHandler::.ctor System.Text.StringBuilder/AppendInterpolatedStringHandler::.ctor"
::method under                              /* go on under the culture of a provider (dev26) */
  use arg o,provider
  self~asked=.CilCultures~new(self)~cultureFor(o,provider)
::method served private
  use arg o,args
  cpu=self~cpu; heap=cpu~heap
  s=o~signature
  select
    when o~name=="System.IFormattable::ToString" | o~name=="System.IConvertible::ToString" then do      /* of a box: that of its type (dev26) */
      if args[1]~kind\=="O" then self~refuse(o)
      type=heap~object(args[1]~v)~type
      if type=="string" then return args[1]
      if type~left(4)\=="box " then self~refuse(o)
      name=cilRuntimeName(type~substr(5)); if cpu~program~isEnum(type~substr(5)) then name="System.Enum"
      return self~served(.CilOutsideMethod~new(name"::ToString",.true,"string",o~paramTypes,o~text),args)
    end
    when o~name~left(40)=="System.Runtime.CompilerServices.Unsafe::" then do      /* dev31 */
      r=.CilBlocks~new(cpu)~serve(o,args)
      if r==.nil then self~refuse(o)
      return r
    end
    when s=="System.Runtime.CompilerServices.RuntimeHelpers::EnsureSufficientExecutionStack()" then return .nil      /* dev32 */
    when s=="System.Runtime.CompilerServices.RuntimeHelpers::TryEnsureSufficientExecutionStack()" then return .CilValue~new("I4",1)
    when o~name=="System.Runtime.CompilerServices.RuntimeHelpers::CreateSpan" then do
      type=o~methodTypes[1]; blocks=.CilBlocks~new(cpu)
      name="System.ReadOnlySpan`1<"type">"; size=blocks~size(type)
      if size=0 then self~refuse(o)
      return blocks~span(name,blocks~data(args[1]~v),cpu~program~fieldData[args[1]~v]~length%size)
    end
    when s=="System.Decimal::GetHashCode()" | s=="System.Guid::GetHashCode()" then return .CilCompare~new(self)~hash(o,"valuetype" o~name~left(o~name~pos("::")-1),args[1])      /* dev32 */
    when .CilConverts~has(o~name) then return .CilConverts~new(self)~serve(o,args)      /* dev26 */
    when .CilCultures~has(o~name) then return .CilCultures~new(self)~serve(o,args)      /* dev26 */
    when self~sqlType(o~name) & \self~isExceptionMember(o) then return self~sql(o)~serve(o,args,self~sqlServers)
    when wordpos(o~name,"System.Int32::GetHashCode System.Int64::GetHashCode System.Int16::GetHashCode System.UInt32::GetHashCode System.UInt64::GetHashCode System.UInt16::GetHashCode System.Byte::GetHashCode System.SByte::GetHashCode System.Char::GetHashCode System.Boolean::GetHashCode System.Double::GetHashCode System.Single::GetHashCode")>0 then do      /* dev29 */
      v=args[1]; if v~kind=="&" then v=cpu~placeGet(cpu~placeOfPointer(v))
      parse value o~name with "System." type "::"
      return .CilCompare~new(self)~hash(o,word("int32 int64 int16 uint32 uint64 uint16 uint8 int8 char bool float64 float32",wordpos(type,"Int32 Int64 Int16 UInt32 UInt64 UInt16 Byte SByte Char Boolean Double Single")),v)
    end
    when .CilCompare~has(o~name) then return .CilCompare~new(self)~serve(o,args)       /* CompareTo, the comparers (dev23) */
    when o~signature=="System.Environment::get_CurrentManagedThreadId()" then return .CilValue~new("I4",1)
    when self~isData(o,args) then return .CilDataTables~new(self)~serve(o,args)       /* DataTable and the like (dev21) */
    when self~sqlObject(o,args)\=="" then return self~sql(o)~serve(o,args,self~sqlServers,self~sqlObject(o,args))
    when s=="System.Console::WriteLine()" then self~print(self~newLine)
    when o~name=="System.Console::WriteLine" | o~name=="System.Console::Write" then do
      if args~items\=1 then self~refuse(o)
      t=self~shown(o,o~paramTypes[1],args[1])
      if o~name=="System.Console::WriteLine" then t=t||self~newLine
      self~print(t)
    end
    when s=="System.Console::ReadLine()" then do
      i=self~at("INPUT")
      if i=="" then return .CilValue~new("O",0)        /* the end of the input: null */
      parse var i line "0A"x rest
      self~set("INPUT",rest)
      return .CilValue~new("O",heap~newString(line~strip("T","0D"x)))
    end
    when o~name~left(17)=="System.Delegate::" | o~name~left(26)=="System.MulticastDelegate::" then do      /* dev15 */
      parse value o~name with . "::" member
      select
        when member=="Combine" & args~items=2 then return cpu~combineDelegates(args[1],args[2])
        when member=="Remove" & args~items=2 then return cpu~removeDelegate(args[1],args[2])
        when member=="GetInvocationList" then do                 /* (dev33) */
          if args[1]~v=0 then cpu~throw("System.NullReferenceException",o~signature "of null")
          list=cpu~delegateList(args[1]); a=heap~newArray("class System.Delegate",list~items); type=heap~object(args[1]~v)~type
          do k=1 to list~items; heap~setElement(a,k-1,cpu~makeDelegate(type,.array~of(list[k]))); end
          return .CilValue~new("O",a)
        end
        when member=="op_Equality" then return .CilValue~new("I4",cpu~sameDelegate(args[1],args[2]))
        when member=="op_Inequality" then return .CilValue~new("I4",\cpu~sameDelegate(args[1],args[2]))
        when member=="Equals" & args~items=2 then return .CilValue~new("I4",self~sameObject(args[1],args[2]))
        otherwise self~refuse(o)
      end
    end
    /* The add and remove of an event use it: the new list goes in only if the place still holds the old one.  One program
       runs here, so it always does.  Of references; III.4: the place is read, compared and written as one step (dev15). */
    when o~name=="System.Threading.Interlocked::CompareExchange" & args~items=3 then do
      if args[1]~kind\=="&" | args[2]~kind\=="O" | args[3]~kind\=="O" then self~refuse(o)
      place=cpu~placeOfPointer(args[1]); old=cpu~placeGet(place)
      if old~kind\=="O" then self~refuse(o)
      if old~v=args[3]~v then place~put(args[2])
      return old
    end
    when o~name=="System.String::Concat" then do
      t=""
      if args~items=1 then do                    /* Concat(string[]) and Concat(object[]) */
        if o~paramTypes[1]\=="string[]" & o~paramTypes[1]\=="object[]" then self~refuse(o)
        if args[1]~v=0 then cpu~throw("System.ArgumentNullException","Concat of an array that is null")
        do k=0 to heap~object(args[1]~v)~length-1
          t=t||self~shownObject(o,heap~element(args[1]~v,k))
        end
        return .CilValue~new("O",heap~newString(t))
      end
      if args~items<2 | args~items>4 then self~refuse(o)
      do k=1 to args~items
        if o~paramTypes[k]\=="string" & o~paramTypes[k]\=="object" then self~refuse(o)
        t=t||self~shownObject(o,args[k])
      end
      return .CilValue~new("O",heap~newString(t))
    end
    when o~name~left(16)=="System.Decimal::" then return .CilDecimals~new(self)~serve(o,args)       /* dev10 */
    when o~name~left(17)=="System.DateTime::" | o~name~left(17)=="System.TimeSpan::" then return .CilDates~new(self)~serve(o,args)       /* dev11 */
    when o~name~left(13)=="System.Guid::" then return self~guids~serve(o,args)       /* dev18 */
    when o~name=="System.Reflection.Assembly::GetName" | o~name~left(32)=="System.Reflection.AssemblyName::" then return self~assemblyName(o,args)       /* dev18 */
    when .CilStrings~new(self)~has(o) then return .CilStrings~new(self)~serve(o,args)       /* String, Char, StringBuilder (dev12) */
    when .CilTypes~new(self)~has(o) then return .CilTypes~new(self)~serve(o,args)       /* System.Type, System.Enum, GetType (dev13) */
    when o~name~right(10)=="::ToString" & (args~items=1 | o~signature~right(18)=="::ToString(string)") then do
      /* ToString() of a primitive type (the object is a pointer to the value, a box, or the value), of a string, of any object;
         ToString(format) of a number (dev7) */
      p=wordpos(o~name~left(o~name~length-10),"System.Int32 System.Int64 System.UInt32 System.UInt64 System.Int16 System.UInt16 System.Byte System.SByte System.Boolean System.Char System.Double System.Single System.IntPtr System.UIntPtr")
      if p>0 then do
        type="int32 int64 uint32 uint64 int16 uint16 uint8 int8 bool char float64 float32 native_int native_uint"~word(p)~translate(" ","_")
        v=args[1]
        if v~kind=="&" then do
          v=v~v~get
          if v==.nil then v=cilZero(type)
        end
        else if v~kind=="O" then v=heap~boxed(v~v)
        if args~items=2 then return .CilValue~new("O",heap~newString(.CilNumbers~new(self)~formatted(o,type,v,self~textOf(args[2]))))
        return .CilValue~new("O",heap~newString(self~shown(o,type,v)))
      end
      if args~items\=1 then self~refuse(o)
      if o~name\=="System.Object::ToString" & o~name\=="System.String::ToString" then self~refuse(o)
      v=args[1]                                  /* constrained. on a struct of the base library: a pointer to it (dev11) */
      if v~kind=="&" then v=v~v~get
      if v\==.nil then if v~kind=="S" then if cilBaseStruct(v~v~typeName) then return .CilValue~new("O",heap~newString(self~shown(o,"valuetype" v~v~typeName,v)))
      return .CilValue~new("O",heap~newString(self~shownObject(o,args[1])))
    end
    when self~isExceptionMember(o) then return self~exceptionMember(o,args)
    when s=="System.Object::Equals(object)" then return .CilValue~new("I4",self~sameObject(args[1],args[2]))
    when s=="System.Object::Equals(object,object)" then do      /* the static one asks the first object (dev15) */
      if args[1]~kind\=="O" | args[2]~kind\=="O" then self~refuse(o)
      if args[1]~v\=0 & args[2]~v\=0 & args[1]~v\=args[2]~v then if cpu~ownMethod(args[1],"Equals(object)")\==.nil then self~refuse(o)
      return .CilValue~new("I4",self~sameObject(args[1],args[2]))
    end
    when s=="System.Object::ReferenceEquals(object,object)" then return .CilValue~new("I4",args[1]~v=args[2]~v)
    when s=="System.String::get_Length()" then do
      if args[1]~v=0 then cpu~throw("System.NullReferenceException","get_Length of a string that is null")
      return .CilValue~new("I4",heap~object(args[1]~v)~length)
    end
    when s=="System.String::get_Chars(int32)" then do
      if args[1]~v=0 then cpu~throw("System.NullReferenceException","get_Chars of a string that is null")
      c=cilUtf16At(heap~object(args[1]~v)~text,args[2]~v)
      if args[2]~v<0 | c<0 then cpu~throw("System.IndexOutOfRangeException","character" args[2]~v "of a text of" heap~object(args[1]~v)~length)
      return .CilValue~new("I4",c)
    end
    when s=="System.String::op_Equality(string,string)" then return .CilValue~new("I4",self~sameText(args[1],args[2]))
    when s=="System.String::op_Inequality(string,string)" then return .CilValue~new("I4",\self~sameText(args[1],args[2]))
    when o~name=="System.Object::.ctor" then nop          /* the constructor of every object does nothing */
    when o~name=="System.Runtime.CompilerServices.RuntimeHelpers::InitializeArray" then self~fillArray(o,args)
    when s=="System.Array::Clear(class System.Array)" then do      /* the whole array (dev32) */
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","Clear of null","Value cannot be null. (Parameter 'array')")
      a=self~flat(args[1]); z=.CilValue~new("I4",0)
      return self~served(.CilOutsideMethod~new("System.Array::Clear",.false,"void",.array~of("class System.Array","int32","int32"),o~text),.array~of(a,z,.CilValue~new("I4",heap~object(a~v)~length)))
    end
    when s=="System.Array::Clear(class System.Array,int32,int32)" then do
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","Clear of null","Value cannot be null. (Parameter 'array')")
      a=args[1]~v; from=args[2]~v; n=args[3]~v; z=cilZero(heap~object(a)~elementType)
      if heap~object(a)~elementType=="" then self~refuse(o)
      if from<0 | n<0 | from+n>heap~object(a)~length then cpu~throw("System.IndexOutOfRangeException","Clear outside the array")
      do k=from to from+n-1; if heap~at("E."a"."k)\==.nil then heap~setElement(a,k,z); end
      return .nil
    end
    when s=="System.Array::Clone()" then do      /* dev32 */
      if args[1]~v=0 then cpu~throw("System.NullReferenceException","Clone of null")
      ob=heap~object(args[1]~v); if ob~elementType=="" then self~refuse(o)
      n=heap~newArray(ob~elementType,ob~length)
      if heap~at("ET."args[1]~v)\==.nil then heap~set("ET."n,heap~at("ET."args[1]~v))
      do k=0 to ob~length-1; e=heap~at("E."args[1]~v"."k); if e\==.nil then heap~setElement(n,k,e); end
      return .CilValue~new("O",n)
    end
    when o~name~left(14)=="System.Array::" & \o~instance & self~hasFlat(args) then do      /* Clear, Copy of an array with dimensions (dev32) */
      parse value o~name with "::" member; flat=.array~new
      if member\=="Clear" & member\=="Copy" then self~refuse(o)
      if member=="Copy" then if heap~object(args[1]~v)~type\==heap~object(args[2]~v)~type then self~refuse(o)
      do v over args; flat~append(self~flat(v)); end
      return self~served(o,flat)
    end
    when s=="System.Environment::get_NewLine()" then return .CilValue~new("O",heap~newString(self~newLine))      /* dev32 */
    when s=="System.Globalization.CharUnicodeInfo::GetUnicodeCategory(char)" then do; u=args[1]~v; if u<0 then u=u+65536; return .CilValue~new("I4",.CilUnicode~category(u,cpu~program~runtime)); end
    when s=="System.Environment::GetEnvironmentVariable(string)" then do      /* those the host names; without any, none is set (dev33) */
      if args[1]~v=0 then cpu~throw("System.ArgumentNullException","no name of a variable","Value cannot be null. (Parameter 'variable')")
      name=heap~object(args[1]~v)~text; value=.nil
      if self~variables\==.nil then do k over self~variables~allIndexes      /* Windows does not look at the case of a name */
        if k==name | (self~system=="windows" & k~caselessEquals(name)) then value=self~variables[k]
      end
      if value==.nil then return .CilValue~new("O",0)
      return .CilValue~new("O",heap~newString(value))
    end
    when s=="System.Environment::get_CurrentDirectory()" then do
      if self~folder==.nil then call fault "NOT_MODELLED","the current folder","The host has named none (CilConsole~folder)."
      return .CilValue~new("O",heap~newString(self~folder))
    end
    when o~name~left(26)=="System.OperatingSystem::Is" & o~paramTypes~items=0 then return .CilValue~new("I4",o~name~substr(27)~lower==self~system)
    when s=="System.Environment::get_ProcessorCount()" then return .CilValue~new("I4",1)      /* dev28: the threads take turns */
    when s=="System.Environment::get_Version()" then do      /* the four that the witness was (dev21) */
      as=cpu~program~runtime
      if as<8 | as>11 then self~refuse(o)
      return self~version(word("8.0.34 9.0.23 10.0.16 11.0.1",as-7))
    end
    when s=="System.Array::Copy(class System.Array,class System.Array,int32)" | s=="System.Array::Copy(class System.Array,int32,class System.Array,int32,int32)" then do      /* dev23 */
      if args~items=3 then parse value "0 0" args[3]~v with from into n
      else do; from=args[2]~v; into=args[4]~v; n=args[5]~v; end
      a=args[1]~v; b=args[args~items-1-(args~items=5)]~v
      if a=0 then cpu~throw("System.ArgumentNullException","Array.Copy from null","Value cannot be null. (Parameter 'sourceArray')")
      if b=0 then cpu~throw("System.ArgumentNullException","Array.Copy to null","Value cannot be null. (Parameter 'destinationArray')")
      if n<0 then bad="length ('"n"') must be a non-negative value. (Parameter 'length')"||"0A"x"Actual value was" n"."
      else if from<0 then bad="sourceIndex ('"from"') must be greater than or equal to '0'. (Parameter 'sourceIndex')"||"0A"x"Actual value was" from"."
      else if into<0 then bad="destinationIndex ('"into"') must be greater than or equal to '0'. (Parameter 'destinationIndex')"||"0A"x"Actual value was" into"."
      else bad=""
      if bad\=="" then cpu~throw("System.ArgumentOutOfRangeException","Array.Copy with a negative place or length",bad)
      if heap~object(a)~elementType\==heap~object(b)~elementType then call fault "NOT_MODELLED","Array.Copy from" heap~object(a)~type "to" heap~object(b)~type,"Arrays of one type are copied."
      if from+n>heap~object(a)~length then cpu~throw("System.ArgumentException","Array.Copy past the end of the source","Source array was not long enough. Check the source index, length, and the array's lower bounds. (Parameter 'sourceArray')")
      if into+n>heap~object(b)~length then cpu~throw("System.ArgumentException","Array.Copy past the end of the destination","Destination array was not long enough. Check the destination index, length, and the array's lower bounds. (Parameter 'destinationArray')")
      got=.array~new                              /* first all are read: the two may be one array */
      do k=0 to n-1; got[k+1]=heap~element(a,from+k); end
      do k=0 to n-1; heap~setElement(b,into+k,got[k+1]); end
    end
    when s=="System.Environment::Exit(int32)" then self~set("EXIT",args[1]~v)
    otherwise
      if s=="System.Runtime.CompilerServices.RuntimeHelpers::GetHashCode(object)" then do      /* (dev33) */
        if args[1]~v=0 then return .CilValue~new("I4",0)
        if heap~object(args[1]~v)~type\=="string" then return .CilValue~new("I4",args[1]~v)
      end
      if s=="System.String::GetHashCode()" then do
        if args[1]~v=0 then cpu~throw("System.NullReferenceException","GetHashCode of null")
        return cpu~hashOf(args[1])
      end
      if s=="System.Object::GetHashCode()" then do      /* of an enum (dev13) */
        types=.CilTypes~new(self)
        if types~enumBox(args[1])\==.nil then return types~serveEnum(o,"GetHashCode()","GetHashCode",args)
        if args[1]~kind=="O" then do
          b=heap~object(args[1]~v)~type
          if b~left(4)=="box " then return .CilCompare~new(self)~hash(o,b~substr(5),heap~boxed(args[1]~v))      /* dev23 */
          return cpu~hashOf(args[1])             /* (dev33) */
        end
      end
      decimals=.CilDecimals~new(self)            /* System.Decimal, and Math and Convert of a decimal (dev10) */
      if decimals~has(o) then return decimals~serve(o,args)
      numbers=.CilNumbers~new(self)              /* Math, Double, Single, Convert, TryParse (dev7) */
      if numbers~has(o) then return numbers~serve(o,args)
      return .CilCollections~new(self)~serve(o,args)       /* List, Dictionary, texts with holes (dev6) */
  end
  return .nil
/* ---- System.Guid and the name of an assembly (dev18) ---- */
::method guids
  expose guidModel
  if \var("GUIDMODEL") then guidModel=.CilGuids~new(self)
  return guidModel
/* Assembly.GetName and the Name and Version of it, of the one assembly whose version was measured. */
::method assemblyName
  use arg o,args
  heap=self~cpu~heap
  parse value o~name with "::" member
  if args~items\=1 then self~refuse(o)
  if args[1]~kind\=="O" then self~refuse(o)
  if args[1]~v=0 then self~cpu~throw("System.NullReferenceException",member "of null")
  if member=="get_Name" then return .CilValue~new("O",heap~newString("System.Data.SqlClient"))
  r=heap~newObject(o~returnType~word(o~returnType~words))
  if member=="get_Version" then do
    return self~version("4.6.1.6")
  end
  else if member\=="GetName" then self~refuse(o)
  return .CilValue~new("O",r)
::method version                           /* a System.Version with these numbers (dev33) */
  use arg text
  self~cpu~program~generics~provides("System.Version")
  n=self~cpu~heap~newObject("System.Version")
  do k=1 to 4; p=text~translate(" ",".")~word(k); if p=="" then p=-1; self~cpu~heap~setField(n,"System.Version::"word("a b c d",k),.CilValue~new("I4",p)); end
  return .CilValue~new("O",n)
/* ---- SqlClient (dev16) ---- */
::method sqlType
  use arg name
  return name~left(22)=="System.Data.SqlClient." | name~left(25)=="Microsoft.Data.SqlClient."
::method isData                            /* a method of a DataTable, DataSet or a part of one, also through a base class */
  use arg o,args
  parse value o~name with owner "::" member
  if member==".ctor" then return wordpos(owner,"System.Data.DataTable System.Data.DataSet System.Data.DataColumn")>0
  if owner=="System.Object" & member\=="ToString" then return .false
  if \o~instance | args~items=0 then return .false
  if args[1]~kind\=="O" then return .false
  if args[1]~v=0 then return owner~left(16)=="System.Data.Data" | owner=="System.Data.InternalDataCollectionBase"
  type=self~cpu~heap~object(args[1]~v)~type
  if type~left(22)\=="class System.Data.Data" then return .false
  if member=="ToString" then return .CilDataTables~new(self)~shown(args[1])\==.nil
  return .true
::method sqlObject                         /* a method of a base class or an interface on a SqlClient object -> the object's type, or "" */
  use arg o,args
  parse value o~name with owner "::" .
  if owner=="System.Object" then return ""
  if \o~instance | args~items=0 then return ""
  if args[1]~kind\=="O" then return ""
  if args[1]~v=0 then return ""
  type=self~cpu~heap~object(args[1]~v)~type
  if type~left(6)\=="class " then return ""
  if \self~sqlType(type~substr(7)) then return ""
  if type~right(12)=="SqlException" & o~name\=="System.Exception::get_Source" then return ""      /* an exception: its Message and the like are those of every exception */
  return type~substr(7)
/* The model is loaded when a program first needs it: nothing else of this package needs mssqlshim. */
::method sql
  expose sqlClient
  use arg o
  if self~sqlServers==.nil then call fault "NOT_MODELLED",o~signature": there is no database server here","SqlClient is served when the host gives the machine a database house (sqlServers)."
  if var("SQLCLIENT") then return sqlClient
  signal on syntax name missing
  sqlClient=.context~package~loadPackage("CilSqlClient.cls")~findClass("CilSqlClient")~new(self)
  return sqlClient
missing:
  call fault "NOT_MODELLED",o~signature": the database part could not be loaded","SqlClient needs oorexx_mssqlshim and what it needs on REXX_PATH."
/* A static field of the base library that is a constant: its value, or .nil (dev11). */
::method baseConstant
  use arg name
  dates=.CilDates~new(self)
  select
    when name~pos("System.Guid::Empty")>0 then return self~guids~value(copies("0",32))
    when name~pos("System.Diagnostics.Stopwatch::Frequency")>0 then return .CilValue~new("I8",1000000000)
    when name~pos("System.BitConverter::IsLittleEndian")>0 | name~pos("System.Diagnostics.Stopwatch::IsHighResolution")>0 then return .CilValue~new("I4",1)      /* dev26 */
    when name~pos("System.DateTime::MinValue")>0 then return dates~date(0)
    when name~pos("System.DateTime::MaxValue")>0 then return dates~date(.CilDate~last)
    when name~pos("System.DateTime::UnixEpoch")>0 then return dates~date(621355968000000000,1)
    when name~pos("System.DBNull::Value")>0 then do
      n=self~cpu~heap~at("SQL.DBNULL")
      if n==.nil then do; n=self~cpu~heap~newObject("System.DBNull"); self~cpu~heap~set("SQL.DBNULL",n); end
      return .CilValue~new("O",n)
    end
    when name~pos("System.String::Empty")>0 then return .CilValue~new("O",self~cpu~heap~newString(""))
    when name~pos("System.TimeSpan::Zero")>0 then return dates~span(0)
    when name~pos("System.TimeSpan::MaxValue")>0 then return dates~span(9223372036854775807)
    when name~pos("System.TimeSpan::MinValue")>0 then return dates~span(-9223372036854775808)
    otherwise return .nil
  end
/* The clock of the machine (dev11): ticks, or a text like 2026-12-31T06:45:00.  DateTime.Now reads it and moves it on. */
::method "clock="
  use arg when
  if \datatype(when,"W") then do
    t=.CilDate~parse(when)
    if t==.nil | t=="" then call fault "BAD_OPERAND",'the clock cannot be set to "'when'"',"Give ticks, or a date like 2026-12-31T06:45:00."
    when=t
  end
  self~set("CLOCK",when)
::method clock
  return self~at("CLOCK")
::method makes                             /* newobj of a class of another assembly that the surroundings keep */
  use arg type
  parse var type name "<" .
  if name=="System.Data.SqlClient.SqlConnection" | name=="System.Data.SqlClient.SqlCommand" | name=="System.Data.SqlClient.SqlParameter" then return .true      /* dev16, dev18 */
  if name=="Microsoft.Data.SqlClient.SqlConnection" | name=="Microsoft.Data.SqlClient.SqlCommand" | name=="Microsoft.Data.SqlClient.SqlParameter" then return .true
  if name=="System.Data.DataTable" | name=="System.Data.DataSet" | name=="System.Data.DataColumn" then return .true      /* dev21 */
  if name=="System.Data.SqlClient.SqlDataAdapter" | name=="Microsoft.Data.SqlClient.SqlDataAdapter" then return .true
  if name=="System.Globalization.CultureInfo" then return .true      /* dev26 */
  if wordpos(name,"System.Text.Latin1Encoding System.Text.UTF8Encoding System.Text.ASCIIEncoding System.Text.UnicodeEncoding")>0 then return .true
  return name=="System.Collections.Generic.List`1" | name=="System.Collections.Generic.Dictionary`2" | name=="System.Text.StringBuilder"
/* An array with dimensions -> the array that holds its elements; anything else as it is (dev32) */
::method hasFlat
  use arg args
  do v over args; if v~kind=="O" then if self~flat(v)\==v then return .true; end
  return .false
::method flat
  use arg v
  if v~kind\=="O" then return v
  if v~v=0 then return v
  type=self~cpu~heap~object(v~v)~type
  if type~left(18)\=="class Alchemy.Grid" then return v
  s=.CilTypeNames~split(type~substr(7))
  return self~cpu~heap~field(v~v,"Alchemy.Grid`1<"s[2][1]">::a",s[2][1]"[]")
/* RuntimeHelpers.InitializeArray(array, handle of a field): the elements get the bytes the field begins with. */
::method fillArray
  use arg o,args
  cpu=self~cpu; heap=cpu~heap
  if args~items\=2 then self~refuse(o)
  if args[1]~kind\=="O" | args[2]~kind\=="H" then self~refuse(o)
  if args[1]~v=0 then cpu~throw("System.ArgumentNullException","InitializeArray of an array that is null")
  args=args~copy; args[1]=self~flat(args[1])
  ob=heap~object(args[1]~v); type=ob~elementType
  n=cilTypeBytes(type); float=.false
  if n=0 then if type~left(10)=="valuetype " then n=cilTypeBytes(cpu~program~storageOf(type))      /* an enum (dev26) */
  if type=="float64" then do; n=8; float=.true; end
  if type=="float32" then do; n=4; float=.true; end
  if n=0 then call fault "NOT_MODELLED","InitializeArray of an array of" type,"Arrays of integers, floats, bool and char are filled."
  data=cpu~program~fieldData[args[2]~v]
  if data~length<n*ob~length then call fault "BAD_IMAGE","the field has" data~length "byte(s), and the array of" ob~length type "needs" n*ob~length
  do k=0 to ob~length-1
    v=c2d(data~substr(k*n+1,n)~reverse)
    if float then do; heap~setElement(args[1]~v,k,.CilValue~new("R"n,v)); iterate; end
    if n=8 then do
      kind="I8"; if type~left(6)=="native" then kind="I"
      heap~setElement(args[1]~v,k,.CilValue~new(kind,signed(v,8)))
    end
    else heap~setElement(args[1]~v,k,cilStore(.CilValue~new("I4",signed(wrap(v,4),4)),type))
  end
::method refuse
  use arg o
  call fault "NOT_MODELLED","the method" o~signature "of another assembly","Modelled:" self~modelled"."
/* The text the runtime makes of an object: of null nothing, of a string itself, of a boxed value its number,
   of another object the name of its class (what Object.ToString gives). */
::method shownObject
  use arg o,value
  if value~kind\=="O" then self~refuse(o)
  if value~v=0 then return ""
  heap=self~cpu~heap; ob=heap~object(value~v)
  if ob~type\=="string" then if self~cpu~ownMethod(value,"ToString()")\==.nil then call fault "NOT_MODELLED","the text of" cilRuntimeName(ob~type)", which has its own ToString ("o~signature")","Write ToString() of it."      /* dev26: it was the name of its class */
  select
    when ob~type=="string" then return ob~text
    when ob~type=="class System.DBNull" then return ""      /* dev16 */
    when ob~type=="class System.Version" then do      /* dev18; an object of guest/Channels.cs since dev33 */
      t=""
      do n over .array~of("a","b","c","d"); p=self~cpu~heap~field(value~v,"System.Version::"n,"int32")~v; if p<0 then leave; t=t"."p; end
      return t~substr(2)
    end
    when ob~type=="class System.Globalization.CultureInfo" then return heap~at("CUL."value~v)      /* dev26 */
    when ob~type=="class System.RuntimeType" then return .CilTypes~new(self)~facts(o,ob~text)~text      /* a type object: the name of its type (dev13) */
    when ob~type=="class System.Text.StringBuilder" then do      /* its text (dev12) */
      t=heap~at("SB."value~v); if t==.nil then t=""
      return t
    end
    when ob~type~left(14)=="box valuetype " then do
      /* a struct of the program without a ToString of its own shows the name of its type; an enum shows a name, which is not kept */
      name=ob~type~substr(15)
      if name=="System.Decimal" then return .CilDecimal~text(.CilDecimals~new(self)~decimalOf(o,heap~boxed(value~v)))
      if name=="System.DateTime" | name=="System.TimeSpan" then return .CilDates~new(self)~shown(o,heap~boxed(value~v))
      if name=="System.Guid" then return self~guids~shown(o,heap~boxed(value~v))
      if name~left(39)=="System.Collections.Generic.KeyValuePair" then do      /* [key, value] (dev23) */
        types=.CilTypeNames~split(name)[2]; pair=heap~boxed(value~v)~v; shown=.array~new
        do part over .array~of("key","value")
          type=types[shown~items+1]; v=pair~field(part); if v==.nil then v=cilZero(type)
          if v~kind=="O" | v~kind=="S" then if self~cpu~ownMethod(v,"ToString()")\==.nil then call fault "NOT_MODELLED","the text of a KeyValuePair of" type", which has its own ToString","Write the Key and the Value."
          if v~kind=="O" then shown~append(self~shownObject(o,v))
          else shown~append(self~shown(o,type,v))
        end
        return "["shown[1]", "shown[2]"]"
      end
      if heap~boxed(value~v)~isInteger then self~cpu~program~storageOf("valuetype" name)      /* an enum of the base library is known from here on (dev27) */
      c=self~cpu~program~classes[name]
      if c\==.nil then if c~parent=="System.ValueType" then return cilRuntimeName(name~insert("valuetype "))
      if c\==.nil then if c~enumType\=="" then return self~enumText(o,name,heap~boxed(value~v))
      call fault "NOT_MODELLED","the text of a boxed" name "("o~signature")","A struct of the program shows its type, or what its own ToString gives; an enum of the program shows the name of its value."
    end
    when ob~type~left(4)=="box " then return self~shown(o,ob~type~substr(5),heap~boxed(value~v))
    when ob~type~left(6)=="class " then do
      name=ob~type~substr(7)
      if heap~at("DG."value~v)\==.nil then if name~pos("<")>0 then call fault "NOT_MODELLED","the text of a delegate of a generic type ("o~signature")","The text of a delegate without type arguments is its type."
      /* an exception shows its class and its Message; the runtime adds the lines of a stack trace, which are not written here */
      if name~left(23)=="System.Threading.Tasks." then call fault "NOT_MODELLED","the text of a Task ("o~signature")","On .NET it names a class of the inside of the runtime. Print the Result."
      if name~left(16)=="System.Data.Data" then do      /* a table, a column: its name (dev21) */
        t=.CilDataTables~new(self)~shown(value)
        if t\==.nil then return t
      end
      if self~sqlType(name) then do             /* a SqlError, a SqlParameter (dev20) */
        t=self~sql(o)~shown(value)
        if t\==.nil then return t
      end
      if self~cpu~program~isA(name,"System.Exception") then do
        t=cilRuntimeName(ob~type)":" self~cpu~exceptionMessage(value~v)
        inner=heap~field(value~v,"System.Exception::_inner","object")
        if inner~v\=0 then t=t||self~newLine" --->" self~shownObject(o,inner)||self~newLine"   --- End of inner exception stack trace ---"      /* dev26 */
        return t
      end
      c=self~cpu~program~classes[name]; if c\==.nil then if c~hidden then .CilTypes~new(self)~facts(o,ob~type)
      return cilRuntimeName(ob~type)
    end
    otherwise return cilRuntimeName(ob~elementType)"[]"
  end
/* ---- the exception classes of the base library (dev5) ---- */
::method isExceptionMember
  use arg o
  parse value o~name with type "::" member
  if type\=="System.Exception" then if cilBaseParent(type)=="" then return .false
  return wordpos(member,".ctor get_Message get_InnerException get_ParamName get_ActualValue get_TypeName get_ObjectName")>0
::method exceptionMember
  use arg o,args
  cpu=self~cpu; heap=cpu~heap
  parse value o~name with type "::" member
  this=args[1]
  if this~kind\=="O" then self~refuse(o)
  if this~v=0 then cpu~throw("System.NullReferenceException",member "of an exception that is null")
  if member=="get_Message" then return .CilValue~new("O",heap~newString(cpu~exceptionMessage(this~v)))
  if member=="get_ParamName" then do            /* dev26: the Message ends with it */
    parameter=heap~field(this~v,"System.ArgumentException::_param","string"); if parameter~v\=0 then return parameter      /* dev33 */
    t=cpu~exceptionMessage(this~v)
    parse var t "(Parameter '" given "')"
    if given=="" then return .CilValue~new("O",0)
    return .CilValue~new("O",heap~newString(given))
  end
  if member=="get_TypeName" then do
    parse value cpu~exceptionMessage(this~v) with "'" given "'"
    return .CilValue~new("O",heap~newString(given))
  end
  if member=="get_ObjectName" then do           /* dev28 */
    parse value cpu~exceptionMessage(this~v) with "Object name: '" given "'"
    return .CilValue~new("O",heap~newString(given))
  end
  if member=="get_ActualValue" & type=="System.ArgumentOutOfRangeException" then return heap~field(this~v,type"::_actual","object")      /* dev33 */
  if member=="get_InnerException" then return heap~field(this~v,"System.Exception::_inner","object")
  /* a constructor: what its parameters mean depends on the class (the argument classes take the name of a parameter) */
  kinds=o~paramTypes~toString("L",",")
  byName=(type=="System.ArgumentNullException" | type=="System.ArgumentOutOfRangeException")
  message=.nil; parameter=.nil; actual=.nil
  select
    when kinds=="" then nop
    when type=="System.ObjectDisposedException" & (kinds=="string" | kinds=="string,string") then do      /* dev28: the name of the object comes first */
      text="Cannot access a disposed object."
      if kinds=="string,string" then do; text=""; if args[3]~v\=0 then text=heap~object(args[3]~v)~text; end
      if args[2]~v\=0 then if heap~object(args[2]~v)~text\=="" then text=text||self~newLine"Object name: '"heap~object(args[2]~v)~text"'."
      message=.CilValue~new("O",heap~newString(text))
    end
    when kinds=="string" then if byName then parameter=args[2]; else message=args[2]
    when kinds=="string,string" then do
      if byName then do; parameter=args[2]; message=args[3]; end
      else if type=="System.MissingMethodException" then message=.CilValue~new("O",heap~newString("Method '"self~textOf(args[2])"."self~textOf(args[3])"' not found."))      /* dev26 */
      else if type=="System.ArgumentException" then do; message=args[2]; parameter=args[3]; end
      else self~refuse(o)
    end
    when kinds=="class System.Exception" & type=="System.Reflection.TargetInvocationException" then heap~setField(this~v,"System.Exception::_inner",args[2])      /* dev26 */
    when kinds=="string,class System.Exception" then do
      message=args[2]
      if type=="System.TypeInitializationException" then message=.CilValue~new("O",heap~newString("The type initializer for '"self~textOf(args[2])"' threw an exception."))
      heap~setField(this~v,"System.Exception::_inner",args[3])
    end
    when kinds=="string,string,class System.Exception" & type=="System.ArgumentException" then do      /* dev33 */
      message=args[2]; parameter=args[3]; heap~setField(this~v,"System.Exception::_inner",args[4])
    end
    when kinds=="string,object,string" & type=="System.ArgumentOutOfRangeException" then do      /* dev25 */
      parameter=args[2]; message=args[4]; actual=args[3]; heap~setField(this~v,type"::_actual",actual)
    end
    otherwise self~refuse(o)
  end
  text=.nil                                    /* a message of no characters is a message; null is none (dev33, measured: csharp126.cs) */
  if message\==.nil then if message~v\=0 then text=heap~object(message~v)~text
  if text==.nil & message\==.nil then do        /* null was given for it.  .NET 8 has the text of the class then only for two of them, from .NET 9 on for most (dev34: csharp132.cs on all four) */
    as=cpu~program~runtime; none=(wordpos(type,"System.ApplicationException System.SystemException System.IO.IOException System.ContextMarshalException System.Reflection.TargetException")>0)
    if as<9 & wordpos(type,"System.ArgumentException System.TypeLoadException System.DllNotFoundException System.EntryPointNotFoundException System.Threading.BarrierPostPhaseException")=0 then none=.true
    select
      when type=="System.IO.FileNotFoundException" then text=""
      when none then text="Exception of type '"cilRuntimeName(heap~object(this~v)~type)"' was thrown."
      when as<9 & (type=="System.DllNotFoundException" | type=="System.EntryPointNotFoundException") then text=cilDefaultMessage("System.TypeLoadException")
      otherwise nop
    end
  end
  if parameter\==.nil then if parameter~v\=0 then heap~setField(this~v,"System.ArgumentException::_param",parameter)
  if parameter\==.nil then if parameter~v\=0 then if heap~object(parameter~v)~text\=="" then do
    if text==.nil then text=cilDefaultMessage(type)
    text=text "(Parameter '"heap~object(parameter~v)~text"')"
  end
  if actual\==.nil then if actual~v\=0 then do
    if text==.nil then text=cilDefaultMessage(type)
    text=text||self~newLine"Actual value was" self~shownObject(o,actual)"."
  end
  if text\==.nil then heap~setField(this~v,"System.Exception::_message",.CilValue~new("O",heap~newString(text)))
  return .nil
::method sameObject                        /* Object.Equals: the same object; two strings with the same text; two boxes of one type with one value */
  use arg a,b
  if a~v=b~v then return .true
  if a~v=0 | b~v=0 then return .false
  heap=self~cpu~heap; x=heap~object(a~v); y=heap~object(b~v)
  if x~type\==y~type then return .false
  if heap~at("DG."a~v)\==.nil then return self~cpu~sameDelegate(a,b)      /* two delegates (dev15) */
  if x~type=="string" then return x~text==y~text
  if x~type~left(18)=="class System.Text." & x~type~right(8)=="Encoding" then do      /* two encodings of one kind with the same mark and the same way with errors (dev35) */
    do w over .array~of("ENCM.","ENCB.","ENCT."); if (heap~at(w||a~v)==.true)\=(heap~at(w||b~v)==.true) then return .false; end
    return .true
  end
  if x~type=="class System.Globalization.CultureInfo" then return heap~at("CUL."||a~v)==heap~at("CUL."||b~v)      /* dev26 */
  if x~type=="box float64" | x~type=="box float32" then do      /* Double.Equals: as == says, or both NaN (dev7) */
    n=8; if x~type=="box float32" then n=4
    return .CilNumbers~new(self)~sameFloat(heap~boxed(a~v)~v,heap~boxed(b~v)~v,n)
  end
  if x~type=="box valuetype System.DateTime" | x~type=="box valuetype System.TimeSpan" then do      /* by their ticks (dev11) */
    dates=.CilDates~new(self)
    return dates~ticksOf(.nil,heap~boxed(a~v))=dates~ticksOf(.nil,heap~boxed(b~v))
  end
  if x~type=="box valuetype System.Guid" then return self~guids~hexOf(.nil,heap~boxed(a~v))==self~guids~hexOf(.nil,heap~boxed(b~v))      /* dev18 */
  if x~type=="box valuetype System.Decimal" then do             /* Decimal.Equals: 1.5 is 1.50 (dev10) */
    dec=.CilDecimals~new(self)
    return .CilDecimal~compare(dec~decimalOf(.nil,heap~boxed(a~v)),dec~decimalOf(.nil,heap~boxed(b~v)))=0
  end
  if x~type~left(4)=="box " then return heap~boxed(a~v)~v=heap~boxed(b~v)~v
  return .false
::method sameText                          /* two strings are equal: both null, or the same characters */
  use arg a,b
  if a~v=0 | b~v=0 then return a~v=b~v
  return self~cpu~heap~object(a~v)~text==self~cpu~heap~object(b~v)~text
::method textOf                            /* a string reference as text; null is the empty text */
  use arg r
  if r~v=0 then return ""
  return self~cpu~heap~object(r~v)~text
/* What the console writes for a value of a declared type. */
::method shown
  use arg o,type,value
  select
    when type=="string" then return self~textOf(value)
    when type=="object" then return self~shownObject(o,value)
    when type=="int8" | type=="int16" then return value~v
    when type=="uint8" then return wrap(value~v,1)
    when type=="uint16" then return wrap(value~v,2)
    when type=="bool" then if value~v=0 then return "False"; else return "True"
    when type=="char" then return self~utf8(o,wrap(value~v,2))
    when type=="int32" | type=="int64" then return value~v
    when type=="uint32" then return wrap(value~v,4)
    when type=="uint64" | type=="native uint" then return wrap(value~v,8)
    when type=="native int" then return value~v
    when type=="float64" | type=="float32" then do
      n=8; if type=="float32" then n=4
      if \value~isFloat then self~refuse(o)
      t=cilFloatText(.CilFloat~convert(value~v,value~floatBytes,n),n)
      if t~right(8)=="Infinity" then if self~culture=="en-GB" then t=t~changeStr("Infinity","E2889E"x)      /* dev26 */
      return t
    end
    when self~cpu~program~isEnum(type) then return self~enumText(o,type~substr(11),value)
    when type=="valuetype System.Decimal" then return .CilDecimal~text(.CilDecimals~new(self)~decimalOf(o,value))
    when type=="valuetype System.DateTime" | type=="valuetype System.TimeSpan" then return .CilDates~new(self)~shown(o,value)
    when type=="valuetype System.Guid" then return self~guids~shown(o,value)
    otherwise self~refuse(o)
  end
/* The name of a value of an enum of the program, as Enum.ToString gives it (dev7).  Two names for one value: the
   runtime does not lay down which it writes, so it is refused by name. */
::method enumText
  use arg o,name,value
  if \value~isInteger then self~refuse(o)
  t=self~cpu~program~enumText(name,value~v)
  if t==.nil then call fault "NOT_MODELLED","the text of the value" value~v "of the enum" name", which more than one name has ("o~signature")","Enum.ToString does not lay down which of the names it writes. An enum whose values each have one name is written."
  return t
::method utf8
  use arg o,c
  select
    when c<128 then return d2c(c)
    when c<2048 then return d2c(192+c%64)d2c(128+c//64)
    when c>=55296 & c<57344 then call fault "NOT_MODELLED","writing half of a surrogate pair (char" c") with" o~signature
    otherwise return d2c(224+c%4096)d2c(128+c%64//64)d2c(128+c//64)
  end
