s = 'sha256:' || copies('a',64)
m = 'sha256:' || copies('b',64)
w = .PortablePerceptionWork~new('storage:clip','g1',s,m,'POSE',100,200,'pose/1','source-pixels','track/1','threshold=0.5')
same = .PortablePerceptionWork~new('storage:clip','g1',s,m,'POSE',100,200,'pose/1','source-pixels','track/1','threshold=0.5')
other = .PortablePerceptionWork~new('storage:clip','g1',s,m,'POSE',100,200,'pose/1','source-pixels','track/1','threshold=0.6')
if w~identity \== same~identity then exit 1
if w~identity == other~identity then exit 2
if \ w~acceptsPTS(100) | \ w~acceptsPTS(199) | w~acceptsPTS(200) | w~acceptsPTS(99) then exit 3
c = .PerceptionCheckpoint~new(w,'job1',2,150,s)
if \ c~compatible(same,'job1',2,'track/1') then exit 4
if c~compatible(other,'job1',2,'track/1') then exit 5
if c~compatible(w,'job2',2,'track/1') then exit 6
if c~compatible(w,'job1',3,'track/1') then exit 7
if c~compatible(w,'job1',2,'track/2') then exit 8
if c~cursor \== 150 | c~stateDigest \== s then exit 9
terminal = .PerceptionCheckpoint~new(w,'job1',2,200,s)
if terminal~cursor \== 200 then exit 10
do scenario = 1 to 5
  if \ rejected(scenario,w,s,m) then exit 20
end
large = .PortablePerceptionWork~new('storage:clip','g1',s,m,'POSE','999999999999999990','999999999999999999','pose/1','source-pixels','track/1','none')
if \ large~acceptsPTS('999999999999999998') then exit 21
if large~acceptsPTS('999999999999999999') then exit 22
if large~acceptsPTS('099999999999999999') then exit 23
say 'Portable identity and checkpoint checks PASS'
::requires 'PerceptionWork.cls'
::requires 'PortablePerceptionWork.cls'
::requires 'PerceptionCheckpoint.cls'


::routine rejected
  use strict arg scenario,w,s,m
  signal on syntax name expected
  select
    when scenario == 1 then bad = .PerceptionCheckpoint~new(w,'job1',2,201,s)
    when scenario == 2 then bad = .PerceptionCheckpoint~new(w,'job1',0,150,s)
    when scenario == 3 then bad = .PerceptionCheckpoint~new(w,'job1',2,150,'bad')
    when scenario == 4 then bad = .PortablePerceptionWork~new('storage:/tmp/x','g1',s,m,'POSE',100,200,'a','c','s','o')
    when scenario == 5 then bad = .PortablePerceptionWork~new('storage:clip','g1',s,m,'POSE',100,200,'a','c','','o')
  end
  return .false
  expected:
  return .true
