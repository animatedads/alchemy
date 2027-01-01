/* CilTasks.cls - oorexx_asm_machine_dotnet v0.1-dev22
 *
 * Task, await and async methods.  The C# compiler makes a state machine of an async method; what it calls of the base
 * library is here: the builders, the awaiters, Task itself.
 *
 * One program, one thread.  An async method runs until it awaits a task that is not complete; then it stands still, and
 * its caller goes on.  Nothing goes on by itself: only when the program waits (Wait, Result, GetResult, the end of an
 * async Main) do the things that are pending complete, the oldest first, and the methods that await them go on.  On .NET a
 * task of the database completes at a time that nobody can foretell; this order is one of those that can happen there,
 * and the usual one when a program does something between the start of a request and its await.
 *
 * State, all of it on the heap:  TK.n  for the task object n: a Directory status, yield, fault, next (what goes on when it
 * completes), of (for WhenAll the tasks it waits for), box (the state machine that stands still);  TK.READY  the state
 * machines that can go on;  TK.PENDING  the tasks of the outside that are under way.
 *
 * Measured on .NET 8, 9, 10 and 11 (tests/assemblies/csharp36.cs, csharp39.cs, csharp40.cs).  Task.Run, Task.Delay,
 * TaskCompletionSource, cancellation and ContinueWith are refused by name.
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::options digits 20

::class CilTasks public
::constant module_version "0.1-dev22"
::constant module_lastChanged "2026-12-31"
::constant ENTERED "a method of the program was entered"
::method init
  expose env cpu heap
  use arg env
  cpu=env~cpu; heap=cpu~heap
/* Is this method one of these? */
::method has class
  use arg name
  if name~left(23)=="System.Threading.Tasks." then return .true
  if name~left(39)=="System.Threading.CancellationToken::get" then return .true
  if name~left(56)=="System.Runtime.ExceptionServices.ExceptionDispatchInfo::" then return .true
  if name~left(32)\=="System.Runtime.CompilerServices." then return .false
  do part over .array~of("AsyncTaskMethodBuilder","AsyncVoidMethodBuilder","TaskAwaiter","ConfiguredTaskAwaitable","YieldAwaitable")
    if name~substr(33,part~length)==part then return .true
  end
  return .false

::method no
  use arg o,why="Modelled: async methods with await of Task and Task<T>, ConfigureAwait, Wait, Result, Status, the Is... properties, Exception, FromResult, FromException, CompletedTask, WhenAll, WaitAll, Yield; the Async methods of SqlClient."
  call fault "NOT_MODELLED","the method" o~signature "of another assembly",why

/* ---- a task ---- */
::method facts
  expose heap
  use arg n
  return heap~at("TK."n)
::method keep private
  expose heap
  use arg n,f
  heap~set("TK."n,f)
::method new                               /* type: "" or the T of Task<T>.  -> the number of a task that is not complete */
  expose heap
  use arg type
  name="System.Threading.Tasks.Task"; if type\=="" then name=name"`1<"type">"
  n=heap~newObject(name)
  f=.directory~new; f["status"]=1; f["result"]=.nil; f["fault"]=.nil; f["next"]=.array~new; f["of"]=.nil; f["box"]=.nil
  self~keep(n,f)
  return n
::method done                              /* -> the number of a task that is complete, with a result or a fault */
  use arg type,yield=.nil,fault=.nil
  n=self~new(type)
  self~complete(n,yield,fault)
  return n
::method complete                          /* what awaits it can go on, before all else that can */
  expose heap
  use arg n,yield=.nil,fault=.nil
  f=self~facts(n)~copy
  f["status"]=5; if fault\==.nil then f["status"]=7
  f["result"]=yield; f["fault"]=fault
  next=f["next"]; f["next"]=.array~new
  self~keep(n,f)
  ready=heap~at("TK.READY"); if ready==.nil then ready=.array~new
  new=.array~new
  do x over next
    if x~isA(.CilValue) then new~append(x)
    else self~look(x)                          /* a WhenAll */
  end
  later=heap~at("TK.READY"); if later==.nil then later=.array~new
  heap~set("TK.READY",new~~appendAll(later))
::method isDone
  use arg n
  return self~facts(n)["status"]>=5
::method look private                      /* a WhenAll: is everything it waits for complete? */
  expose heap
  use arg n
  f=self~facts(n)
  if f["status"]>=5 then return
  fault=.nil
  do k over f["of"]
    g=self~facts(k)
    if g["status"]<5 then return
    if fault==.nil then fault=g["fault"]
  end
  yield=.nil
  if fault==.nil then if f["element"]\==.nil then do
    a=heap~newArray(f["element"],f["of"]~items)
    do k=1 to f["of"]~items
      v=self~facts(f["of"][k])["result"]
      if v\==.nil then heap~setElement(a,k-1,v)
    end
    yield=.CilValue~new("O",a)
  end
  self~complete(n,yield,fault)
::method under                             /* a task of the outside is under way: what it will give is known, and is told later */
  expose heap
  use arg type,yield,fault
  n=self~new(type)
  list=heap~at("TK.PENDING"); if list==.nil then list=.array~new
  heap~set("TK.PENDING",list~copy~~append(.array~of(n,yield,fault)))
  return n
::method ref
  use arg n
  return .CilValue~new("O",n)

/* ---- waiting ----
   The task is not complete: one state machine goes on, and the instruction that waits is done again after it.
   -> .true: it is complete now, without a method of the program; .false: a method was entered. */
::method goOn private
  expose env cpu heap
  use arg i,o,args
  do forever
    ready=heap~at("TK.READY"); if ready==.nil then ready=.array~new
    if ready~items>0 then do
      box=ready[1]
      heap~set("TK.READY",ready~section(2))
      do a over args; cpu~push(a); end
      cpu~enterWith(i,self~moveNext(o,box),.array~of(box),i~address,.true)
      return .false
    end
    list=heap~at("TK.PENDING"); if list==.nil then list=.array~new
    if list~items=0 then call fault "NOT_MODELLED","the wait of" o~signature "for a task that nothing completes","On .NET this program stands still for ever."
    heap~set("TK.PENDING",list~section(2))
    self~complete(list[1][1],list[1][2],list[1][3])
    if self~settled(o,args) then return .true
  end
::method settled private                   /* is what this call waits for complete now? */
  use arg o,args
  do n over self~waitedFor(o,args)
    if \self~isDone(n) then return .false
  end
  return .true
::method waitedFor private
  expose heap
  use arg o,args
  if o~name=="System.Threading.Tasks.Task::WaitAll" then return self~numbers(o,args[1])
  if args[1]~kind=="O" then return .array~of(args[1]~v)
  return .array~of(self~structOf(args[1])~field("task"))
::method moveNext private                  /* the method of the program that a state machine runs */
  expose cpu heap
  use arg o,v
  m=cpu~ownMethod(v,"MoveNext()")
  if m==.nil then self~no(o,"A state machine without a MoveNext of its own is not modelled.")
  return m
::method numbers private                   /* an array of tasks -> their numbers */
  expose heap cpu
  use arg o,a
  if a~kind\=="O" then self~no(o)
  if a~v=0 then self~no(o,"A null list of tasks is not modelled.")
  if heap~object(a~v)~type~right(2)\=="[]" then self~no(o,"The tasks are given as an array here.")
  out=.array~new
  do k=0 to heap~object(a~v)~length-1
    v=heap~element(a~v,k)
    if v~v=0 then self~no(o,"A null task in a list is not modelled.")
    out~append(v~v)
  end
  return out

/* ---- structs of the base library behind a pointer ---- */
::method structOf private
  use arg v
  if v~kind=="S" then return v~v
  s=v~v~get
  if s==.nil then return .CilStruct~new(v~v~type~substr(11))
  return s~v
::method struct private
  use arg name,task
  f=.directory~new; f["task"]=task
  return .CilValue~new("S",.CilStruct~new(name,f))

/* The exception of a task that failed, as Wait, Result and Exception give it: wrapped, in a new wrap each time. */
::method wrapped
  expose heap cpu
  use arg n
  f=self~facts(n)
  faults=.array~of(f["fault"])
  if f["of"]\==.nil then do
    faults=.array~new
    do k over f["of"]; if self~facts(k)["fault"]\==.nil then faults~append(self~facts(k)["fault"]); end
  end
  text="One or more errors occurred."
  do x over faults; text=text "("cpu~exceptionMessage(x~v)")"; end
  e=heap~newObject("System.AggregateException")
  heap~setField(e,"System.Exception::_message",.CilValue~new("O",heap~newString(text)))
  heap~setField(e,"System.Exception::_inner",faults[1])
  return .CilValue~new("O",e)

/* ---- the calls ----  -> a CilValue, .nil for a method that returns nothing, or self~ENTERED */
::method serve
  expose env cpu heap
  use arg i,o,args
  parse value o~name with owner "::" member
  parse var owner base "<" rest
  given=""; if rest\=="" then given=rest~left(rest~length-1)          /* the T of a generic type */
  key=member"("o~paramTypes~toString("L",",")")"
  short=base~substr(base~lastPos(".")+1)
  select
    when short=="AsyncTaskMethodBuilder" | short=="AsyncTaskMethodBuilder`1" | short=="AsyncVoidMethodBuilder" then return self~builder(i,o,args,owner,member,given,short)
    when short=="Task" | short=="Task`1" then return self~task(i,o,args,member,key,given)
    when short=="ExceptionDispatchInfo" then do
      if key=="Capture(class System.Exception)" then do
        n=heap~newObject("System.Runtime.ExceptionServices.ExceptionDispatchInfo")
        heap~set("EDI."n,args[1])
        return self~ref(n)
      end
      if key\=="Throw()" then self~no(o)
      e=heap~at("EDI."args[1]~v)
      cpu~raise(e,cpu~exceptionMessage(e~v))
    end
    when short=="CancellationToken" then do
      if key\=="get_None()" then self~no(o,"Cancellation is not modelled.")
      return .CilValue~new("S",.CilStruct~new("System.Threading.CancellationToken"))
    end
    when short=="YieldAwaitable" & key=="GetAwaiter()" then return self~struct("System.Runtime.CompilerServices.YieldAwaitable/YieldAwaiter",self~under("",.nil,.nil))
    when member=="GetAwaiter" & key=="GetAwaiter()" then do             /* of ConfigureAwait */
      name=base"/ConfiguredTaskAwaiter"; if given\=="" then name=name"<"given">"
      return self~struct(name,self~structOf(args[1])~field("task"))
    end
    when short~right(7)=="Awaiter" | short=="TaskAwaiter`1" then return self~awaiter(i,o,args,key)
    otherwise self~no(o)
  end

::method awaiter private
  expose cpu
  use arg i,o,args,key
  n=self~structOf(args[1])~field("task")
  if n==.nil then self~no(o,"An awaiter of no task is not modelled.")
  if key=="get_IsCompleted()" then return .CilValue~new("I4",self~isDone(n))
  if key\=="GetResult()" then self~no(o)
  if \self~isDone(n) then if self~goOn(i,o,args)\==.true then return self~ENTERED
  return self~outcome(n)
::method outcome private                   /* the yield, or the exception itself is thrown */
  expose cpu
  use arg n
  f=self~facts(n)
  if f["fault"]\==.nil then cpu~raise(f["fault"],cpu~exceptionMessage(f["fault"]~v))
  return f["result"]

::method builder private
  expose env cpu heap
  use arg i,o,args,owner,member,given,short
  void=(short=="AsyncVoidMethodBuilder")
  if member=="Create" then return .CilValue~new("S",.CilStruct~new(owner))
  if member=="Start" then do                   /* the state machine runs where it stands, until it awaits */
    place=args[2]; v=place~v~get
    if v==.nil then self~no(o,"A state machine that is not there is not modelled.")
    this=place; if v~kind=="O" then this=v
    cpu~enterWith(i,self~moveNext(o,this),.array~of(this))
    return self~ENTERED
  end
  st=self~structOf(args[1]); n=st~field("task")
  select
    when member=="SetResult" then do
      yield=.nil; if args~items=2 then yield=args[2]
      if n==.nil then args[1]~v~put(.CilValue~new("S",st~with("task",self~done(given,yield))))
      else self~complete(n,yield)
    end
    when member=="SetException" then do
      if void then self~no(o,"An exception that leaves an async void method is not modelled.")
      if n==.nil then args[1]~v~put(.CilValue~new("S",st~with("task",self~done(given,.nil,args[2]))))
      else self~complete(n,.nil,args[2])
    end
    when member=="get_Task" then do
      if n==.nil then do
        n=self~new(given)
        args[1]~v~put(.CilValue~new("S",st~with("task",n)))
      end
      return self~ref(n)
    end
    when member=="SetStateMachine" then nop
    when member=="AwaitUnsafeOnCompleted" | member=="AwaitOnCompleted" then do
      /* The method stands still.  At its first await a state machine that is a struct moves to the heap, with the task
         already in its builder, so that the caller and the machine have the same one. */
      if n==.nil then do
        n=self~new(given)
        args[1]~v~put(.CilValue~new("S",st~with("task",n)))
      end
      f=self~facts(n)
      if f["box"]==.nil then do
        v=args[3]~v~get
        if v~kind=="O" then box=v
        else box=self~ref(heap~newBox("valuetype" v~v~typeName,v))
        f=f~copy; f["box"]=box
        self~keep(n,f)
      end
      awaited=self~structOf(args[2])~field("task")
      if awaited==.nil then self~no(o,"The await of something that is no Task is not modelled.")
      g=self~facts(awaited)~copy
      if g["status"]>=5 then self~no(o)
      g["next"]=g["next"]~copy~~append(f["box"])
      self~keep(awaited,g)
    end
    otherwise self~no(o)
  end
  return .nil

::method task private
  expose env cpu heap
  use arg i,o,args,member,key,given
  if \o~instance then do                        /* the static ones */
    type=o~methodTypes[1]; if type==.nil then type=""
    select
      when key=="get_CompletedTask()" then do
        n=heap~at("TK.COMPLETED")
        if n==.nil then do; n=self~done(""); heap~set("TK.COMPLETED",n); end
        return self~ref(n)
      end
      when member=="FromResult" then return self~ref(self~done(type,args[1]))
      when member=="FromException" then return self~ref(self~done(type,.nil,args[1]))
      when key=="Yield()" then return .CilValue~new("S",.CilStruct~new("System.Runtime.CompilerServices.YieldAwaitable"))
      when member=="WaitAll" & args~items=1 then do
        list=self~numbers(o,args[1])
        do n over list
          if \self~isDone(n) then do
            if self~goOn(i,o,args)\==.true then return self~ENTERED
            leave
          end
        end
        do n over list
          if self~facts(n)["fault"]\==.nil then self~no(o,"WaitAll of a task that failed is not modelled: await Task.WhenAll.")
        end
        return .nil
      end
      when member=="WhenAll" & args~items=1 then do
        list=self~numbers(o,args[1])
        yield=""; if type\=="" then yield=type"[]"
        n=self~new(yield)
        f=self~facts(n)~copy; f["of"]=list; if type\=="" then f["element"]=type
        self~keep(n,f)
        do k over list
          if self~isDone(k) then iterate
          g=self~facts(k)~copy; g["next"]=g["next"]~copy~~append(n)
          self~keep(k,g)
        end
        self~look(n)
        return self~ref(n)
      end
      otherwise self~no(o)
    end
  end
  n=args[1]~v; f=self~facts(n)
  if f==.nil then self~no(o)
  select
    when member=="GetAwaiter" then do
      name="System.Runtime.CompilerServices.TaskAwaiter"; if given\=="" then name=name"`1<"given">"
      return self~struct(name,n)
    end
    when key=="ConfigureAwait(bool)" then do
      name="System.Runtime.CompilerServices.ConfiguredTaskAwaitable"; if given\=="" then name=name"`1<"given">"
      return self~struct(name,n)
    end
    when key=="Wait()" | key=="get_Result()" then do
      if \self~isDone(n) then if self~goOn(i,o,args)\==.true then return self~ENTERED
      f=self~facts(n)
      if f["fault"]\==.nil then do
        e=self~wrapped(n)
        cpu~raise(e,cpu~exceptionMessage(e~v))
      end
      if key=="Wait()" then return .nil
      return f["result"]
    end
    when key=="get_Status()" then return .CilValue~new("I4",f["status"])
    when key=="get_IsCompleted()" then return .CilValue~new("I4",f["status"]>=5)
    when key=="get_IsFaulted()" then return .CilValue~new("I4",f["status"]=7)
    when key=="get_IsCanceled()" then return .CilValue~new("I4",0)
    when key=="get_IsCompletedSuccessfully()" then return .CilValue~new("I4",f["status"]=5)
    when key=="get_Exception()" then do
      if f["fault"]==.nil then return .CilValue~new("O",0)
      return self~wrapped(n)
    end
    when key=="Dispose()" then return .nil
    otherwise self~no(o)
  end
