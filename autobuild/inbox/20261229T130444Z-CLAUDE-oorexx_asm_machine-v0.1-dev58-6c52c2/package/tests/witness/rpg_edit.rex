/* rpg_edit.rex PROGRAMS SEED - random numbers printed through RPG's edit codes, as lines for rpg_edit.py, which edits them by IBM's table itself.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
parse arg count seed .; if count=="" then count=5; if seed=="" then seed=1
call random 1,2,seed; nl="0A"x; codes="1234ABCDJKLMZ-"
do count
  t="     FQPRINT  O   F     132            PRINTER"nl; o=""; i=""; n=20
  do k=1 to n
    d=random(1,15); q=min(d,random(0,9))*random(0,1); c=codes~subchar(random(1,codes~length)); if c=="-" then c=" "; v=""; do d; v=v||random(0,9); end
    if random(1,5)=1 then v=0; if random(1,4)=1 then v=v//100; v=(v*word("1 -1",random(1,2))/10**q)~format(,q)~strip; case.k=c","d","q","v
    i=i||"     I"copies(" ",14)v~left(22)"C"copies(" ",9)"K"k||nl
    t=t||"     C"copies(" ",21)"Z-ADD"||("K"k)~left(10)||("V"k)~left(6)d~right(3)q||nl||"     C"copies(" ",21)"EXCPT"||("R"k)||nl
    o=o||"     OQPRINT  E"copies(" ",16)"R"k||nl||"     O"copies(" ",33)"   1 '['"nl||"     O"copies(" ",25)("V"k)~left(6)c||nl||"     O"copies(" ",38)"']'"nl
  end
  m=.AsmMachines~build("ibm-rpg",t~left(t~pos(nl))||i||t~substr(t~pos(nl)+1)||"     C"copies(" ",21)"SETON"copies(" ",21)"LR"nl||o); m~run(90000)
  if m~status\=="RETURNED" then do; say "FAULT" m~status; if m~fault\==.nil then say m~fault~code m~fault~message; exit 1; end
  k=0; do l over m~environment~output~makearray; k=k+1; say case.k"|"l; end
end
exit 0
::requires "AsmMachines.cls"
::options digits 45
