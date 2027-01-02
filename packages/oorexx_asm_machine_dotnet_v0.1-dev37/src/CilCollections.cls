/* CilCollections.cls - oorexx_asm_machine_dotnet v0.1-dev14
 *
 * The collections of the base class library that the surroundings keep for a program, and the texts with holes:
 *   System.Collections.Generic.List<T>, Dictionary<K,V>, their enumerators, KeyValuePair<K,V>,
 *   System.Runtime.CompilerServices.DefaultInterpolatedStringHandler ($"..." of C#), System.String::Format.
 *
 * What is in a collection is state of the heap module, so the tape has it and a step back gives it back:
 *   C.n    what object n holds: for a list an array of values; for a dictionary an array of slots,
 *          each (key, value) or the word FREE.  The array is never changed: a change stores a new one.
 *   CV.n   how often object n was changed in a way that ends a foreach (the _version of the runtime)
 *   CF.n   for a dictionary: the free slots, the one that was freed last at the end (it is used first)
 *
 * Every text of an exception here, the order of a dictionary after Remove, and which changes end a foreach
 * were read from the output of the .NET runtime 8.0.34 (tests/assemblies/csharp6.cs, csharp7.cs).
 *
 * dev14: foreach over a System.Array through IEnumerator.
 *
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2); dev14: Claude (Sonnet 5.6).
 */
::requires "CilCore.cls"
::requires "CilNumbers.cls"
::requires "CilTypes.cls"

::class CilCollections public
::constant module_version "0.1-dev37"
::constant module_lastChanged "2027-01-01"
::attribute env get
::method init
  expose env
  use arg env
::method cpu
  expose env
  return env~cpu
::method heap
  expose env
  return env~cpu~heap
/* A call of a method of another assembly that CilConsole does not serve itself. -> a CilValue or .nil */
::method serve
  expose env
  use arg o,args
  numeric digits 20
  parse value o~name with owner "::" member
  parse var owner base "<" .
  key=member"("o~paramTypes~toString("L",",")")"
  types=self~typeArguments(owner)
  select
    when base=="System.Collections.Generic.List`1" then return self~list(o,key,args,types)
    when base=="System.Collections.Generic.List`1/Enumerator" then return self~listEnumerator(o,key,args,types)
    when base=="System.Collections.Generic.Dictionary`2" then return self~dictionary(o,key,args,types)
    when base=="System.Collections.Generic.Dictionary`2/Enumerator" then return self~dictionaryEnumerator(o,key,args,types)
    when base=="System.Collections.Generic.KeyValuePair`2" then return self~pair(o,key,args,types)
    when o~name=="System.String::Create" & o~paramTypes~toString("L",",")=="valuetype System.Runtime.CompilerServices.DefaultInterpolatedStringHandler&" then do      /* string.Create(provider, $"...") (dev26) */
      t=self~structAt(o,args[1])~field("text"); if t==.nil then t=""
      return .CilValue~new("O",self~heap~newString(t))
    end
    when base=="System.Runtime.CompilerServices.DefaultInterpolatedStringHandler" | base=="System.Text.StringBuilder/AppendInterpolatedStringHandler" then return self~holes(o,key,args)
    when o~name=="System.String::Format" then return self~format(o,args)
    when o~signature=="System.Array::Empty()" then do
      /* an array of no elements; the runtime gives one array each time, here each call has a new one */
      type=o~methodTypes[1]
      if type==.nil then env~refuse(o)
      return .CilValue~new("O",self~heap~newArray(type,0))
    end
    when o~signature=="System.Array::get_Length()" then do      /* an array seen as an Array (dev25) */
      if args[1]~v=0 then self~cpu~throw("System.NullReferenceException","Length of null")
      return .CilValue~new("I4",self~heap~object(args[1]~v)~length)
    end
    when o~signature=="System.Array::GetEnumerator()" then return self~arrayEnumerate(o,args)
    when wordpos(o~signature,"System.Array::get_IsReadOnly() System.Array::get_IsFixedSize() System.Array::get_IsSynchronized()")>0 then do      /* dev33 */
      if args[1]~v=0 then self~cpu~throw("System.NullReferenceException",o~signature "of null")
      return self~bool(member=="get_IsFixedSize")
    end
    when self~isInterface(base) then return self~throughInterface(o,base,key,args)       /* dev23 */
    when o~signature=="System.IDisposable::Dispose()" then do
      /* the end of a foreach: the enumerators of List and Dictionary have nothing to give back */
      if args[1]~kind=="O" then return self~throughInterface(o,"System.IDisposable",key,args)
      if args[1]~kind\=="&" then env~refuse(o)
      if pos("/Enumerator<",args[1]~v~type)=0 then env~refuse(o)
      return .nil
    end
    otherwise env~refuse(o)
  end
  return .nil
/* The types between < and > of a name, at the outer level: "Dictionary`2<string,List`1<int32>>" -> (string, List`1<int32>) */
::method typeArguments
  use arg name
  a=.array~new
  p=pos("<",name)
  if p=0 then return a
  inner=name~substr(p+1,name~length-p-1)
  depth=0; one=""
  do k=1 to inner~length
    c=inner~substr(k,1)
    if c=="<" then depth=depth+1
    if c==">" then depth=depth-1
    if c=="," & depth=0 then do; a~append(one); one=""; iterate; end
    one=one||c
  end
  a~append(one)
  return a
/* Are two values the same for Contains, IndexOf, Remove and the keys of a dictionary?  Integers by their number,
   strings by their characters, other objects when they are one object.  What needs a method of the program
   (its own Equals) or the bits of a struct is refused by name. */
::method isInterface
  use arg base
  return wordpos(base,"System.Collections.IList System.Collections.IEnumerator System.Collections.IEnumerable System.Collections.ICollection System.Collections.Generic.IEnumerator`1 System.Collections.Generic.IEnumerable`1 System.Collections.Generic.ICollection`1 System.Collections.Generic.IList`1 System.Collections.Generic.IReadOnlyCollection`1 System.Collections.Generic.IReadOnlyList`1 System.Collections.Generic.IDictionary`2 System.Collections.Generic.IReadOnlyDictionary`2")>0
/* A List, a Dictionary, an array or a text seen as IEnumerable<T> and the like: the method of the object itself.  Its
   enumerator, a struct, is in a box then (dev23). */
::method throughInterface
  expose env
  use arg o,base,key,args
  heap=self~heap
  if args[1]~kind\=="O" then env~refuse(o)
  if args[1]~v=0 then self~cpu~throw("System.NullReferenceException",o~signature "of null")
  n=args[1]~v; ob=heap~object(n); type=ob~type
  if type=="class System.ArrayEnumerator" then do
    if key=="Dispose()" then return .nil
    v=self~arrayEnumerator(o,key,args)
    if key=="get_Current()" & base~right(2)=="`1" then do      /* not in a box */
      st=heap~at("AE."n)
      if \cilIsReference(heap~object(st[1])~elementType) then return heap~element(st[1],st[2]-1)
    end
    return v
  end
  if type~left(14)=="box valuetype " & type~pos("/Enumerator<")>0 then do
    name=type~substr(15); types=self~typeArguments(name)
    given=args~copy; given[1]=.CilValue~new("&",.CilPlace~new(heap,"V."n,type~substr(5),"an enumerator in a box",0))
    if name~pos("Dictionary")>0 then v=self~dictionaryEnumerator(o,key,given,types)
    else v=self~listEnumerator(o,key,given,types)
    if key=="get_Current()" & base=="System.Collections.IEnumerator" then do
      item=types[1]
      if types~items=2 then item="valuetype System.Collections.Generic.KeyValuePair`2<"types~toString("L",",")">"
      if \cilIsReference(item) then return self~cpu~boxOf(item,v)
    end
    return v
  end
  if key=="get_IsSynchronized()" then if type~right(2)=="[]" | type~pos("class System.Collections.Generic.List`1<")=1 then return self~bool(.false)
  if base=="System.Collections.IList" then if type~right(2)=="[]" | type~pos("class System.Collections.Generic.List`1<")=1 then return self~untyped(o,key,args,ob)      /* dev33 */
  if type=="string" & key=="GetEnumerator()" then do
    a=env~serve(.CilOutsideMethod~new("System.String::ToCharArray",.true,"char[]",.array~new,""),args)
    return self~arrayEnumerate(o,.array~of(a))
  end
  if type~right(2)=="[]" then select
    when key=="GetEnumerator()" then return self~arrayEnumerate(o,args)
    when key=="get_Count()" then return .CilValue~new("I4",ob~length)
    when key=="get_Item(int32)" then do
      if args[2]~v<0 | args[2]~v>=ob~length then self~cpu~throw("System.ArgumentOutOfRangeException","element" args[2]~v "of" ob~length,"Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'index')")
      return heap~element(n,args[2]~v)
    end
    when key=="set_Item(int32,!0)" then do
      if args[2]~v<0 | args[2]~v>=ob~length then self~cpu~throw("System.ArgumentOutOfRangeException","element" args[2]~v "of" ob~length,"Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'index')")
      heap~setElement(n,args[2]~v,args[3]); return .nil
    end
    when key=="IndexOf(!0)" | key=="Contains(!0)" then do
      at=-1
      do k=0 to ob~length-1 until at>=0
        if self~same(o,heap~element(n,k),args[2]) then at=k
      end
      if key=="Contains(!0)" then return self~bool(at>=0)
      return .CilValue~new("I4",at)
    end
    when key=="get_IsReadOnly()" then return self~bool(base~right(2)=="`1")      /* an array says that it is to be read only when it is seen as IList<T>, not as IList (dev33) */
    when key=="get_IsFixedSize()" then return self~bool(.true)
    when wordpos(key,"Add(!0) Insert(int32,!0) Remove(!0) RemoveAt(int32)")>0 & base~right(2)=="`1" then self~cpu~throw("System.NotSupportedException",key "of an array","Collection was of a fixed size.")
    when key=="Clear()" & base~right(2)=="`1" then self~cpu~throw("System.NotSupportedException","Clear of an array","Collection is read-only.")
    otherwise env~refuse(o)
  end
  parse var type "class " name
  do while self~cpu~program~classes[name]\==.nil; name=self~cpu~program~classes[name]~parent; end      /* a class of the program that comes from List or Dictionary (dev37) */
  parse var name bare "<" .
  if (key=="get_IsReadOnly()" | key=="get_IsFixedSize()") & (bare=="System.Collections.Generic.List`1" | bare=="System.Collections.Generic.Dictionary`2") then return self~bool(.false)
  types=self~typeArguments(name)
  select
    when bare=="System.Collections.Generic.List`1" then v=self~list(o,key,args,types)
    when bare=="System.Collections.Generic.Dictionary`2" then v=self~dictionary(o,key,args,types)
    otherwise env~refuse(o)
  end
  if key=="GetEnumerator()" then return .CilValue~new("O",heap~newBox("valuetype" v~v~typeName,v))
  return v
/* An array or a List as IList without a type (dev33): what goes out is in a box, what comes in is looked at.  Measured on .NET 10. */
::method untyped
  expose env
  use arg o,key,args,ob
  heap=self~heap; cpu=self~cpu; n=args[1]~v; array=(ob~type~right(2)=="[]"); parse var key member "("
  if array then do; item=heap~at("ET."n); if item==.nil then item=ob~elementType; end
  else item=self~typeArguments(ob~type~substr(7))[1]
  plain=cilIsReference(item)
  if member=="get_IsReadOnly" then return self~bool(.false)
  if member=="get_IsFixedSize" then return self~bool(array)
  if array & wordpos(member,"Add Insert Remove RemoveAt")>0 then cpu~throw("System.NotSupportedException",key "of an array","Collection was of a fixed size.")
  if array & wordpos(member,"get_Item set_Item")>0 then if args[2]~v<0 | args[2]~v>=ob~length then cpu~throw("System.IndexOutOfRangeException","element" args[2]~v "of" ob~length)
  typed="System.Collections.Generic.IList`1"
  select
    when member=="get_Item" then do
      v=self~throughInterface(o,typed,key,args)
      if plain then return v
      return cpu~boxOf(item,v)
    end
    when member=="RemoveAt" then return self~throughInterface(o,typed,key,args)
    when member=="Clear" then do
      if \array then return self~throughInterface(o,typed,key,args)
      do k=0 to ob~length-1; heap~setElement(n,k,cilZero(ob~elementType)); end
      return .nil
    end
    when wordpos(member,"set_Item Add Insert Contains IndexOf Remove")=0 then env~refuse(o)
    otherwise nop
  end
  at=args~items; v=args[at]; given=args~copy; has=heap~object(v~v)
  if v~v=0 then fits=plain
  else if plain then fits=cpu~isType(v~v,item)
  else fits=(has~type=="box" item)
  if \plain & item~left(28)=="valuetype System.Nullable`1<" then env~refuse(o)
  if wordpos(member,"Contains IndexOf Remove")>0 then do
    if \fits then do
      if member=="Contains" then return self~bool(.false)
      if member=="IndexOf" then return .CilValue~new("I4",-1)
      return .nil
    end
  end
  else if \fits then do
    if array then do
      if v~v=0 then do; heap~setElement(n,args[2]~v,cilZero(ob~elementType)); return .nil; end
      if \plain & has~type~left(4)=="box " then env~refuse(o)      /* a smaller number is made wider: not modelled */
      cpu~throw("System.InvalidCastException",heap~describe(v~v) "is no" item,"Object cannot be stored in an array of this type.")
    end
    if v~v=0 then cpu~throw("System.ArgumentNullException","null for a list of" item,"Value cannot be null. (Parameter '"word("value item",1+(member\=="set_Item"))"')")
    select
      when has~type=="string" then text=has~text
      when has~type~left(4)=="box " & wordpos(has~type~substr(5),"int32 int64 int16 uint8")>0 then text=heap~boxed(v~v)~v
      otherwise env~refuse(o)
    end
    cpu~throw("System.ArgumentException",heap~describe(v~v) "is no" item,'The value "'text'" is not of type "'cilRuntimeName(item)'" and cannot be used in this generic collection. (Parameter '"'value')")
  end
  if \plain then given[at]=heap~boxed(v~v)
  key=member"("; if at=3 then key=key"int32,"; key=key"!0)"
  v=self~throughInterface(o,typed,key,given)
  if member=="Add" then return .CilValue~new("I4",heap~at("C."n)~items-1)
  if member=="Remove" then return .nil
  return v
::method same
  expose env
  use arg o,a,b
  numeric digits 20
  whole="I4 I8 I"
  if wordpos(a~kind,whole)>0 & wordpos(b~kind,whole)>0 then return a~v=b~v
  if a~isFloat & b~isFloat then if a~kind==b~kind then return .CilNumbers~new(env)~sameFloat(a~v,b~v,a~floatBytes)       /* Double.Equals (dev7) */
  if a~kind=="S" & b~kind=="S" then if a~v~typeName==b~v~typeName & (a~v~typeName=="System.DateTime" | a~v~typeName=="System.TimeSpan") then do      /* by their ticks (dev11) */
    dates=.CilDates~new(env)
    return dates~ticksOf(o,a)=dates~ticksOf(o,b)
  end
  if a~kind=="S" & b~kind=="S" then if a~v~typeName=="System.Guid" & b~v~typeName=="System.Guid" then return env~guids~hexOf(o,a)==env~guids~hexOf(o,b)      /* dev18 */
  if a~kind=="S" & b~kind=="S" then if a~v~typeName=="System.Decimal" & b~v~typeName=="System.Decimal" then do      /* Decimal.Equals: 1.5 is 1.50 (dev10) */
    dec=.CilDecimals~new(env)
    return .CilDecimal~compare(dec~decimalOf(o,a),dec~decimalOf(o,b))=0
  end
  if a~kind=="O" & b~kind=="O" then do
    if self~cpu~ownMethod(a,"Equals(object)")\==.nil then call fault "NOT_MODELLED",o~signature "on objects of a class that has its own Equals","Integers, char, bool, strings, and objects without an Equals of their own are compared."
    return env~sameObject(a,b)
  end
  call fault "NOT_MODELLED",o~signature "comparing" a~kindName "with" b~kindName,"Integers, char, bool, strings, and objects without an Equals of their own are compared."
::method position                          /* of a value in an array of values, from 0; or -1 */
  use arg o,items,value
  do k=1 to items~items
    if self~same(o,items[k],value) then return k-1
  end
  return -1
::method bool
  use arg b
  if b then return .CilValue~new("I4",1)
  return .CilValue~new("I4",0)
::method changed                           /* a list or a dictionary has other content now, and a foreach over it ends */
  use arg n,items
  heap=self~heap
  heap~set("C."n,items); heap~set("CV."n,heap~at("CV."n)+1)
::method outOfRange
  use arg what
  self~cpu~throw("System.ArgumentOutOfRangeException",what,"Index was out of range. Must be non-negative and less than the size of the collection. (Parameter 'index')")
::method structAt                          /* the struct a pointer points to (the object of a method of a value type) */
  expose env
  use arg o,pointer
  if pointer~kind\=="&" then env~refuse(o)
  s=pointer~v~get
  if s==.nil then s=cilZero(pointer~v~type)
  if s==.nil then env~refuse(o)
  if s~kind\=="S" then env~refuse(o)
  return s~v

/* ---------- List<T> ---------- */
::method list
  expose env
  use arg o,key,args,types
  numeric digits 20
  cpu=self~cpu; heap=self~heap
  if args[1]~kind\=="O" then env~refuse(o)
  n=args[1]~v
  if n=0 then cpu~throw("System.NullReferenceException","the list of" o~signature "is null")
  if key==".ctor()" | key==".ctor(int32)" then do
    if key==".ctor(int32)" then if args[2]~v<0 then cpu~throw("System.ArgumentOutOfRangeException","a list made with the capacity" args[2]~v,"Non-negative number required. (Parameter 'capacity')")
    heap~set("C."n,.array~new); heap~set("CV."n,0)
    return .nil
  end
  items=heap~at("C."n)
  if items==.nil then env~refuse(o)
  count=items~items
  select
    when key=="get_Count()" then return .CilValue~new("I4",count)
    when key=="Add(!0)" then do
      new=items~copy; new~append(args[2])
      self~changed(n,new)
    end
    when key=="get_Item(int32)" then do
      i=args[2]~v
      if i<0 | i>=count then self~outOfRange("item" i "of a list of" count)
      return items[i+1]
    end
    when key=="set_Item(int32,!0)" then do
      i=args[2]~v
      if i<0 | i>=count then self~outOfRange("item" i "of a list of" count)
      new=items~copy; new[i+1]=args[3]
      self~changed(n,new)
    end
    when key=="RemoveAt(int32)" then do
      i=args[2]~v
      if i<0 | i>=count then self~outOfRange("RemoveAt" i "of a list of" count)
      new=items~copy; new~delete(i+1)
      self~changed(n,new)
    end
    when key=="Insert(int32,!0)" then do
      i=args[2]~v
      if i<0 | i>count then cpu~throw("System.ArgumentOutOfRangeException","Insert at" i "of a list of" count,"Index must be within the bounds of the List. (Parameter 'index')")
      new=items~copy
      if i=0 then new~insert(args[3],.nil)
      else new~insert(args[3],i)
      self~changed(n,new)
    end
    when key=="Clear()" then self~changed(n,.array~new)
    when key=="Contains(!0)" then return self~bool(self~position(o,items,args[2])>=0)
    when key=="IndexOf(!0)" then return .CilValue~new("I4",self~position(o,items,args[2]))
    when key=="Remove(!0)" then do
      i=self~position(o,items,args[2])
      if i<0 then return self~bool(.false)
      new=items~copy; new~delete(i+1)
      self~changed(n,new)
      return self~bool(.true)
    end
    when key=="Sort()" then self~changed(n,self~sorted(o,items,types[1]))
    when key=="Reverse()" then do
      new=.array~new
      do k=count to 1 by -1; new~append(items[k]); end
      self~changed(n,new)
    end
    when key=="ToArray()" then do
      type=self~cpu~program~storageOf(types[1])        /* an enum is kept as its integer (dev24) */
      a=heap~newArray(type,count)
      if type\==types[1] then heap~set("ET."a,types[1])
      do k=1 to count
        v=cilStore(items[k],type)
        if v==.nil then call fault "NOT_MODELLED","ToArray of a list of" type,"Lists of integers, char, bool, strings, objects and structs of the program give an array."
        heap~setElement(a,k-1,v)
      end
      return .CilValue~new("O",a)
    end
    when key=="GetEnumerator()" then do
      d=.directory~new
      d["list"]=n; d["index"]=0; d["version"]=heap~at("CV."n)
      return .CilValue~new("S",.CilStruct~new("System.Collections.Generic.List`1/Enumerator<"types~toString("L",",")">",d))
    end
    otherwise env~refuse(o)
  end
  return .nil
/* Sort(): integers by their number.  Texts: the runtime puts them in the order of the culture of the machine, so only
   texts for which every culture and the plain order of the characters agree are put in order: a-z and 0-9. */
::method sorted
  expose env
  use arg o,items,type
  numeric digits 20
  heap=self~heap
  new=.array~new
  if type=="string" then do
    do v over items
      if v~v=0 then call fault "NOT_MODELLED","Sort of a list of strings that has null in it"
      t=heap~object(v~v)~text
      if verify(t,xrange("20"x,"7E"x))>0 then call fault "NOT_MODELLED",'Sort of a list of strings with "'t'" in it',"Texts of ASCII without control characters are sorted."
      at=0
      do k=1 to new~items
        if cilTextOrder(heap~object(new[k]~v)~text,t)>0 then leave
        at=k
      end
      if at=0 then new~insert(v,.nil)
      else new~insert(v,at)
    end
    return new
  end
  if type=="valuetype System.DateTime" | type=="valuetype System.TimeSpan" then do      /* by their ticks (dev11) */
    dates=.CilDates~new(env)
    do v over items
      x=dates~ticksOf(o,v); at=0
      do k=1 to new~items
        if dates~ticksOf(o,new[k])>x then leave
        at=k
      end
      if at=0 then new~insert(v,.nil)
      else new~insert(v,at)
    end
    return new
  end
  if type=="valuetype System.Decimal" then do
    /* Decimal.CompareTo.  1.5 and 1.50 are equal there and are written differently, and the sort of the runtime does
       not keep equal values in their order, so a list with two such is refused by name (dev10). */
    dec=.CilDecimals~new(env)
    do v over items
      x=dec~decimalOf(o,v); at=0
      do k=1 to new~items
        c=.CilDecimal~compare(dec~decimalOf(o,new[k]),x)
        if c=0 then if dec~decimalOf(o,new[k])[3]\=x[3] then call fault "NOT_MODELLED","Sort of a list of decimals with" .CilDecimal~text(dec~decimalOf(o,new[k])) "and" .CilDecimal~text(x) "in it","They are equal for Sort, and the runtime does not lay down which comes first."
        if c>0 then leave
        at=k
      end
      if at=0 then new~insert(v,.nil)
      else new~insert(v,at)
    end
    return new
  end
  if type=="float64" | type=="float32" then do
    /* Double.CompareTo: a NaN is below every number.  +0 and -0 are equal there, and the sort of the runtime does not
       keep equal values in their order, so a list with both is refused by name. */
    n=8; if type=="float32" then n=4
    numbers=.CilNumbers~new(env); plus=.false; minus=.false
    do v over items
      if v~v=0 then plus=.true
      if v~v=2**(8*n-1) then minus=.true
      at=0
      do k=1 to new~items
        if numbers~orderFloat(new[k]~v,v~v,n)>0 then leave
        at=k
      end
      if at=0 then new~insert(v,.nil)
      else new~insert(v,at)
    end
    if plus & minus then call fault "NOT_MODELLED","Sort of a list of" type "with both 0 and -0 in it","They are equal for Sort, and the runtime does not lay down which comes first."
    return new
  end
  if wordpos(type,"int8 uint8 int16 uint16 int32 uint32 int64 uint64 char")=0 then call fault "NOT_MODELLED","Sort of a list of" type,"Lists of integers, of floats, of char, and of plain texts are sorted."
  do v over items
    at=0
    do k=1 to new~items
      if new[k]~v>v~v then leave
      at=k
    end
    if at=0 then new~insert(v,.nil)
    else new~insert(v,at)
  end
  return new
/* foreach over a System.Array, as Enum.GetValues gives it (dev14).  The enumerator is an object of the runtime's
   class System.ArrayEnumerator; where it stands is the heap key AE.n: array(the array, place).  The place is 0 before
   the first MoveNext, 1 to the number of elements on an element, and one more than that at the end. */
::method arrayEnumerate
  expose env
  use arg o,args
  heap=self~heap
  if args[1]~kind\=="O" then env~refuse(o)
  if args[1]~v=0 then self~cpu~throw("System.NullReferenceException","GetEnumerator of a null array")
  n=args[1]~v
  if heap~object(n)~type~right(2)\=="[]" then env~refuse(o)
  e=heap~allocate(.CilObject~new("class System.ArrayEnumerator",0))
  heap~set("AE."e,.array~of(n,0))
  return .CilValue~new("O",e)
::method arrayEnumerator
  expose env
  use arg o,key,args
  heap=self~heap
  if args[1]~kind\=="O" then env~refuse(o)
  if args[1]~v=0 then self~cpu~throw("System.NullReferenceException",o~signature "of null")
  e=args[1]~v
  st=heap~at("AE."e)
  if st==.nil then env~refuse(o)             /* an enumerator of another kind: not modelled through the interface */
  n=st[1]; i=st[2]; count=heap~object(n)~length
  select
    when key=="MoveNext()" then do
      if i<count then do
        heap~set("AE."e,.array~of(n,i+1))
        return self~bool(.true)
      end
      heap~set("AE."e,.array~of(n,count+1))
      return self~bool(.false)
    end
    when key=="Reset()" then do
      heap~set("AE."e,.array~of(n,0))
      return .nil
    end
    when key=="get_Current()" then do
      if i=0 then self~cpu~throw("System.InvalidOperationException","Current before MoveNext","Enumeration has not started. Call MoveNext.")
      if i>count then self~cpu~throw("System.InvalidOperationException","Current after the last element","Enumeration already finished.")
      v=heap~element(n,i-1)
      type=heap~at("ET."n)                     /* an array of an enum: the enum, not the integer it keeps */
      if type==.nil then type=heap~object(n)~elementType
      if v==.nil then call fault "NOT_MODELLED","Current of an array of" type
      if cilIsReference(type) then return v
      return self~cpu~boxOf(type,v)    /* a new box at every call, as the runtime gives */
    end
    otherwise env~refuse(o)
  end
::method listEnumerator
  expose env
  use arg o,key,args,types
  heap=self~heap
  st=self~structAt(o,args[1])
  select
    when key=="MoveNext()" then do
      n=st~field("list")
      if n==.nil then env~refuse(o)
      items=heap~at("C."n); i=st~field("index")
      if st~field("version")\=heap~at("CV."n) then self~cpu~throw("System.InvalidOperationException","the list was changed while a foreach went over it","Collection was modified; enumeration operation may not execute.")
      if i<items~items then do
        args[1]~v~put(.CilValue~new("S",st~with("current",items[i+1])~with("index",i+1)))
        return self~bool(.true)
      end
      st=st~with("index",items~items+1)
      z=cilZero(types[1])
      if z\==.nil then st=st~with("current",z)
      args[1]~v~put(.CilValue~new("S",st))
      return self~bool(.false)
    end
    when key=="get_Current()" then do
      v=st~field("current")
      if v==.nil then v=cilZero(types[1])
      if v==.nil then env~refuse(o)
      return v
    end
    when key=="Dispose()" then nop
    otherwise env~refuse(o)
  end
  return .nil

/* ---------- Dictionary<K,V> ---------- */
::method keyText                           /* a key in the text of an exception */
  expose env
  use arg o,type,key
  return env~shown(o,type,key)
::method slotOf                            /* the slot that has a key, from 1; or 0 */
  use arg o,slots,key
  do k=1 to slots~items
    if slots[k]=="FREE" then iterate
    if self~same(o,slots[k][1],key) then return k
  end
  return 0
::method insert                            /* a new key: in the slot that was freed last, or in a new one at the end */
  use arg n,slots,key,value
  heap=self~heap
  free=heap~at("CF."n); new=slots~copy
  if free~items>0 then do
    new[free[free~items]]=.array~of(key,value)
    left=free~copy; left~delete(free~items)
    heap~set("CF."n,left)
  end
  else new~append(.array~of(key,value))
  self~changed(n,new)
::method dictionary
  expose env
  use arg o,key,args,types
  numeric digits 20
  cpu=self~cpu; heap=self~heap
  if args[1]~kind\=="O" then env~refuse(o)
  n=args[1]~v
  if n=0 then cpu~throw("System.NullReferenceException","the dictionary of" o~signature "is null")
  if key==".ctor()" | key==".ctor(int32)" then do
    if wordpos(types[1],"string int8 uint8 int16 uint16 int32 uint32 int64 uint64 char bool")=0 then if \cpu~program~isEnum(types[1]) then if types[1]~left(10)\=="valuetype " | \cilBaseStruct(types[1]~substr(11)) then call fault "NOT_MODELLED","a dictionary with keys of type" types[1],"Keys that are integers, char, bool, string or an enum of the program are modelled."
    if key==".ctor(int32)" then if args[2]~v<0 then call fault "NOT_MODELLED","a dictionary made with the capacity" args[2]~v
    heap~set("C."n,.array~new); heap~set("CV."n,0); heap~set("CF."n,.array~new)
    return .nil
  end
  slots=heap~at("C."n)
  if slots==.nil then env~refuse(o)
  if key=="get_Count()" then return .CilValue~new("I4",slots~items-heap~at("CF."n)~items)
  if key=="Clear()" then do                    /* it ends no foreach: the runtime does not count it as a change */
    heap~set("C."n,.array~new); heap~set("CF."n,.array~new)
    return .nil
  end
  if key=="GetEnumerator()" then do
    d=.directory~new
    d["dictionary"]=n; d["index"]=0; d["version"]=heap~at("CV."n)
    return .CilValue~new("S",.CilStruct~new("System.Collections.Generic.Dictionary`2/Enumerator<"types~toString("L",",")">",d))
  end
  if wordpos(key,"Add(!0,!1) set_Item(!0,!1) get_Item(!0) ContainsKey(!0) TryGetValue(!0,!1&) Remove(!0)")=0 then env~refuse(o)
  k=args[2]
  if k~kind=="O" then if k~v=0 then cpu~throw("System.ArgumentNullException","a key that is null","Value cannot be null. (Parameter 'key')")
  at=self~slotOf(o,slots,k)
  select
    when key=="Add(!0,!1)" then do
      if at>0 then cpu~throw("System.ArgumentException","the key is in the dictionary","An item with the same key has already been added. Key:" self~keyText(o,types[1],k))
      self~insert(n,slots,k,args[3])
    end
    when key=="set_Item(!0,!1)" then do
      if at=0 then self~insert(n,slots,k,args[3])
      else do                                  /* another value for a key that is there: no foreach ends */
        new=slots~copy; new[at]=.array~of(slots[at][1],args[3])
        heap~set("C."n,new)
      end
    end
    when key=="get_Item(!0)" then do
      if at=0 then cpu~throw("System.Collections.Generic.KeyNotFoundException","the key is not in the dictionary","The given key '"self~keyText(o,types[1],k)"' was not present in the dictionary.")
      return slots[at][2]
    end
    when key=="ContainsKey(!0)" then return self~bool(at>0)
    when key=="TryGetValue(!0,!1&)" then do
      if args[3]~kind\=="&" then env~refuse(o)
      if at>0 then v=slots[at][2]
      else v=cilZero(types[2])
      if v==.nil then call fault "NOT_MODELLED","TryGetValue of a dictionary with values of type" types[2]
      args[3]~v~put(v)
      return self~bool(at>0)
    end
    when key=="Remove(!0)" then do             /* the slot is free; no foreach ends */
      if at=0 then return self~bool(.false)
      new=slots~copy; new[at]="FREE"
      free=heap~at("CF."n)~copy; free~append(at)
      heap~set("C."n,new); heap~set("CF."n,free)
      return self~bool(.true)
    end
    otherwise env~refuse(o)
  end
  return .nil
::method dictionaryEnumerator
  expose env
  use arg o,key,args,types
  heap=self~heap
  st=self~structAt(o,args[1])
  pairType="System.Collections.Generic.KeyValuePair`2<"types~toString("L",",")">"
  select
    when key=="MoveNext()" then do
      n=st~field("dictionary")
      if n==.nil then env~refuse(o)
      slots=heap~at("C."n); i=st~field("index")
      if st~field("version")\=heap~at("CV."n) then self~cpu~throw("System.InvalidOperationException","the dictionary was changed while a foreach went over it","Collection was modified; enumeration operation may not execute.")
      do while i<slots~items
        i=i+1
        if slots[i]=="FREE" then iterate
        d=.directory~new; d["key"]=slots[i][1]; d["value"]=slots[i][2]
        pair=.CilValue~new("S",.CilStruct~new(pairType,d))
        args[1]~v~put(.CilValue~new("S",st~with("current",pair)~with("index",i)))
        return self~bool(.true)
      end
      st=st~with("index",slots~items+1)~with("current",.CilValue~new("S",.CilStruct~new(pairType)))
      args[1]~v~put(.CilValue~new("S",st))
      return self~bool(.false)
    end
    when key=="get_Current()" then do
      v=st~field("current")
      if v==.nil then v=.CilValue~new("S",.CilStruct~new(pairType))
      return v
    end
    when key=="Dispose()" then nop
    otherwise env~refuse(o)
  end
  return .nil
::method pair                              /* KeyValuePair<K,V>: get_Key and get_Value */
  expose env
  use arg o,key,args,types
  if key==".ctor(!0,!1)" then do               /* new KeyValuePair<K,V>(key, value) (dev24) */
    d=.directory~new; d["key"]=args[1]; d["value"]=args[2]
    return .CilValue~new("S",.CilStruct~new("System.Collections.Generic.KeyValuePair`2<"types~toString("L",",")">",d))
  end
  st=self~structAt(o,args[1])
  select
    when key=="get_Key()" then do; v=st~field("key"); type=types[1]; end
    when key=="get_Value()" then do; v=st~field("value"); type=types[2]; end
    otherwise env~refuse(o)
  end
  if v==.nil then v=cilZero(type)
  if v==.nil then env~refuse(o)
  return v

/* ---------- texts with holes ---------- */
/* $"..." of C#: the compiler makes a DefaultInterpolatedStringHandler in a local variable, gives it the pieces,
   and takes the text.  Here it is a struct with the text so far. */
::method holes
  expose env
  use arg o,key,args
  heap=self~heap
  if args[1]~kind\=="&" then env~refuse(o)
  place=args[1]~v
  parse value o~name with name "::" member
  if member==".ctor" then do                    /* dev26: with a provider, and the one of a StringBuilder */
    d=.directory~new; d["text"]=""; d["builder"]=0; d["provider"]=.CilValue~new("O",0)
    select
      when key==".ctor(int32,int32)" then nop
      when key==".ctor(int32,int32,class System.IFormatProvider)" then d["provider"]=args[4]
      when key==".ctor(int32,int32,class System.Text.StringBuilder)" | key==".ctor(int32,int32,class System.Text.StringBuilder,class System.IFormatProvider)" then do
        d["builder"]=args[4]~v; if args~items>4 then d["provider"]=args[5]
      end
      otherwise env~refuse(o)
    end
    place~put(.CilValue~new("S",.CilStruct~new(name,d)))
    return .nil
  end
  st=self~structAt(o,args[1])
  text=st~field("text"); if text==.nil then text=""
  provider=st~field("provider")
  if provider\==.nil then env~under(o,provider)
  select
    when key=="AppendLiteral(string)" | key=="AppendFormatted(string)" then text=text||env~textOf(args[2])
    when key=="AppendFormatted(!!0)" | key=="AppendFormatted(!!0,string)" | key=="AppendFormatted(!!0,int32)" | key=="AppendFormatted(!!0,int32,string)" then do
      /* {value}, {value:F2}, {value,8}, {value,8:F2} */
      type=o~methodTypes[1]; v=args[2]
      if type==.nil then env~refuse(o)
      format=""; width=0
      if key=="AppendFormatted(!!0,string)" then format=env~textOf(args[3])
      if key=="AppendFormatted(!!0,int32)" then width=args[3]~v
      if key=="AppendFormatted(!!0,int32,string)" then do; width=args[3]~v; format=env~textOf(args[4]); end
      text=text||.CilNumbers~new(env)~aligned(self~holeText(o,type,v,format),width)
    end
    when key=="ToStringAndClear()" then do
      place~put(.CilValue~new("S",st~with("text","")))
      return .CilValue~new("O",heap~newString(text))
    end
    otherwise env~refuse(o)
  end
  builder=st~field("builder")
  if builder\==.nil then if builder\=0 then do     /* what goes to a StringBuilder goes there at once */
    was=heap~at("SB."builder); if was==.nil then was=""
    heap~set("SB."builder,was||text); return .nil
  end
  place~put(.CilValue~new("S",st~with("text",text)))
  return .nil
/* The text of a value in a hole.  type: what the compiler says the value is; a value in a box says it itself.
   A string takes no format; a number takes F, N, D, X; an enum is its name, or takes G, F, D, X (dev13). */
::method holeText
  expose env
  use arg o,type,v,format
  heap=self~heap
  if v~kind=="O" then do
    if v~v=0 then return ""
    ob=heap~object(v~v)
    if ob~type=="string" then return ob~text
    if format=="" then return env~shownObject(o,v)        /* an object, or the text ToString of the program gave */
    if ob~type~left(4)=="box " then if ob~type~left(14)\=="box valuetype " | cilBaseStruct(ob~type~substr(15)) then return .CilNumbers~new(env)~formatted(o,ob~type~substr(5),heap~boxed(v~v),format)
    if ob~type~left(14)=="box valuetype " then if self~cpu~program~isEnum(ob~type~substr(5)) then return .CilTypes~new(env)~formatted(o,ob~type~substr(15),heap~boxed(v~v),format)      /* an enum: G, F, D, X (dev13) */
    call fault "NOT_MODELLED",'the format "'format'" of' heap~describe(v~v) "("o~signature")","Numbers take the formats F, N, D and X; an enum takes G, F, D and X."
  end
  if self~cpu~program~isEnum(type) then do
    if format\=="" then return .CilTypes~new(env)~formatted(o,type~substr(11),v,format)
    return env~shown(o,type,v)
  end
  return .CilNumbers~new(env)~formatted(o,type,v,format)
/* String.Format(format, values): {0} is the first value, {{ and }} are braces; {0,8} has a width, {0:F2} a format.
   Every place where a wrong format is told, and its number, is that of .NET (csharp69.cs) (dev26).
   builder: AppendFormat writes as it goes, so what stands before a wrong hole stays in it. */
::method format
  expose env
  use arg o,args,builder=0
  cpu=self~cpu; heap=self~heap
  kinds=o~paramTypes~toString("L",",")
  values=.array~new
  select
    when kinds=="string,object" | kinds=="string,object,object" | kinds=="string,object,object,object" then do k=2 to args~items
      values~append(args[k])
    end
    when kinds=="string,object[]" then do
      if args[2]~v=0 then do
        name="args"; if args[1]~v=0 then name="format"
        cpu~throw("System.ArgumentNullException","Format with an array that is null","Value cannot be null. (Parameter '"name"')")
      end
      do k=0 to heap~object(args[2]~v)~length-1
        values~append(heap~element(args[2]~v,k))
      end
    end
    otherwise env~refuse(o)
  end
  if args[1]~v=0 then cpu~throw("System.ArgumentNullException","Format with a format that is null","Value cannot be null. (Parameter 'format')")
  f=heap~object(args[1]~v)~text
  t=""; k=1; n=f~length; before=""
  if builder\=0 then do; before=heap~at("SB."builder); if before==.nil then before=""; end
  do while k<=n
    p=verify(f,"{}","M",k); if p=0 then p=n+1
    t=t||f~substr(k,p-k); k=p
    if k>n then leave
    c=f~subchar(k); k=k+1
    if k<=n then if f~subchar(k)==c then do; t=t||c; k=k+1; iterate; end
    if builder\=0 then heap~set("SB."builder,before||t)
    if k>n then self~badFormat(f,k,"Format item ends prematurely.")
    if c=="}" then self~badFormat(f,k,"Unexpected closing brace without a corresponding opening brace.")
    parse value self~holeNumber(f,k) with hole k
    do while f~substr(k,1)==" " & k<=n; k=k+1; end
    width=0; format=""
    if k<=n & f~substr(k,1)=="," then do
      k=k+1
      do while f~substr(k,1)==" " & k<=n; k=k+1; end
      left=(f~substr(k,1)=="-"); if left then k=k+1
      parse value self~holeNumber(f,k) with width k
      if left then width=-width
      do while f~substr(k,1)==" " & k<=n; k=k+1; end
    end
    if k>n then self~badFormat(f,k,"Format item ends prematurely.")
    c=f~subchar(k)
    if c==":" then do
      e=verify(f,"{}","M",k+1)
      if e=0 then self~badFormat(f,n+1,"Format item ends prematurely.")
      if f~subchar(e)=="{" then self~badFormat(f,e,"Format item ends prematurely.")
      format=f~substr(k+1,e-k-1); k=e
    end
    else if c\=="}" then self~badFormat(f,k,"Format item ends prematurely.")
    k=k+1
    if hole>=values~items then cpu~throw("System.FormatException","the hole {"hole"} and" values~items "value(s)","Index (zero based) must be greater than or equal to zero and less than the size of the argument list.")
    t=t||.CilNumbers~new(env)~aligned(self~holeText(o,"object",values[hole+1],format),width)
  end
  return .CilValue~new("O",heap~newString(t))
::method holeNumber private                /* digits from k on -> the number and the place behind it; 7 digits are the most */
  use arg f,k
  if k>f~length then self~badFormat(f,k,"Format item ends prematurely.")
  v=f~subchar(k); if verify(v,"0123456789")>0 then self~badFormat(f,k,"Expected an ASCII digit.")
  k=k+1
  do while k<=f~length & v<1000000
    if verify(f~subchar(k),"0123456789")>0 then leave
    v=v*10+f~subchar(k); k=k+1
  end
  return v k
::method badFormat private
  use arg f,k,why
  at=cilUtf16Length(f~left(k-1))
  self~cpu~throw("System.FormatException",'the format "'f'"',"Input string was not in a correct format. Failure to parse near offset" at"." why)
