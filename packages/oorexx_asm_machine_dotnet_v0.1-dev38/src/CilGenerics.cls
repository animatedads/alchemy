/* CilGenerics.cls - oorexx_asm_machine_dotnet v0.1-dev23
 *
 * The generic classes and methods of the program (II.9).  When an assembly has been read, every generic class and method
 * is made once for each list of types it is used with, as the .NET runtime makes them: a class Stack`1<int32> with fields
 * and methods of its own, a method P::Max<string> with its own copy of the instructions.  In a copy each token that
 * depends on !0 or !!0 is replaced by the token of what it stands for there.  The chip then runs them like all others:
 * it does not know that a method was generic, and a step back needs nothing new.
 *
 * The instructions of a copy are made when it is entered for the first time, as the runtime compiles a method then.  So a
 * program that names ever larger types (a method that calls itself with an array of its own T) has as many as it uses.
 * Nothing of this is state: a copy that a step back leaves behind is the one that the next step forward finds again.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::options digits 20

::class CilGenerics public
::constant module_version "0.1-dev38"
::constant module_lastChanged "2027-01-02"
::constant LIMIT 20000                     /* classes and methods that are made for one program */

/* p: the CilProgram.  specs: token of a MethodSpec -> array(token of the method, array of types).  impls: name of a class ->
   array of array(token of the body, token of what it implements). */
::method init
  expose p specs impls made total nextToken nextBase second plainDictionary reader image
  use arg p,specs,impls,reader                 /* reader: the class CilImage, which needs this one */
  made=.directory~new; total=0
  nextToken=.directory~new
  nextToken["m"]=109051904; nextToken["o"]=176160768; nextToken["f"]=75497472; nextToken["t"]=461373440      /* 06, 0A, 04, 1B with 0x800000 */
  nextBase=0
  do s over p~segments; nextBase=max(nextBase,s~base+s~size); end
  nextBase=max(nextBase,268435456); second=.false; plainDictionary=""; image=.nil
  nextBase=(nextBase%65536+1)*65536
::attribute image get                      /* of the second assembly, or .nil */
::method token
  expose nextToken
  use arg kind
  nextToken[kind]=nextToken[kind]+1
  return nextToken[kind]
::method count
  expose total
  use arg what
  total=total+1
  if total>self~LIMIT then call fault "NOT_MODELLED","a program that uses its generics with more than" self~LIMIT "lists of types; the last was" what,"A generic method that calls itself with a larger type each time has no end here."

/* The second assembly (dev24): guest/guest.dll, the classes of the base library that call the program back - LINQ, HashSet, Queue,
   Stack, a Dictionary for keys with an Equals of their own, and what stands in for members of List, Array and String.  It is
   read when something of it is named for the first time.  Its tokens have 0x400000 more, its addresses 0x08000000. */
::constant TYPES "System.Text.Json.Utf8JsonReader System.Text.Json.Utf8JsonWriter System.Text.Json.JsonReaderOptions System.Text.Json.JsonWriterOptions System.Text.Json.Serialization.JsonConverter`1 System.Text.Json.Nodes.JsonNode System.Text.Json.Nodes.JsonObject System.Text.Json.Nodes.JsonArray System.Text.Json.Nodes.JsonValue System.Text.Json.Nodes.JsonNodeOptions System.Text.Json.JsonSerializer System.Text.Json.JsonSerializerOptions System.Text.Json.JsonDocument System.Text.Json.JsonDocumentOptions System.Text.Json.JsonElement System.Text.Json.JsonProperty System.Text.Json.JsonException System.Text.Json.JsonNamingPolicy System.Text.Json.Serialization.JsonConverter System.Text.Json.Serialization.JsonConverterFactory System.Text.Json.Serialization.JsonStringEnumConverter System.Text.Json.Serialization.JsonStringEnumConverter`1 System.Text.Json.Serialization.ReferenceHandler System.Text.Encodings.Web.TextEncoder System.Text.Encodings.Web.JavaScriptEncoder System.Text.RegularExpressions.Regex System.Text.RegularExpressions.Match System.Text.RegularExpressions.Group System.Text.RegularExpressions.Capture System.Text.RegularExpressions.MatchCollection System.Text.RegularExpressions.GroupCollection System.Text.RegularExpressions.CaptureCollection System.Text.RegularExpressions.MatchEvaluator System.Text.RegularExpressions.RegexParseException System.Text.RegularExpressions.RegexMatchTimeoutException System.Text.RegularExpressions.ValueMatch System.Text.RegularExpressions.Regex/ValueMatchEnumerator System.IO.Stream System.IO.MemoryStream System.IO.StreamReader System.IO.StreamWriter System.IO.BinaryReader System.IO.BinaryWriter System.Int128 System.UInt128 System.Numerics.BigInteger System.Uri System.UriFormatException System.ComponentModel.INotifyPropertyChanged System.ComponentModel.INotifyPropertyChanging System.Collections.Specialized.INotifyCollectionChanged System.Collections.Immutable.ImmutableArray System.Collections.Immutable.ImmutableArray`1 System.Collections.Immutable.ImmutableList System.Collections.Immutable.ImmutableList`1 System.Collections.Immutable.ImmutableDictionary System.Collections.Immutable.ImmutableDictionary`2 System.Collections.Immutable.IImmutableDictionary`2 System.Collections.Immutable.IImmutableSet`1 System.Collections.Immutable.ImmutableHashSet System.Collections.Immutable.ImmutableHashSet`1 System.Collections.Immutable.ImmutableStack System.Collections.Immutable.ImmutableStack`1 System.Collections.Immutable.ImmutableQueue System.Collections.Immutable.ImmutableQueue`1 System.Runtime.InteropServices.ImmutableCollectionsMarshal System.Linq.ImmutableArrayExtensions System.Collections.Frozen.FrozenDictionary System.Collections.Frozen.FrozenDictionary`2 System.Collections.Frozen.FrozenSet System.Collections.Frozen.FrozenSet`1 System.Threading.Channels.Channel System.Threading.Channels.Channel`1 System.Threading.Channels.Channel`2 System.Threading.Channels.ChannelReader`1 System.Threading.Channels.ChannelWriter`1 System.Threading.Channels.ChannelOptions System.Threading.Channels.UnboundedChannelOptions System.Threading.Channels.BoundedChannelOptions System.Threading.Channels.ChannelClosedException System.Threading.PeriodicTimer System.Version System.Collections.BitArray System.ComponentModel.PropertyChangedEventArgs System.ComponentModel.PropertyChangingEventArgs System.Collections.Specialized.NotifyCollectionChangedEventArgs System.Collections.ObjectModel.Collection`1 System.Collections.ObjectModel.ObservableCollection`1 System.Collections.ObjectModel.ReadOnlyDictionary`2 System.Threading.Lock System.HashCode Alchemy.Grid2`1 Alchemy.Grid3`1 Alchemy.Grid4`1 System.Runtime.InteropServices.OSPlatform System.Runtime.InteropServices.RuntimeInformation System.IO.Path System.IO.TextWriter System.IO.StringWriter System.IO.TextReader System.IO.StringReader System.Collections.Generic.CollectionExtensions System.Span`1 System.ReadOnlySpan`1 System.Memory`1 System.ReadOnlyMemory`1 System.MemoryExtensions System.Index System.Range System.ArraySegment`1 System.Text.SpanLineEnumerator System.Runtime.InteropServices.MemoryMarshal System.Runtime.InteropServices.CollectionsMarshal System.Linq.Enumerable System.Linq.IGrouping`2 System.Linq.ILookup`2 System.Linq.IOrderedEnumerable`1 System.Linq.Lookup`2 System.Collections.Generic.HashSet`1 System.Collections.Generic.Queue`1 System.Collections.Generic.Stack`1 System.StringComparer System.ValueTuple`1 System.ValueTuple`2 System.ValueTuple`3 System.ValueTuple`4 System.ValueTuple`5 System.ValueTuple`6 System.ValueTuple`7 System.Tuple System.Tuple`1 System.Tuple`2 System.Tuple`3 System.Tuple`4 System.Tuple`5 System.Tuple`6 System.Tuple`7 System.Nullable System.Nullable`1 System.Collections.Generic.SortedDictionary`2 System.Collections.Generic.SortedList`2 System.Collections.Generic.SortedSet`1 System.Collections.Generic.LinkedList`1 System.Collections.Generic.LinkedListNode`1 System.Collections.Generic.PriorityQueue`2 System.Lazy`1 System.Random System.FormattableString System.Runtime.CompilerServices.FormattableStringFactory System.Diagnostics.Stopwatch System.DateTimeOffset System.DateOnly System.TimeOnly System.Numerics.BitOperations System.AggregateException System.Collections.Generic.IAsyncEnumerable`1 System.Collections.Generic.IAsyncEnumerator`1 System.Collections.ObjectModel.ReadOnlyCollection`1 System.IAsyncDisposable System.OperationCanceledException System.Runtime.CompilerServices.AsyncIteratorMethodBuilder System.Runtime.CompilerServices.AsyncTaskMethodBuilder System.Runtime.CompilerServices.AsyncTaskMethodBuilder`1 System.Runtime.CompilerServices.AsyncValueTaskMethodBuilder System.Runtime.CompilerServices.AsyncValueTaskMethodBuilder`1 System.Runtime.CompilerServices.AsyncVoidMethodBuilder System.Runtime.CompilerServices.ConfiguredAsyncDisposable System.Runtime.CompilerServices.ConfiguredCancelableAsyncEnumerable`1 System.Runtime.CompilerServices.ConfiguredTaskAwaitable System.Runtime.CompilerServices.ConfiguredTaskAwaitable`1 System.Runtime.CompilerServices.ConfiguredValueTaskAwaitable System.Runtime.CompilerServices.ConfiguredValueTaskAwaitable`1 System.Runtime.CompilerServices.IAsyncStateMachine System.Runtime.CompilerServices.ICriticalNotifyCompletion System.Runtime.CompilerServices.INotifyCompletion System.Runtime.CompilerServices.TaskAwaiter System.Runtime.CompilerServices.TaskAwaiter`1 System.Runtime.CompilerServices.ValueTaskAwaiter System.Runtime.CompilerServices.ValueTaskAwaiter`1 System.Runtime.CompilerServices.YieldAwaitable System.Runtime.ExceptionServices.ExceptionDispatchInfo System.Threading.AsyncLocal`1 System.Threading.AutoResetEvent System.Threading.CancellationToken System.Threading.CancellationTokenRegistration System.Threading.CancellationTokenSource System.Threading.CountdownEvent System.Threading.EventWaitHandle System.Threading.Interlocked System.Threading.LazyInitializer System.Threading.ManualResetEvent System.Threading.ManualResetEventSlim System.Threading.SemaphoreSlim System.Threading.SpinWait System.Threading.Tasks.Parallel System.Threading.Tasks.ParallelLoopResult System.Threading.Tasks.ParallelLoopState System.Threading.Tasks.ParallelOptions System.Threading.Tasks.Sources.IValueTaskSource System.Threading.Tasks.Sources.IValueTaskSource`1 System.Threading.Tasks.Sources.ManualResetValueTaskSourceCore`1 System.Threading.Tasks.Task System.Threading.Tasks.TaskAsyncEnumerableExtensions System.Threading.Tasks.TaskCanceledException System.Threading.Tasks.TaskCompletionSource System.Threading.Tasks.TaskCompletionSource`1 System.Threading.Tasks.TaskExtensions System.Threading.Tasks.TaskFactory System.Threading.Tasks.TaskFactory`1 System.Threading.Tasks.TaskScheduler System.Threading.Tasks.Task`1 System.Threading.Tasks.ValueTask System.Threading.Tasks.ValueTask`1 System.Threading.Thread System.Threading.ThreadLocal`1 System.Threading.ThreadPool System.Threading.Timer System.Threading.Volatile System.Threading.WaitHandle System.EventArgs System.Threading.ReaderWriterLockSlim System.Collections.Concurrent.IProducerConsumerCollection`1 System.Collections.Concurrent.ConcurrentDictionary`2 System.Collections.Concurrent.ConcurrentQueue`1 System.Collections.Concurrent.ConcurrentStack`1 System.Collections.Concurrent.ConcurrentBag`1 System.Collections.Concurrent.BlockingCollection`1"
/* the members that classes of it stand in for; the second list: only when T is a type of the program */
::constant LISTMORE "New AddRange InsertRange ForEach Find FindLast FindIndex FindLastIndex FindAll Exists TrueForAll RemoveAll GetRange RemoveRange ConvertAll BinarySearch CopyTo LastIndexOf AsReadOnly"
::constant LISTOWN "Contains IndexOf Remove Sort"
::constant MATHMORE "Clamp DivRem BigMul CopySign BitIncrement BitDecrement ScaleB ILogB MaxMagnitude MinMagnitude IEEERemainder SinCos Max Min Abs Sign IsEvenInteger IsOddInteger IsPow2 PopCount Log2"      /* dev29 */
::constant WITHMATHS "System.Math System.MathF System.Int32 System.Int64 System.UInt32 System.UInt64 System.Int16 System.UInt16 System.Byte System.SByte System.Double System.Single System.Decimal"
::constant HELPED "System.ArgumentNullException System.ArgumentException System.ArgumentOutOfRangeException System.ObjectDisposedException"
::constant NUMMORE "IsNegative IsPositive IsInteger IsRealNumber CreateChecked CreateSaturating CreateTruncating RotateLeft RotateRight LeadingZeroCount TrailingZeroCount MaxNumber MinNumber"
::constant ARRAYMORE "Sort BinarySearch IndexOf LastIndexOf Find FindLast FindIndex FindAll Exists TrueForAll ForEach ConvertAll Fill Resize AsReadOnly"
::method guest
  expose p specs impls second reader image
  if second then return
  second=.true
  here=.context~package~name; path=here~left(here~lastPos("/"))"../guest/guest.dll"
  s=.stream~new(path)
  if s~open("read")\="READY:" then call fault "NO_FILE","cannot read" path,"guest.dll belongs to this package."
  bytes=s~charin(1,s~chars); s~close
  more=reader~new(bytes,path,4194304)~read(p); image=more[3]
  do t over more[1]~allIndexes; specs[t]=more[1][t]; end
  do t over more[2]~allIndexes; impls[t]=more[2][t]; end
  do name over p~classes~allIndexes              /* Dictionary is the one of the surroundings for most keys: see templateOf */
    if name~left(39)=="System.Collections.Generic.Dictionary`2" then if p~classes[name]~generic>0 then do; c=p~classes~remove(name); p~classes["+"name]=c; end
  end
  self~run(.true)
/* Is the class with this template one of the second assembly?  Then it is read now. */
::method provides
  expose second
  use arg template
  if second then return
  parse var template outer "/" .
  if wordpos(outer,self~TYPES)>0 then self~guest
/* the class that an instance is made of, or .nil: a class of the surroundings.  s: what split gives */
::method templateOf
  expose p
  use arg s
  if s[1]~left(39)=="System.Collections.Generic.Dictionary`2" then do
    if self~plainKeys(s[2][1]) then return .nil
    self~guest
    return p~classes["+"s[1]]
  end
  self~provides(s[1])
  return p~classes[s[1]]
/* The Dictionary of the surroundings does for keys that need no code of the program, and for what it has: a program that
   names more (Keys, Values, TryAdd, a comparer) has the one of the second assembly for all. */
::method plainKeys
  expose p plainDictionary
  use arg type
  if plainDictionary=="" then do
    plainDictionary=.true
    do token over p~outsideMethods~allIndexes
      if token//16777216>=4194304 then iterate
      o=p~outsideMethods[token]; n=o~name
      if n~pos("IEqualityComparer`1")>0 | o~paramTypes~toString("L",",")~pos("IEqualityComparer`1")>0 then plainDictionary=.false
      if n~pos("System.Collections.Generic.Dictionary`2/KeyCollection")+n~pos("System.Collections.Generic.Dictionary`2/ValueCollection")>0 then plainDictionary=.false
      if n~pos("System.Collections.Generic.Dictionary`2<")\=1 & n~pos("System.Collections.Generic.IDictionary`2<")\=1 & n~pos("System.Collections.Generic.IReadOnlyDictionary`2<")\=1 then iterate
      member=n~substr(n~lastPos("::")+2)
      if wordpos(member,"Add set_Item get_Item ContainsKey TryGetValue Remove Clear get_Count GetEnumerator .ctor")=0 then plainDictionary=.false
      if member=="Remove" & o~paramTypes~items=2 then plainDictionary=.false
      if member==".ctor" & o~paramTypes~items=1 then if o~paramTypes[1]\=="int32" then plainDictionary=.false
    end
  end
  if \plainDictionary | type=="float64" | type=="float32" then return .false
  return \self~own(type)
/* a type whose equality may be code of the program */
::method own
  expose p
  use arg type
  if type=="object" then return .true
  c=p~classes[.CilTypeNames~bare(type)]
  if c==.nil then do
    s=.CilTypeNames~split(.CilTypeNames~bare(type))
    if s\==.nil then c=self~templateOf(s)
  end
  if c==.nil then return .false
  return c~enumType==""
/* The method that stands in for a member of List<T>, Array or String, or .nil.  name: with its types put in. */
::method standIn
  expose p
  use arg o,parent,short,types
  s=.CilTypeNames~split(.CilTypeNames~bare(parent)); all=.array~new; mine=""
  spans=(s==.nil)                              /* a member that takes or gives a span (dev31): Alchemy.SpanMore, by its name with the class before it */
  if spans then spans=(o~paramTypes~toString("L",",")~pos("Span`1<")>0 | wordpos(parent"::"short,"System.Runtime.CompilerServices.RuntimeHelpers::GetSubArray System.String::op_Implicit")>0 | (parent=="System.String" & short=="Create" & types\==.nil))
  if \spans & parent=="System.Console" & (short=="WriteLine" | short=="Write") then spans=(o~paramTypes~items>1 | o~paramTypes[1]=="char[]")
  if \spans & parent=="System.Console" & (short=="get_Out" | short=="get_Error") then spans=.true      /* dev32 */
  if s==.nil & \spans then spans=(wordpos(parent,self~HELPED)>0 & short~left(7)=="ThrowIf") | (parent=="System.String" & short=="GetHashCode" & o~paramTypes~items=1) | (parent=="System.Char" & wordpos(short,"IsSurrogate IsHighSurrogate IsLowSurrogate IsSurrogatePair ConvertToUtf32 ConvertFromUtf32")>0) | (parent=="System.Text.Encoding" & (wordpos(short,"GetChars GetCharCount get_IsSingleByte get_EncodingName GetMaxByteCount GetMaxCharCount Convert GetEncoding")>0 | (wordpos(short,"GetBytes GetByteCount")>0 & (o~paramTypes[1]=="char[]" | o~paramTypes~items>1)))) | (parent=="System.TimeSpan" & short~left(4)=="From" & o~paramTypes[1]\=="float64" & short\=="FromTicks")      /* dev32 */
  select
    when spans then do
      home="Alchemy.SpanMore"
      if short==".ctor" then short="New"
      else if o~instance then do
        mine="class" parent
        if parent=="System.String" then mine="string"
        w=wordpos(parent,"System.Int32 System.UInt32 System.Int64 System.UInt64 System.Int16 System.UInt16 System.Byte System.SByte System.Double System.Single System.Boolean")
        if w>0 then mine=word("int32 uint32 int64 uint64 int16 uint16 uint8 int8 float64 float32 bool",w)"&"
        if cilBaseStruct(parent) then mine="valuetype" parent"&"
      end
      short=parent~substr(parent~lastPos(".")+1)"_"short
    end
    when s\==.nil then do
      if s[1]=="System.Collections.Generic.Comparer`1" & short=="Create" then do; self~guest; return self~method(p~classes["Alchemy.ComparerMore"]~methods[1],p~classes["Alchemy.ComparerMore"],s[2]); end
      if s[1]\=="System.Collections.Generic.List`1" then return .nil
      if short==".ctor" then do
        if o~paramTypes~items\=1 then return .nil
        if o~paramTypes[1]=="int32" then return .nil
        short="New"
      end
      else mine="class System.Collections.Generic.List`1<!!0>"
      if wordpos(short,self~LISTMORE)=0 then do
        if wordpos(short,self~LISTOWN)=0 then return .nil
        if \self~own(s[2][1]) then if short\=="Sort" | o~paramTypes~items=0 then return .nil
      end
      all~append(s[2][1]); home="Alchemy.ListMore"
    end
    when parent=="System.Array" & types\==.nil then do
      if wordpos(short,self~ARRAYMORE)=0 then return .nil
      home="Alchemy.ArrayMore"
    end
    when parent=="System.String" & (short=="Format" | short=="Concat" | short=="Join") & o~paramTypes~lastItem=="object[]" then home="Alchemy.StringMore"
    when parent=="System.String" & (short=="Join" | short=="Concat") then do
      if o~paramTypes~items=0 then return .nil
      if o~paramTypes~lastItem~left(46)\=="class System.Collections.Generic.IEnumerable`1" then return .nil
      home="Alchemy.StringMore"
    end
    when wordpos(short,self~NUMMORE)>0 & wordpos(parent,self~WITHMATHS)>2 then home="Alchemy.Num"parent~substr(8)      /* dev32 */
    when wordpos(short,self~MATHMORE)>0 & wordpos(parent,self~WITHMATHS)>0 then do      /* dev29 */
      /* what the chip has itself stays with it */
      kinds=o~paramTypes~toString("L",",")
      if wordpos(short,"Max Min Abs Sign")>0 then if wordpos(o~paramTypes[1],"int32 int64 float32 float64")>0 | kinds~pos("Decimal")>0 then return .nil
      home="Alchemy.MathMore"
    end
    when parent=="System.Text.StringBuilder" & short=="AppendJoin" then do; home="Alchemy.StringMore"; mine="class System.Text.StringBuilder"; end      /* dev26 */
    otherwise return .nil
  end
  self~guest
  if types\==.nil then do t over types; all~append(t); end
  want=.array~new; if mine\=="" then want~append(mine)
  do t over o~paramTypes
    if s\==.nil then t=t~changeStr("!!0","01"x)~changeStr("!0","!!0")~changeStr("01"x,"!!1")
    want~append(t)
  end
  c=p~classes[home]; asked=short"("want~toString("L",",")")"
  do m over c~methods
    if \cilSameOperator(short,m,o) then iterate
    fits=(m~shortSignature==asked)
    if \fits & spans then if m~shortSignature~left(short~length+1)==short"(" then fits=(cilPlainSignature(m~shortSignature)==cilPlainSignature(asked))
    if fits & m~generic=all~items then do
      if all~items=0 then do; if mine\=="" | spans then m~standIn=.true; return m; end
      made=self~method(m,c,all); made~standIn=.true
      return made
    end
  end
  return .nil

/* a static member of a number for a type parameter (dev32): by its name and its parameters, or .nil */
::method numberMember
  expose p
  use arg home,member,o,types
  self~guest
  s=.CilTypeNames~split(o~name~left(o~name~lastPos("::")-1)); want=.array~new
  do t over o~paramTypes; want~append(.CilTypeNames~put(t,s[2],types)); end
  c=p~classes[home]; asked=cilPlainSignature(member"("want~toString("L",",")")")
  do m over c~methods
    if m~shortSignature~left(member~length+1)\==member"(" then iterate
    if types\==.nil then do; if m~generic=types~items then return self~method(m,c,types); iterate; end
    if cilPlainSignature(m~shortSignature)==asked then return m
  end
  return .nil
/* a method of the second assembly that the chip itself calls, by its class and its short signature (dev26) */
::method helper
  expose p
  use arg home,signature
  self~guest
  do m over p~classes[home]~methods; if m~shortSignature==signature then return m; end
  call fault "INTERNAL_ERROR","guest.dll has no" home"::"signature
/* the same, generic: with these types (dev28) */
::method helperOf
  expose p
  use arg home,signature,types
  return self~method(self~helper(home,signature),p~classes[home],types)
::method run
  expose p specs
  use arg later=.false                         /* .true: the tokens of the second assembly */
  /* what the parts of the program name that are not generic themselves */
  do name over p~classes~allIndexes
    c=p~classes[name]
    if c~generic>0 | c~types\==.nil then iterate
    if c~parent\=="" then self~ensure(c~parent)
    do i over c~interfaces; self~ensure(i); end
    do f over c~fields; self~ensure(f~type); end
  end
  do token over p~types~allIndexes
    if (token//16777216>=4194304)\=later then iterate
    if p~types[token]~pos("!")=0 then self~ensure(p~types[token])
  end
  open=.set~new; do token over specs~allIndexes; open~put(specs[token][1]); end     /* these wait for types of their own */
  do token over p~outsideMethods~allIndexes
    if token%16777216\=10 | open~hasIndex(token) | (token//16777216>=4194304)\=later then iterate
    if p~outsideMethods[token]~name~pos("!")>0 then iterate
    m=self~member(token,.nil,.nil)
    if m~isA(.CilMethod) then do; p~methods[token]=m; p~outsideMethods~remove(token); end
  end
  do token over p~fields~allIndexes
    if token%16777216\=10 | (token//16777216>=4194304)\=later then iterate
    if p~fields[token]~pos("!")>0 then iterate
    f=self~field(token,.nil)
    if f\==.nil then p~fieldInfo[token]=f
  end
  do token over specs~allIndexes
    if (token//16777216>=4194304)\=later then iterate
    if specs[token][2]~toString("L",",")~pos("!")>0 then iterate
    if p~outsideMethods[specs[token][1]]\==.nil then if p~outsideMethods[specs[token][1]]~name~pos("!")>0 then iterate
    m=self~special(token,.nil,.nil)
    if m~isA(.CilMethod) then do; p~methods[token]=m; p~outsideMethods~remove(token); end
  end
  /* an enum inside a generic class, where the parts of the program that are not generic keep one: its integer */
  do m over p~methodList
    if m~generic>0 then iterate
    self~keptIn(m~argTypes); self~keptIn(m~localTypes)
    if m~returnType~pos("<")>0 then m~returnType=self~kept(m~returnType)
  end
  do f over p~fieldInfo~allItems
    if f~type~left(10)=="valuetype " then if f~type~pos("<")>0 then f~type=self~kept(f~type)
  end
  do name over p~classes~allIndexes
    if p~classes[name]~generic=0 & p~classes[name]~types==.nil then if p~classes[name]~later==.nil then self~implements(p~classes[name])
  end
::method keptIn
  use arg list
  do k=1 to list~items
    if list[k]~left(10)=="valuetype " then if list[k]~pos("<")>0 then list[k]=self~kept(list[k])
  end

/* The type of a place: an enum is kept as its integer, also behind [] and & */
::method kept
  expose p
  use arg type
  tail=""
  do while type~right(1)=="&" | type~right(2)=="[]"
    n=1; if type~right(1)=="]" then n=2
    tail=type~right(n)tail; type=type~left(type~length-n)
  end
  if type~left(10)=="valuetype " & type~right(1)==">" then do      /* an enum inside a generic class: no need to make it */
    t=p~classes[.CilTypeNames~split(type~substr(11))[1]]
    if t\==.nil then if t~enumType\=="" then return t~enumType||tail
    return type||tail
  end
  return p~storageOf(type)tail
::method place
  use arg type,ofClass=.nil,ofMethod=.nil
  return self~kept(.CilTypeNames~put(type,ofClass,ofMethod))
/* ---- a class with its types ---- */
::method ensure
  expose p
  use arg type
  name=.CilTypeNames~bare(type)
  if p~classes[name]\==.nil then return
  s=.CilTypeNames~split(name)
  if s==.nil then do; self~provides(name); return; end
  do a over s[2]; self~ensure(a); end
  t=self~templateOf(s)
  if t==.nil then return
  if p~classes[name]\==.nil then return       /* it was made while the second assembly was read */
  if t~generic\=s[2]~items then return
  self~count(name)
  c=.CilClass~new(name); p~classes[name]=c
  c~template=t; c~types=s[2]
  c~abstract=t~abstract; c~isInterface=t~isInterface; c~isValueType=t~isValueType; c~beforeFieldInit=t~beforeFieldInit
  c~hidden=t~hidden; c~enumType=t~enumType; c~enumNames=t~enumNames; c~enumFlags=t~enumFlags
  c~parent=.CilTypeNames~put(t~parent,s[2])
  if c~parent\=="" then self~ensure(c~parent)
  do i over t~interfaces
    i=.CilTypeNames~put(i,s[2]); self~ensure(i); c~interfaces~append(i)
  end
  do f over t~fields
    kind=self~place(f~type,s[2])
    new=.CilField~new(name,f~name,kind,f~static,self~token("f"))
    new~ofThread=f~ofThread
    c~fields~append(new); p~fieldInfo[new~token]=new; p~fields[new~token]=name"::"f~name
  end
  do m over t~methods
    if m~generic=0 then self~method(m,c,.nil)
  end
  self~implements(c)
/* A method for a class with types, for types of its own, or both.  c: the class, or .nil for a method of no class. */
::method method
  expose p made nextBase
  use arg m,c,types=.nil
  owner=""; ofClass=.nil
  if c\==.nil then do; owner=c~name; ofClass=c~types; end
  key=m~token"|"owner; if types\==.nil then key=key"|"types~toString("L",",")
  if made[key]\==.nil then return made[key]
  self~count(key)
  short=m~name; if m~owner\=="" then short=short~substr(m~owner~length+3)
  if types\==.nil then short=short"<"types~toString("L",",")">"
  name=short; if owner\=="" then name=owner"::"short
  new=.CilMethod~new(name); made[key]=new
  new~token=self~token("m"); new~owner=owner; new~codeSize=m~codeSize; new~maxStack=m~maxStack; new~initLocals=m~initLocals
  new~hasThis=m~hasThis; new~static=m~static; new~virtual=m~virtual; new~newSlot=m~newSlot; new~abstract=m~abstract; new~open=m~open; new~line=m~line
  new~template=m; new~types=types
  new~shift=m~shift
  new~argNames=m~argNames; new~localNames=m~localNames
  shown=.array~new
  do k=1 to m~argTypes~items
    if k=1 & m~hasThis then do
      if c~isValueType then new~argTypes~append("valuetype" owner"&")
      else new~argTypes~append("class" owner)
      iterate
    end
    t=self~place(m~argTypes[k],ofClass,types)
    new~argTypes~append(t); shown~append(t)
  end
  new~returnType=self~place(m~returnType,ofClass,types)
  new~shortSignature=short"("shown~toString("L",",")")"
  new~signature=name"("shown~toString("L",",")")"
  do t over m~localTypes; new~localTypes~append(self~place(t,ofClass,types)); end
  if m~codeSize>0 then do
    new~address=nextBase; nextBase=nextBase+(m~codeSize%16+2)*16
    p~symbols[name]=new~address; p~spaces[name]=""
    do e over m~clauses
      by=new~address-m~address
      type=.CilTypeNames~put(e~type,ofClass,types)
      if type\=="" then self~ensure(type)
      new~clauses~append(.CilClause~new(e~kind,e~tryStart+by,e~tryEnd+by,e~handlerStart+by,e~handlerEnd+by,type,e~filterStart+by*(e~kind=="filter")))
    end
    new~job=.array~of(ofClass,types)
  end
  p~methods[new~token]=new; p~methodList~append(new)
  if c\==.nil then do
    c~methods~append(new); c~ofTemplate[m~token]=new
  end
  return new
/* A virtual method with types of its own is called on an object of class name: the overrides that the classes on the way
   have of it are made with the same types, and so are the methods that implement it under another name. */
::method overridesOf
  expose p impls
  use arg name,m
  asked=m~template~shortSignature; types=m~types
  if m~owner\=="" then asked=.CilTypeNames~put(asked,p~classes[m~owner]~types)
  do while name\==""
    c=p~classes[name]
    if c==.nil then return
    from=c; if c~template\==.nil then from=c~template
    if c\==p~classes[m~owner] then do t over from~methods~copy
      if t~generic=0 | \t~virtual then iterate
      if .CilTypeNames~put(t~shortSignature,c~types)==asked then self~method(t,c,types)
    end
    if impls[from~name]\==.nil then do pair over impls[from~name]
      t=self~methodOf(pair[1])
      if t~generic\=types~items then iterate
      d=self~methodOf(pair[2])
      if d==.nil then d=self~member(pair[2],c~types,.nil,types)
      else if d~generic=types~items then d=self~method(d,p~classes[d~owner],types)
      if d==m then c~overrides[m~owner"::"m~shortSignature]=self~method(t,c,types)
    end
    name=c~parent
  end

/* ---- what a token stands for in a copy ---- */
::method member                            /* a MemberRef of a method -> a CilMethod, a CilOutsideMethod, or the token itself */
  expose p made
  use arg token,ofClass=.nil,ofMethod=.nil,types=.nil
  o=self~outsideOf(token)
  if o==.nil then return self~methodOf(token)
  at=o~name~lastPos("::"); parent=o~name~left(at-1); short=o~name~substr(at+2)
  s=.CilTypeNames~split(.CilTypeNames~bare(parent))
  name=.CilTypeNames~bare(.CilTypeNames~put(parent,ofClass,ofMethod)); t=.nil
  if s\==.nil then t=self~templateOf(.CilTypeNames~split(name))
  else do                                      /* a class of the second assembly that is not generic: Enumerable */
    /* an event is made with Interlocked.CompareExchange<T>, which the surroundings have: no second assembly for that alone (dev28) */
    if name\=="System.Threading.Interlocked" | short\=="CompareExchange" | types==.nil then self~provides(name)
    t=p~classes[name]
  end
  if t==.nil then do
    m=self~standIn(o,name,short,types)
    if m\==.nil then return m
  end
  if name=="System.Nullable" & short=="GetUnderlyingType" then return token      /* CilTypes has it (dev25) */
  if s==.nil & t\==.nil then do
    signature=short"("o~paramTypes~toString("L",",")")"
    do m over t~methods
      if (m~generic>0)\=(types\==.nil) then iterate
      if \cilSameOperator(short,m,o) then iterate
      if m~shortSignature\==signature then if cilPlainSignature(m~shortSignature)\==cilPlainSignature(signature) then iterate
      if types==.nil then return m
      if m~generic=types~items then return self~method(m,t,types)
    end
    return token                               /* the surroundings refuse it, when it is called (dev26) */
  end
  if s\==.nil then if t\==.nil then do
    self~ensure(name)
    c=p~classes[name]
    if c==.nil then return token
    signature=short"("o~paramTypes~toString("L",",")")"; found=.nil; near=.nil; hits=0
    do m over c~template~methods
      if (m~generic>0)\=(types\==.nil) then iterate
      if \cilSameOperator(short,m,o) then iterate
      if m~shortSignature==signature then found=m
      parse value m~shortSignature with its "("
      if found==.nil then if its==short then if cilPlainSignature(m~shortSignature)==cilPlainSignature(signature) then found=m
      if its==short & m~argTypes~items-m~hasThis=o~paramTypes~items then do; near=m; hits=hits+1; end
    end
    if found==.nil & hits=1 then found=near        /* an enum of the base library is written in two ways */
    if found==.nil then return token           /* refused when it is called (dev26) */
    if types\==.nil then return self~method(found,c,types)
    return c~ofTemplate[found~token]
  end
  name=.CilTypeNames~put(o~name,ofClass,ofMethod)
  if types==.nil & name==o~name then return token
  key=name"|"token; if types\==.nil then key=key"|"types~toString("L",",")
  if made[key]\==.nil then return made[key]
  self~ensure(.CilTypeNames~put(parent,ofClass,ofMethod))
  new=.CilOutsideMethod~new(name,o~instance,o~returnType,o~paramTypes,name)
  if types\==.nil then do; new~methodTypes=types; do t over types; self~ensure(t); end; end
  new~token=self~token("o"); p~outsideMethods[new~token]=new
  made[key]=new
  return new
::method special                           /* a MethodSpec -> the same */
  expose p specs
  use arg token,ofClass=.nil,ofMethod=.nil
  types=.array~new
  do t over self~specOf(token)[2]; t=.CilTypeNames~put(t,ofClass,ofMethod); self~ensure(t); types~append(t); end
  base=specs[token][1]
  if base%16777216=6 then do
    m=self~methodOf(base); c=.nil
    if m~owner\=="" then c=p~classes[m~owner]
    return self~method(m,c,types)
  end
  return self~member(base,ofClass,ofMethod,types)
::method field                             /* a MemberRef of a field of a generic class of the program -> the CilField, or .nil */
  expose p
  use arg token,ofClass,ofMethod=.nil
  text=p~fields[token]; at=text~lastPos("::")
  name=.CilTypeNames~bare(.CilTypeNames~put(text~left(at-1),ofClass,ofMethod))
  s=.CilTypeNames~split(name)
  if s==.nil then return .nil
  if self~templateOf(s)==.nil then return .nil
  self~ensure(name)
  do f over p~classes[name]~fields; if f~name==text~substr(at+2) then return f; end
  return .nil
/* ---- what the second assembly names, read when it is named (dev30) ---- */
::constant OFFSET 4194304
::method rowOf private                     /* the row of a token of the second assembly; 0 for one of the program, or one that was made */
  expose image
  use arg token,table
  row=token//16777216-self~OFFSET
  if row<1 | \var("image") then return 0
  if row>image~rows(table) then return 0
  return row
::method methodOf
  expose p image
  use arg token
  m=p~methods[token]
  if m==.nil then if token%16777216=6 then if self~rowOf(token,"06")>0 then do
    c=image~classOfRow(self~rowOf(token,"06"))
    if c\==.nil then do; c~methods; m=p~methods[token]; end
  end
  return m
::method outsideOf
  expose p image seen
  use arg token
  if token%16777216=10 then if self~rowOf(token,"0A")>0 then do
    if \var("seen") then seen=.set~new
    if \seen~hasIndex(token) then do; seen~put(token); image~oneMember(p,token//16777216-self~OFFSET); end
  end
  return p~outsideMethods[token]
::method typeBehind
  expose p image
  use arg token
  if p~types[token]==.nil then if self~rowOf(token,"1B")>0 then do
    image~oneType(p,token//16777216-self~OFFSET)
    if p~types[token]~pos("!")=0 then self~ensure(p~types[token])
  end
  return p~types[token]
::method specOf
  expose p image specs
  use arg token
  if specs[token]==.nil then if self~rowOf(token,"2B")>0 then do
    parse value image~cell("2B",token//16777216-self~OFFSET,"Method") with table row
    if table=="0A" then self~outsideOf(167772160+self~OFFSET+row)
    image~oneSpec(p,token//16777216-self~OFFSET,specs)
  end
  return specs[token]
/* The methods of a class of the second assembly that is not generic are there: what "run" does for those of the program. */
::method arrived
  use arg c
  do m over c~methods
    if m~generic>0 then iterate
    self~keptIn(m~argTypes); self~keptIn(m~localTypes)
    if m~returnType~pos("<")>0 then m~returnType=self~kept(m~returnType)
  end
  self~implements(c)
::method standsFor
  expose p specs made
  use arg token,ofClass=.nil,ofMethod=.nil
  table=token%16777216
  if table=10 then self~outsideOf(token); else if table=6 then self~methodOf(token)
  select
    when table=43 then return self~numberOf(self~special(token,ofClass,ofMethod))
    when table=27 then do
      self~typeBehind(token)
      type=.CilTypeNames~put(p~types[token],ofClass,ofMethod)
      if type==p~types[token] then return token
      named=.CilTypeNames~put(p~declaredTypes[token],ofClass,ofMethod)
      if made["T|"named]\==.nil then return made["T|"named]
      self~ensure(type)
      new=self~token("t")
      p~types[new]=type; p~declaredTypes[new]=named
      made["T|"named]=new
      return new
    end
    when table=10 & p~fields[token]\==.nil then do
      f=self~field(token,ofClass,ofMethod)
      if f\==.nil then return f~token
      name=.CilTypeNames~put(p~fields[token],ofClass,ofMethod)
      if name==p~fields[token] then return token
      if made["F|"name]\==.nil then return made["F|"name]
      new=self~token("f"); p~fields[new]=name; made["F|"name]=new
      return new
    end
    when table=10 then return self~numberOf(self~member(token,ofClass,ofMethod))
    otherwise return token
  end
::method numberOf
  use arg x
  if x~isA(.String) then return x
  return x~token
/* The instructions of a copy: the same, with the tokens that differ put in.  Partition III: what follows each opcode.
   It is done when the method is entered for the first time, as the runtime compiles it then: what the method names in
   turn is made then too, and a program whose types would have no end has as many as it uses. */
::method body
  expose p
  use arg new
  m=new~template; job=new~job; new~job=.nil
  if m==.nil then m=new                        /* a method of the second assembly that is not generic */
  if m~code\==.nil then code=m~code
  else do; do s over p~segments; if s~base=m~address then leave; end; code=s~data~left(m~codeSize); end
  shift=m~shift;; out=.mutableBuffer~new(code)
  at=1
  do while at<=m~codeSize
    op=c2d(code~substr(at,1)); token=.false; n=0
    if op=254 then do                          /* FE: two bytes */
      at=at+1; op=c2d(code~substr(at,1))
      select
        when op=6 | op=7 | op=21 | op=22 | op=28 then do; n=4; token=.true; end
        when op>=9 & op<=14 then n=2
        when op=18 | op=25 then n=1
        otherwise nop
      end
    end
    else select
      when wordpos(op,"39 40 111 112 113 115 116 117 121 123 124 125 126 127 128 129 140 141 143 163 164 165 194 198 208")>0 then do; n=4; token=.true; end
      when op=114 & shift>0 then do; n=4; token=.true; end
      when op>=14 & op<=19 | op=31 | op>=43 & op<=55 | op=222 then n=1
      when op=32 | op=34 | op=41 | op=114 | op>=56 & op<=68 | op=221 then n=4
      when op=33 | op=35 then n=8
      when op=69 then n=4+4*c2d(code~substr(at+1,4)~reverse)      /* switch */
      otherwise nop
    end
    if token then do
      old=c2d(code~substr(at+1,4)~reverse)+shift
      is=self~standsFor(old,job[1],job[2])
      if is\=old | shift>0 then out~replaceAt(d2c(is,4)~reverse,at+1,4)
    end
    at=at+1+n
  end
  new~code=out~string

/* ---- II.22.27 MethodImpl: a method that implements a method of an interface under another name ---- */
::method implements
  expose p impls
  use arg c
  from=c~name; if c~template\==.nil then from=c~template~name
  if impls[from]==.nil then return
  do pair over impls[from]
    m=self~methodOf(pair[1])
    if m~generic>0 then iterate                /* made when it is called: overridesOf */
    if c~template\==.nil then m=c~ofTemplate[pair[1]]
    if m==.nil then iterate
    d=self~methodOf(pair[2])
    if d==.nil then do
      d=self~member(pair[2],c~types,.nil)
      if d~isA(.String) then d=self~outsideOf(pair[2])
    end
    if d~isA(.CilMethod) then key=d~owner"::"d~shortSignature
    else do; a=p~asked(d); key=a[1]"::"a[2]; end
    c~overrides[key]=m
  end
/* a signature with every enum of the base library as the integer it is kept as: they are written in two ways (dev26) */
/* A conversion may be there more than once with the same parameters: only what it gives tells them apart (II.15.3, dev33) */
::routine cilSameOperator
  use arg short,m,o
  if short\=="op_Implicit" & short\=="op_Explicit" & short\=="op_CheckedExplicit" then return .true
  return m~returnType==o~returnType | cilPlainSignature(m~returnType)==cilPlainSignature(o~returnType)
::routine cilPlainSignature
  use arg s
  out=""
  do while s~pos("valuetype ")>0
    parse var s before "valuetype " s
    n=verify(s,",)&[]","M"); if n=0 then n=s~length+1
    name=s~left(n-1); s=s~substr(n)
    if cilBaseEnum(name)\==.nil then out=out||before"int32"; else out=out||before"valuetype" name
  end
  return out||s
