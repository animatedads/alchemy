/* midway.rex ELF - run a linked program; on the way freeze it eight times.  Each frozen machine is thawed, must
 * freeze to the same bytes again, and must end in the same state as the one that was never frozen.
 * Prints the output, the exit code and one line about the freezes.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg file
s=.stream~new(file); s~open("read"); b=s~charin(1,s~chars); s~close
p=.AsmElf~read(b); m=.AsmMachines~machineFor(.AsmMachines~newCpu(p~chip),p); st=.AsmState~new
how=m~run(300000); n=m~steps; end_=st~freeze(m)~encoded; wrong=0
m=.AsmMachines~machineFor(.AsmMachines~newCpu(p~chip),.AsmElf~read(b))
do i=1 to 8
  do while m~steps<n*i%9; m~step; end
  t=st~freeze(m)~encoded; twin=st~thaw(t)
  if st~freeze(twin)~encoded\==t then wrong=wrong+1
  twin~run(300000)
  if st~freeze(twin)~encoded\==end_ then wrong=wrong+1
end
call charout ,m~run(300000)~left(0)m~environment~output
if how=="REFUSED" then say m~fault~string
say "exit" m~environment~exitCode
say how "after" n "instructions; 8 freezes on the way," wrong "wrong"
exit wrong>0
::requires "AsmElf.cls"
::requires "AsmState.cls"
