/* rpg4_numbers.rex PROGRAMS SEED - random expressions of RPG IV, as lines for rpg4_numbers.py, which works them out with IBM's table of precisions itself.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
parse arg count seed .; if count=="" then count=5; if seed=="" then seed=1
call random 1,2,seed; nl="0A"x
do count
  t=""; n=10; c=""
  do k=1 to 4; i=random(1,3); q=random(0,3); f.k=i+q q; v=""; do i+q; v=v||random(0,9); end; if v=0 then v=1; v=(v*word("1 -1",random(1,2))/10**q)~format(,q)~strip; val.k=v; t=t||dline("F"k,i+q,q,"INZ("v")"); end
  do k=1 to n
    q=random(0,2); h=random(0,1); e=tree(random(1,3)); parse var e rpg "|" tr; case.k=q","h"|"tr
    t=t||dline("R"k,30,q,""); c=c||"     C"copies(" ",19)word("EVAL EVAL(H)",1+h)~left(10)"R"k "="nl; do while rpg\==""; p=min(rpg~length,40); do while p<rpg~length & "+-*/"~pos(rpg~subchar(p))=0; p=p+1; end; c=c||"     C"copies(" ",29)rpg~left(p)nl; rpg=rpg~substr(p+1); end
  end
  m=.AsmMachines~build("ibm-rpgle",t||c||"     C"copies(" ",19)"EVAL      *INLR = *ON"nl); m~run(90000)
  if m~status\=="RETURNED" then do; say "FAULT" m~status; if m~fault\==.nil then say m~fault~code m~fault~message; exit 1; end
  v=.directory~new; do x over m~cpu~people; w=x~word(1); v[w]=x~substr(max(12,w~length)+15)~strip; end
  fs=""; do k=1 to 4; fs=fs f.k val.k; end
  do k=1 to n; say case.k"|"fs~strip"|"v["R"k]; end
end
exit 0
/* an expression of this depth: its text in RPG, and the same as a tree in brackets; only a field divides */
tree: procedure; use arg depth
  if depth=0 then do; k=random(1,4); return "F"k"|F"k; end
  o=substr("+-*/",random(1,4),1); parse value tree(depth-1) with a "|" x
  if o=="/" then do; k=random(1,4); b="F"k; y=b; end; else parse value tree(random(0,depth-1)) with b "|" y
  return "("a o b")|("o x y")"
dline: procedure; use arg name,len,dec,kw; return ("     D"name~left(15)"  S "copies(" ",7)len~right(7)"P"dec~right(2)" "kw)~strip("T")||"0A"x
::requires "AsmMachines.cls"
::options digits 70
