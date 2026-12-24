parse arg file scenario
s=.stream~new(file); s~open("read"); src=s~charin(1,s~chars); s~close
e=.CEngine~new
e~registerDummy("open",2,3); e~registerDummy("close",1,0)
seq=.array~new
do i=65 to 70
  w=.array~of(.array~of(2,i))
  seq~append(.CDummyResult~new(1,w))
end
seq~append(0)
if scenario=="error" then seq=.array~of(seq[1],-1)
e~registerDummy("read",3,seq)
v=e~run(src)
say v
exit 0
::requires "CInterpreter.cls"
