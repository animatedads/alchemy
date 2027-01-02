/* test_threads.rex - threads, time, Task, cancellation, locks and the concurrent collections (dev28).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The .expected files are what .NET 8.0.34 printed; .net10 and .net11 where a later runtime has another text. */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
dir=here"assemblies/"
do one over .array~of("88 8 expected Task, Delay, WhenAny, cancellation, TaskCompletionSource, ContinueWith, ValueTask, async streams","88r 11 expected the same from the optimising compiler",,
  "89 9 expected Thread, lock, events, semaphores, Monitor, concurrent collections, Parallel, ThreadLocal",,
  "90 8 expected 190 calls at the edge: what they check and what they say","90 10 net10 the same as .NET 10","90 11 net11 the same as .NET 11",,
  "97 9 expected what a thread was in the middle of when another one went on",,
  "92 10 expected concurrent collections at the edge, ReaderWriterLockSlim, events, [ThreadStatic], async void, awaiters of the program","92r 8 expected the same from the optimising compiler")
  parse var one n as file what
  r=.DotNetMachines~runProgram(fileText(dir"csharp"n".dll"),.array~new,"",20000000,"",as)
  call ok "csharp"n".dll:" what, r["status"]=="RETURNED" & r["output"]==fileText(dir"csharp"n~strip("T","r")"."file)
end
/* the way a program ends, as .NET 8.0.34 had it: the word, the status, the exit code, the output, the error */
bytes=fileText(dir"csharp96.dll")
do one over .array~of("thread REFUSED . begin/ InvalidOperationException: thread dies","void REFUSED . begin/ FormatException: out of async void","pool REFUSED . begin/ ArgumentException: pool",,
  "task RETURNED 3 begin/end/ .","exit EXITED 7 begin/exits/ .","back RETURNED 3 begin/end/ .","fore RETURNED 3 begin/end/fore_2/fore_1/fore_0/ .")
  parse var one word status code out error
  r=.DotNetMachines~runProgram(bytes,.array~of(word),"",20000000)
  out=out~changeStr("begin","begin_"word)~translate("200A"x,"_/")
  right=(r["status"]==status & r["output"]==out)
  if code\=="." then right=(right & r["exitCode"]=code)
  if error\=="." then right=(right & r["stderr"]~pos("Unhandled exception. System."error)=1)
  call ok "a program that ends by" word, right
end
do word over .array~of("dead","never")          /* .NET stands still; here it is said */
  r=.DotNetMachines~runProgram(bytes,.array~of(word),"",20000000)
  call ok "a program that stands still:" word, r["status"]=="REFUSED" & r["fault"]~string~pos("waits for something that no thread of it will do")>0
end
/* threads are state: 41 steps back after every 97, and the clock goes back with them */
m=.DotNetMachines~load(dir"csharp92.dll")
do 200000
  s=m~sprint(97); if wordpos(s,"RETURNED REFUSED EXITED")>0 then leave
  do 41; m~back; end
end
call ok "csharp92.dll with 41 steps taken back after every 97 prints the same", s=="RETURNED" & m~environment~output==fileText(dir"csharp92.expected")
call ok "a run can be repeated: the clock is the same after it", again(bytes)==again(bytes)
say .passed "passed," .failed "failed"
exit .failed>0
::routine again
  use arg bytes
  m=.DotNetMachines~image(bytes,"",1000,"",.array~of("fore")); m~environment~clock="2027-01-01T09:00:00"
  do until wordpos(s,"RETURNED REFUSED EXITED")>0; s=m~sprint(1000); end
  return s m~environment~clock m~environment~output
::routine ok
  use arg what,right
  if right then do; .local~passed=.passed+1; return; end
  .local~failed=.failed+1; say "FAILED" what
::routine fileText
  use arg name
  s=.stream~new(name); if s~open("read")\="READY:" then return ""
  t=s~charin(1,s~chars); s~close
  return t
::requires "DotNetMachines.cls"
::options digits 30
