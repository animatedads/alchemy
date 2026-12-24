/* Interactive deterministic replay console. Run from the package root. */
use strict arg filename
f=.stream~new(filename)
if f~open("READ")\="READY:" then do
  say "Cannot open" filename
  exit 2
end
source=f~charin(1,f~chars); f~close
e=.CEngine~new
d=.CDebugSession~new(source,e)
say "Rexxmas C debugger (replay)"
say "s step | r [N] rewind | g N go to boundary | c finish | v state | calls"
say "dummy NAME ARITY VALUE [VALUE ...] | fault N (0 clears) | q quit"
say "audit [address fragment] | who EVENT | leaks | allocations"
say "allocfail NAME ORDINAL | allocclear"
do forever
  call charout , "cdbg> "
  if lines()=0 then leave
  parse pull cmd rest
  cmd=translate(cmd); rest=strip(rest)
  select
    when cmd="Q" then leave
    when cmd="S" then call report d,d~step
    when cmd="R" then do
      boundary=max(1,d~position-1)
      if rest\="" then boundary=rest
      if \datatype(boundary,"W") then say "integer boundary required"
      else call report d,d~rewind(boundary)
    end
    when cmd="G" then do
      if \datatype(rest,"W") then say "integer boundary required"
      else if rest<1 then say "positive boundary required"
      else call report d,d~runTo(rest)
    end
    when cmd="C" then call report d,d~finish
    when cmd="V" then do
      if d~position=0 then say "No execution yet"
      else say e~snapshot
    end
    when cmd="CALLS" then do
      if d~position=0 then say "No execution yet"
      else do entry over e~calls
        say entry[1] "#" entry[2] "step" entry[3] "result" entry[5]
      end
    end
    when cmd="AUDIT" then do
      if d~position=0 then say "No execution yet"
      else do
        evs=e~auditEvents
        start=max(1,evs~items-19)
        if rest\="" then start=1
        do i=start to evs~items
          ev=evs[i]
          if rest="" | pos(rest,ev[4])>0 then call showEvent ev
        end
      end
    end
    when cmd="WHO" then do
      if d~position=0 then say "No execution yet"
      else if \datatype(rest,"W") then say "integer event ID required"
      else if rest<1 | rest>e~auditEvents~items then say "No such event"
      else call showEvent e~auditEvents[rest]
    end
    when cmd="LEAKS" then do
      if d~position=0 then say "No execution yet"
      else do
        do leak over e~heapLeaks
          say leak[1] leak[2] "bytes, allocation event" leak[3]
        end
        say e~heapLeaks~items "leaks at normal completion"
      end
    end
    when cmd="ALLOCATIONS" then do
      if d~position=0 then say "No execution yet"
      else do entry over e~allocationCalls
        say entry[1] "#" entry[2] "step" entry[3] "size" entry[4] entry[5]
      end
    end
    when cmd="ALLOCFAIL" then do
      parse var rest name ordinal
      if wordpos(name,"malloc calloc realloc")==0 | \datatype(ordinal,"W") then say "allocfail NAME ORDINAL"
      else if ordinal<1 then say "positive ordinal required"
      else e~injectAllocationFailure(name,ordinal)
    end
    when cmd="ALLOCCLEAR" then e~clearAllocationFailures
    when cmd="FAULT" then do
      if \datatype(rest,"W") then say "integer boundary required"
      else e~injectFaultAt(rest)
    end
    when cmd="DUMMY" then do
      parse var rest name arity values
      if \datatype(arity,"W") | words(values)=0 then say "dummy NAME ARITY VALUE [VALUE ...]"
      else do
        seq=.array~new
        do i=1 to words(values)
          seq~append(word(values,i))
        end
        e~registerDummy(name,arity,seq)
      end
    end
    otherwise say "Unknown command"
  end
end
exit 0
::routine report
  use strict arg d,status
  say status "step" d~position d~result
  if status="PAUSE" then say d~engine~snapshot
::routine showEvent
  use strict arg ev
  say ev[1] "step" ev[2] ev[3] ev[4] ev[5] "line" ev[6] "["||ev[7]||"] -> ["||ev[8]||"] previous" ev[9]
::requires "src/CInterpreter.cls"
