s = 'sha256:' || copies('a',64)
m = 'sha256:' || copies('b',64)
w = .PerceptionWork~new('storage:clip','g1',s,m,'POSE',100,200)
if \ w~acceptsPTS(100) then exit 1
if \ w~acceptsPTS(199) then exit 2
if w~acceptsPTS(200) then exit 3
if w~acceptsPTS(99) then exit 4
if \ w~matches(s,m,'POSE') then exit 5
if w~matches(s,s,'POSE') then exit 6
if w~matches(s,m,'FACE_MESH') then exit 7
say '7 checks PASS'
::requires 'PerceptionWork.cls'
