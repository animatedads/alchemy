/* CilThreads.cls - oorexx_asm_machine_dotnet v0.1-dev28
 *
 * Threads and time.  The threads of the program take turns: one runs until it waits, then the next that can go on does.
 * What a program waits for is built on that in C# (guest/Tasks.cs, guest/Threads.cs), with the members of Alchemy.Kernel
 * that are here: Block, Wake, Spawn, Foreground, Here, Clock, Ask.  Monitor (lock) is here itself.
 *
 * Who is next: the threads that can go on, in the order in which they became able to.  When there is none, time passes: the
 * thread whose time comes first goes on, and the clock of the machine (CilDateTime.cls) is set to that time.  So nothing
 * waits in fact, Task.Delay(60000) is over at once, and a run can be repeated.  On .NET threads run at the same time and
 * the order is not laid down; this one is an order that can happen there.  A loop that only asks whether something has
 * happened lets the others go on at each fiftieth question (Ask).
 *
 * State, all on the tape, in the CPU: TH.NOW the thread that runs (1: the one that began); TH.COUNT; TH.n the registers of
 * a thread that does not run, a Directory; TH.READY an array of (thread, value it gets); TH.WAIT an array of CilWait;
 * TH.FORE the threads that the process waits for at its end; TH.ASKED; LOCK.n the lock of object n: (thread, how often).
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 */
::requires "CilCore.cls"
::requires "CilDateTime.cls"
::options digits 20

/* A thread that waits.  It is never changed. */
::class CilWait public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2027-01-01"
::attribute thread get
::attribute key get
::attribute due get                        /* ticks of the clock; "" for no end */
::attribute yes get                        /* what it gets when it is woken, a CilValue or .nil for nothing */
::attribute no get                         /* and when its time is over */
::attribute times get                      /* for a lock: how often it is held then */
::attribute place get                      /* for a lock: where 1 is written then, or .nil */
::method init
  expose thread key due yes no times place
  use arg thread,key,due="",yes=.nil,no=.nil,times=1,place=.nil

::class CilThreads public
::constant module_version "0.1-dev28"
::constant module_lastChanged "2027-01-01"
::constant KEYS "FRAME ES SP PC PREFIX CONSTRAINED PENDING DCALL FIN HANDLING SEARCH UNWIND"      /* what each thread has for itself */
::constant CALLS "Block Wake Spawn Foreground Here Clock Ask Refuse"
::constant ENTERED "another thread goes on"
::method init
  expose cpu
  use arg cpu
::method now
  expose cpu
  n=cpu~at("TH.NOW"); if n==.nil then return 1
  return n
::method list private
  expose cpu
  use arg key
  a=cpu~at(key); if a==.nil then return .array~new
  return a~copy
::method clock private                     /* the clock, read without moving it on */
  expose cpu
  env=cpu~environment
  if env~at("CLOCK")==.nil then .CilDates~new(env)~now
  return env~at("CLOCK")
::method bool private
  use arg v
  return .CilValue~new("I4",v=1)

/* ---- who runs ---- */
::method keep private                      /* the registers of the thread that runs are put away */
  expose cpu
  d=.directory~new
  do k over self~KEYS~makeArray(" "); v=cpu~at(k); if v\==.nil then d[k]=v; end
  cpu~set("TH."self~now,d)
::method go private                        /* thread n goes on, with this value on its stack */
  expose cpu
  use arg n,value
  d=cpu~at("TH."n); cpu~set("TH."n,.nil)
  do k over self~KEYS~makeArray(" ")
    v=.nil; if d~hasIndex(k) then v=d[k]
    if cpu~at(k)\==v then cpu~set(k,v)
  end
  cpu~set("TH.NOW",n); if cpu~at("TH.ASKED")\==.nil then cpu~set("TH.ASKED",.nil)
  if value\==.nil then cpu~push(value)
::method next                              /* the thread that ran waits, or is over: another one goes on */
  expose cpu
  ready=self~list("TH.READY")
  if ready~items>0 then do
    r=ready[1]; cpu~set("TH.READY",ready~section(2))
    self~go(r[1],r[2]); return
  end
  waits=self~list("TH.WAIT"); best=0
  do k=1 to waits~items
    if waits[k]~due=="" then iterate
    if best=0 then best=k; else if waits[k]~due<waits[best]~due then best=k
  end
  if best=0 then call fault "NOT_MODELLED","the program waits for something that no thread of it will do","On .NET it stands still for ever: a deadlock, or a task that nothing completes."
  w=waits[best]; cpu~set("TH.WAIT",waits~section(1,best-1)~~appendAll(waits~section(best+1)))
  if w~due>self~clock then cpu~environment~set("CLOCK",w~due)
  if w~key~left(1)=="W" then if \self~back(w,w~no) then do; self~next; return; end      /* Monitor.Wait: first it needs the lock again */
  self~go(w~thread,w~no)
::method wait private
  expose cpu
  use arg w
  self~keep
  cpu~set("TH.WAIT",self~list("TH.WAIT")~~append(w))
  self~next
  return self~ENTERED
::method waitFor                           /* until somebody wakes this key */
  use arg key
  return self~wait(.CilWait~new(self~now,key))
::method due private
  use arg ticks
  if ticks<0 then return ""
  return self~clock+ticks
::method wake                              /* -> how many were woken */
  expose cpu
  use arg key,all
  waits=self~list("TH.WAIT"); ready=self~list("TH.READY"); left=.array~new; n=0
  do w over waits
    if w~key\==key | (n>0 & \all) then do; left~append(w); iterate; end
    n=n+1; ready~append(.array~of(w~thread,w~yes))
  end
  if n>0 then do; cpu~set("TH.WAIT",left); cpu~set("TH.READY",ready); end
  return n
/* The first method of a thread has returned (op_ret).  -> .true: another thread runs now */
::method over
  expose cpu
  if self~now\=1 then do; self~next; return .true; end
  f=cpu~at("TH.FORE"); if f==.nil then return .false
  if f~items=0 then return .false
  self~wait(.CilWait~new(1,"MAIN"))          /* the process ends when the last thread is over that is not in the background */
  return .true

/* ---- what the second assembly calls ---- */
::method kernel
  expose cpu
  use arg m,args
  parse value m~name with "::" member
  select case member
    when "Block" then return self~wait(.CilWait~new(self~now,"O"args[1]~v,self~due(args[2]~v),self~bool(1),self~bool(0)))
    when "Wake" then return .CilValue~new("I4",self~wake("O"args[1]~v,args[2]~v=1))
    when "Here" then return .CilValue~new("I4",self~now)
    when "Clock" then return .CilValue~new("I8",self~clock)
    when "Spawn" then return self~spawn(args[1])
    when "Foreground" then do
      f=cpu~at("TH.FORE"); if f==.nil then f=.directory~new; f=f~copy
      if args[2]~v=1 then f[args[1]~v]=1; else f~remove(args[1]~v)
      cpu~set("TH.FORE",f)
      if f~items=0 then if self~wake("MAIN",.true)>0 then do      /* the process ends: no other thread comes before that */
        ready=self~list("TH.READY"); last=ready~items
        cpu~set("TH.READY",ready~section(last,1)~~appendAll(ready~section(1,last-1)))
      end
      return .CilValue~new("I4",0)
    end
    when "Ask" then do
      n=cpu~at("TH.ASKED"); if n==.nil then n=0
      if n<50 then do; cpu~set("TH.ASKED",n+1); return .CilValue~new("I4",0); end
      return self~wait(.CilWait~new(self~now,"ASK",self~due(10000),,.CilValue~new("I4",0)))
    end
    when "Refuse" then call fault "NOT_MODELLED",self~text(args[1]),self~text(args[2])
    otherwise call fault "INTERNAL_ERROR","no" member "in CilThreads"
  end
::method text private
  expose cpu
  use arg v
  return cpu~heap~object(v~v)~text
::method spawn private
  expose cpu
  use arg thread
  m=cpu~program~generics~helper("System.Threading.Thread","Begin(class System.Threading.Thread)")
  cpu~prepare(m)
  n=cpu~at("TH.COUNT"); if n==.nil then n=1
  n=n+1; cpu~set("TH.COUNT",n)
  serial=cpu~at("SERIAL")+1; cpu~set("SERIAL",serial); cpu~set("LIVE."serial,1); cpu~set("A."serial".0",thread)
  cpu~enterLocals(m,serial)
  d=.directory~new; d["FRAME"]=.CilFrame~new(.nil,m,serial,0,.nil,0); d["SP"]=0; d["PC"]=m~address
  cpu~set("TH."n,d)
  cpu~set("TH.READY",self~list("TH.READY")~~append(.array~of(n,.nil)))
  return .CilValue~new("I4",n)

/* ---- Monitor ----  -> a CilValue, .nil, or ENTERED */
::method monitor
  expose cpu
  use arg o,args
  parse value o~name with "::" member
  kinds=o~paramTypes; n=args[1]~v
  text="Value cannot be null. (Parameter 'obj')"; runtime=cpu~program~runtime
  if runtime<11 then if member=="Enter" | member=="Exit" then text="Value cannot be null."
  if n=0 then cpu~throw("System.ArgumentNullException","Monitor."member "of null",text)
  ticks=-1; place=.nil
  do k=2 to args~items
    select case kinds[k]
      when "bool&" then do
        place=cpu~placeOfPointer(args[k])
        if cpu~placeGet(place)~v\=0 then cpu~throw("System.ArgumentException","Monitor."member,"Argument must be initialized to false (Parameter 'lockTaken')")
      end
      when "int32" then ticks=args[k]~v
      when "valuetype System.TimeSpan" then ticks=.CilDates~new(cpu~environment)~ticksOf(o,args[k])%10000
      otherwise cpu~environment~refuse(o)
    end
  end
  if ticks<-1 then do
    text="millisecondsTimeout ('"ticks"') must be greater than or equal to '-1'. (Parameter 'millisecondsTimeout')"||"0A"x"Actual value was" ticks"."
    if member\=="Wait" then if runtime<10 then text="Specified argument was out of the range of valid values."
    else if runtime<11 then text=" ('"ticks"') must be greater than or equal to '-1'."||"0A"x"Actual value was" ticks"."
    cpu~throw("System.ArgumentOutOfRangeException","Monitor."member,text)
  end
  if ticks>0 then ticks=ticks*10000
  lock=cpu~heap~at("LOCK."n); me=self~now
  mine=(lock\==.nil); if mine then mine=(lock[1]=me)
  if wordpos(member,"Exit Wait Pulse PulseAll")>0 & \mine then do
    text="Object synchronization method was called from an unsynchronized block of code."
    if runtime>=11 & member=="Exit" then text="The calling thread does not hold the lock."
    cpu~throw("System.Threading.SynchronizationLockException","Monitor."member "without the lock",text)
  end
  select case member
    when "IsEntered" then return self~bool(mine)
    when "Enter","TryEnter" then do
      try=(member=="TryEnter"); yes=.nil; no=.nil
      if try & place==.nil then do; yes=self~bool(1); no=self~bool(0); end
      if try & args~items-(place\==.nil)=1 then ticks=0
      if lock==.nil | mine then do
        times=1; if mine then times=lock[2]+1
        cpu~heap~set("LOCK."n,.array~of(me,times))
        if place\==.nil then place~put(self~bool(1))
        return yes
      end
      if ticks=0 then return no
      return self~wait(.CilWait~new(me,"L"n,self~due(ticks),yes,no,1,place))
    end
    when "Exit" then do
      if lock[2]>1 then cpu~heap~set("LOCK."n,.array~of(me,lock[2]-1))
      else self~free(n)
    end
    when "Wait" then do
      self~free(n)
      return self~wait(.CilWait~new(me,"W"n,self~due(ticks),self~bool(1),self~bool(0),lock[2]))
    end
    when "Pulse","PulseAll" then do
      waits=self~list("TH.WAIT"); left=.array~new; k=0
      do w over waits
        if w~key=="W"n then if k=0 | member=="PulseAll" then do      /* it waits for the lock now */
          k=k+1; left~append(.CilWait~new(w~thread,"L"n,"",w~yes,w~no,w~times)); iterate
        end
        left~append(w)
      end
      if k>0 then cpu~set("TH.WAIT",left)
    end
    otherwise cpu~environment~refuse(o)
  end
  return .nil
::method free private                      /* the lock is given up: the first that waits for it has it */
  expose cpu
  use arg n
  waits=self~list("TH.WAIT")
  do k=1 to waits~items
    w=waits[k]; if w~key\=="L"n then iterate
    cpu~set("TH.WAIT",waits~section(1,k-1)~~appendAll(waits~section(k+1)))
    self~has(w,w~yes); return
  end
  cpu~heap~set("LOCK."n,.nil)
::method has private
  expose cpu
  use arg w,value
  cpu~heap~set("LOCK."w~key~substr(2),.array~of(w~thread,w~times))
  if w~place\==.nil then w~place~put(self~bool(1))
  cpu~set("TH.READY",self~list("TH.READY")~~append(.array~of(w~thread,value)))
::method back private                      /* the time of a Monitor.Wait is over.  -> .true: it has the lock again */
  expose cpu
  use arg w,value
  n=w~key~substr(2)
  if cpu~heap~at("LOCK."n)==.nil then do; cpu~heap~set("LOCK."n,.array~of(w~thread,w~times)); return .true; end
  cpu~set("TH.WAIT",self~list("TH.WAIT")~~append(.CilWait~new(w~thread,"L"n,"",value,,w~times)))
  return .false
