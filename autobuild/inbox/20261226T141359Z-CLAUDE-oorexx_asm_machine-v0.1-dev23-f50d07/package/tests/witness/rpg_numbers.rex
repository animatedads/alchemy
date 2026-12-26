/* rpg_numbers.rex PROGRAMS SEED - random calculations in RPG III, written as lines for rpg_numbers.py, which works them out from IBM's text by itself.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
parse arg count seed .; if count=="" then count=20; if seed=="" then seed=1
call random 1,2,seed; ops="ADD SUB MULT DIV MVR Z-ADD Z-SUB MOVE MOVEL MOVE MOVEL COMP SQRT"
do count
  t=""; d=""; n=12; cases.=""
  do k=1 to n
    op=ops~word(random(1,ops~words)); text=wordpos(op,"MOVE MOVEL")>0; a=kind(0); b=kind(text); r=kind(text); h=""
    if wordpos(op,"ADD SUB MULT DIV Z-ADD Z-SUB SQRT")>0 then h=word("- H",random(1,2)); if text then h=word("- P",random(1,2)); if op=="MVR" then q=kind(0); else q="-"
    if op=="SQRT" then do while word(r,2)>18; r=kind(0); end
    cases.k=op h","a","||b","r","q; h=h~translate(" ","-")
    d=d||define("A"k,a)define("B"k,b)define("R"k,r); if q\=="-" then d=d||define("Q"k,q)
    select
      when op=="MVR" then t=t||line("A"k,"DIV","B"k,"Q"k)line("","MVR","","R"k)
      when op=="COMP" then t=t||line("A"k,"COMP","B"k,"",,,,(60+3*k-2)||(61+3*k-2)||(62+3*k-2))
      when wordpos(op,"ADD SUB MULT DIV")>0 then t=t||line("A"k,op,"B"k,"R"k,,,h)
      otherwise t=t||line("",op,"B"k,"R"k,,,h)
    end
  end
  do 6
    m=.AsmMachines~build("ibm-rpg",t||line("","MOVEA","*IN,59","INS",40)line("","SETON","","",,,,"LR")line("","RETRN","","")d); given.=""
    do k=1 to n
      parse var cases.k o "," a "," b "," r "," q; op=o~word(1); va=number(a); vb=number(b); if wordpos(op,"DIV MVR")>0 then do while vb=0; vb=number(b); end; if op=="SQRT" then vb=vb~abs; vr=number(r)
      call put m,"A"k,va,a; call put m,"B"k,vb,b; call put m,"R"k,vr,r; given.k=va"|"vb"|"vr
    end
    m~run(20000); if m~status\=="RETURNED" then do; say "FAULT" m~status; if m~fault\==.nil then say m~fault~code m~fault~message m~fault~line; exit 1; end
    v=.directory~new; do x over m~cpu~people; w=x~word(1); v[w]=x~substr(max(12,w~length)+15); end; ins=v["INS"]~substr(2,40)
    do k=1 to n; got=v["R"k]; if cases.k~word(1)=="COMP" then got=ins~substr(3*k,3); q="-"; if v["Q"k]\==.nil then q=v["Q"k]; say cases.k"|"given.k"|"got"|"q; end
  end
end
exit 0
kind: procedure; use arg text; if text & random(1,2)=1 then return "C" random(1,12); d=random(1,15); return "N" d min(d,random(0,9))*random(0,1)
number: procedure; use arg k; parse var k t d q; if t=="C" then do; o=""; do d; o=o||substr("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ }{-",random(1,40),1); end; return o; end
  n=""; do d; n=n||random(0,9); end; if random(1,6)=1 then n=0; return (n*word("1 -1",random(1,2))/10**q)~format(,q)~strip
put: procedure; use arg m,n,v,k; if k~left(1)=="C" then v="X'"||toEbcdic(v)~c2x||"'"; m~cpu~setRegister(n,v); return
define: procedure; use arg n,k; parse var k t d q; if t=="C" then return line("*LIKE","DEFN","*IN01",n,"+"||(d-1)~right(2)); return line("","CLEAR","",n,d,q)
line: procedure; use arg one,op,two,res,len="",dec="",half="",ind=""; return "     C           "one~left(10)op~left(5)two~left(10)res~left(6)len~right(3)dec~left(1)half~left(1)ind"0A"x
::requires "AsmMachines.cls"
::options digits 45
