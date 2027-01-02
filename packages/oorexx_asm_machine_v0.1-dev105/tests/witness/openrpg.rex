/* openrpg.rex - the RPG IV translator against what a real IBM i printed.
 *   rexx openrpg.rex FOLDER [PATTERN] [-v]
 * FOLDER is a copy of https://github.com/danlong005/OpenRPG (MIT licence, Daniel Long).  Its file
 * ibmi-execution-baseline.json holds, for each test program, the lines that IBM's own compiler and system showed
 * for DSPLY on PUB400.  Every test with such a result is translated and run here, and the lines compared.
 * PATTERN: a part of the names, for example fixed; all or nothing: every program.
 * Nothing of that project is in this package: the folder is read where it lies.
 * A program is counted as: same, differs, or refused (by the translator or the machine, with its code).
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
parse arg folder pattern flag
if pattern=="-v" then do; flag="-v"; pattern=""; end
if pattern=="all" then pattern=""
s=.stream~new(folder"/ibmi-execution-baseline.json")
if s~open("read")\="READY:" then do; say "there is no ibmi-execution-baseline.json in" folder; exit 2; end
base=.json~new~fromJson(s~charin(1,s~chars)); s~close
call SysFileTree folder"/tests/*.rpgle","found.","FO"; called=.array~new; do i=1 to found.0; leaf=filespec("name",found.i); if leaf~left(4)\=="test" & leaf~pos("copybook")=0 then called~append(leaf); end
files=base["files"]; names=files~allIndexes~sort
same=0; differs=0; refused=0; other=0; why=.directory~new; list=.array~new
do name over names
  if pattern\=="" then if name~pos(pattern)=0 then iterate
  e=files[name]
  if e["status"]\=="same" then do; other=other+1; iterate; end        /* IBM i itself ended in an error or a timeout */
  want=.array~new
  do l over e["output"]; want~append(l~strip("T")); end
  t=.stream~new(folder"/tests/"name)
  if t~open("read")\="READY:" then do; other=other+1; iterate; end
  source=t~charin(1,t~chars); t~close
  /* a program that this one calls by its name lies beside it: it is added behind, as a second program of the same source */
  u=source~upper; p=1
  do prog over called; w=prog~left(prog~length-6)~upper; if u~pos("'"w"'")>0 & u~pos("CRTBNDRPG:" w)=0 then do; o=.stream~new(folder"/tests/"prog); if o~open("read")=="READY:" then do; source=source||"0A"x"/* CRTBNDRPG:" w "*/"||"0A"x||o~charin(1,o~chars); o~close; end; end; end
  p=u~length+1                                   /* every program of that folder whose name the source has between apostrophes is there now */
  do forever
    p=u~pos("'",p); if p=0 then leave
    q=u~pos("'",p+1); if q=0 then leave
    w=u~substr(p+1,q-p-1); p=q+1
    if w~length<2 | w~length>10 | w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")>0 then iterate
    if source~pos("CRTBNDRPG:" w)>0 then iterate
    o=.stream~new(folder"/tests/"w".rpgle")
    if o~open("read")=="READY:" then do; source=source||"0A"x"/* CRTBNDRPG:" w "*/"||"0A"x||o~charin(1,o~chars); o~close; end
  end
  /* the copy members that it names are files of OpenRPG: each goes behind the source, with the line that names it a copy member */
  source=source||copyMembers(source,folder,.set~new)
  got=run(source)
  if got~isA(.String) then do
    refused=refused+1; code=got~word(1); if \why~hasIndex(code) then why[code]=0; why[code]=why[code]+1
    list~append(name~left(44) "refused" got~left(150))
    iterate
  end
  first=0
  do i=1 to max(want~items,got~items)
    a=""; b=""
    if i<=want~items then a=want[i]
    if i<=got~items then b=got[i]
    if \alike(a,b) then do; first=i; leave; end
  end
  if first=0 then do; same=same+1; if flag=="-v" then list~append(name~left(44) "same" want~items "lines"); end
  else do
    differs=differs+1
    list~append(name~left(44) "DIFFERS at line" first": IBM i <"||a||">, here <"||b||">")
  end
end
do l over list; say l; end
say same+differs+refused "programs with a result from IBM i:" same "the same," differs "differ," refused "refused;" other "not compared (IBM i ended in an error, or the source is missing)"
t=""
do c over why~allIndexes~sort; t=t c why[c]","; end
if t\=="" then say "refused by code:" t~strip("T",",")
exit differs>0
copyMembers: procedure
  use arg text,folder,seen
  added=""
  do l over text~makearray("0A"x)
    u=l~strip; if l~length>6 then if l~substr(7,1)=="/" then u=l~substr(7)~strip
    w=u~word(1)~upper; if w\=="/COPY" & w\=="/INCLUDE" then iterate
    m=u~word(2)~changestr("'",""); if m=="" | seen~hasIndex(m~upper) then iterate
    seen~put(m~upper)
    t=.stream~new(folder"/"m); if t~open("read")\="READY:" then iterate
    body=t~charin(1,t~chars); t~close
    added=added||"0A"x"/* RPGCOPY:" m "*/"||"0A"x||body||copyMembers(body,folder,seen)
  end
  return added
run: procedure
  use arg source
  signal on syntax name off
  /* OpenRPG's scripts/ibmi-setup-objects.sh creates, before its run on IBM i, an empty physical file for every fixed-form file
     description with a record length (CRTPF RCDLEN).  The same is done here, by a CL program in front of the program. */
  source=source; create=""; free=.false
  lines=source~makearray("0A"x)
  if lines~items>0 then if lines[1]~strip~upper~left(6)=="**FREE" then lines=.array~new
  do l over lines
    u=l~strip~upper
    if u~left(5)=="/FREE" then do; free=.true; iterate; end
    if u~left(9)=="/END-FREE" then do; free=.false; iterate; end
    if free then iterate
    r=l~changestr("0D"x,"")~left(100)
    if r~substr(6,1)~upper\=="F" | r~substr(7,1)=="*" then iterate
    nm=r~substr(7,10)~strip~upper; len=r~substr(23,5)~strip
    if nm\=="" & nm~length<=10 & len~datatype("W") & r~substr(36,7)~strip~upper=="DISK" then if len>0 then create=create||"CRTPF QTEMP/"nm "RCDLEN("len")"||"0A"x
  end
  /* the other objects of that script: a data area for every DTAARA('NAME'), and the table CUSTFILE of test25 */
  u=source~upper; p=1; do forever; p=u~pos("DTAARA('",p); if p=0 then leave; w=u~substr(p+8); parse var w w "'"; p=p+8; if w~left(6)=="NOSUCH" then iterate; h=u~left(p)~lastPos("CHAR("); parse value u~substr(h+5) with len ")"; create=create||"CRTDTAARA DTAARA(QTEMP/"w") TYPE(*CHAR) LEN("len") VALUE('X')"||"0A"x; end
  if u~pos("CUSTFILE DISK")>0 then source=source||"0A"x"/* CRTPF: CUSTFILE */"||"0A"x||"     A                                      UNIQUE"||"0A"x||"     A          R CUSTFILER"||"0A"x||"     A            CUSTNO        10A"||"0A"x||"     A            CUSTNAME      50A"||"0A"x||"     A          K CUSTNO"||"0A"x
  if create=="" & u~pos("%PROC")>0 then source="/* CRTBNDRPG: RPGCXRUN */"||"0A"x||source       /* the name that the program had on IBM i */
  if create=="" then m=.AsmMachines~build("ibm-rpgle",source)
  else m=.AsmMachines~build("ibm-cl","PGM"||"0A"x||create||"CALL ZZMAIN"||"0A"x||"ENDPGM"||"0A"x||"/* CRTBNDRPG: ZZMAIN */"||"0A"x||source)
  m~environment~clock=.TestClock~new              /* a program that asks for the time gets that of this computer */
  m~environment~programs=.CPrograms~new
  how=m~run(400000)
  if how=="REFUSED" then return m~fault~code m~fault~message
  if how=="STEP_LIMIT" then return "STEP_LIMIT after 400000 steps"
  out=.array~new
  do l over m~environment~output~makearray("0A"x)          /* this machine shows DSPLY as the job log does; the baseline holds the message alone */
    if l~left(7)\=="DSPLY  " then iterate               /* a message of SND-MSG: it is in the job log of IBM i, and not in the baseline */
    l=l~substr(8)
    out~append(l~strip("T"))
  end
  return out
off:
  f=faultFrom(condition("O"))
  return f~code f~message
alike: procedure                              /* the baseline has U+FFFD where the capture met a byte it could not show: any one character fits there */
  use arg want,got
  if want==got then return .true
  /* PUB400 shows its bytes in the German code page 273: X'D0' and X'C0', the last digit 0 of a zoned number with its sign,
     are } and { in code page 37, and ü and ä there */
  want=want~changestr("C3BC"x,"}")~changestr("C3A4"x,"{")~changestr("FC"x,"}")~changestr("E4"x,"{")
  want=want~changestr("C2A0"x,".")~changestr("C3A2"x,".")~changestr("A0"x,".")~changestr("E2"x,".")      /* X'41' and X'42', which this machine shows as a point, as it does every character outside of ASCII */
  if want==got then return .true
  mark="EFBFBD"x
  if want~pos(mark)=0 then return .false
  w=want~changestr(mark,"00"x)
  if w~length\=got~length then return .false
  do i=1 to w~length; if w~subchar(i)\=="00"x & w~subchar(i)\==got~subchar(i) then return .false; end
  return .true
::requires "AsmMachines.cls"
::requires "json.cls"
::options digits 45
::class TestClock
::method now
  return date("S")||time()~changestr(":","")
::class CPrograms                           /* CSQUARE.c of OpenRPG, as a program of the host: n * n, a text, and a packed number doubled with its sign turned */
::method knows; use arg n; return n=="CSQUARE"
::method call
  use arg n,v
  k=c2d(v[1],4); h=v[3]~c2x; a=h~left(5); if h~right(1)\=="D" then a=-a; a=2*a
  d=.directory~new; d["PARAMETERS"]=.array~of(d2c(k*k,4),"8699969440C3404040404040"x,x2c(abs(a)~right(5,"0")||word("F D",1+(a<0)))); return d
