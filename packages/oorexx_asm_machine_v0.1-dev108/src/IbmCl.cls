/* IbmCl.cls - Control Language: the source of a CL program (CRTCLPGM) becomes the source of a Machine Interface program.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * What comes out is text for QPRCRTPG, with the CL command as a comment behind the first instruction it became.  So every step of
 * the machine can be read against its command.  A command that is not known here is refused by its name; nothing is passed over. */
::requires "AsmMachineCore.cls"
::requires "IbmMi.cls"
::options digits 70

::class ClTranslator public
::constant module_version "0.1-dev105"
::constant module_lastChanged "2027-01-02"
::method commandList class
  return "PGM ENDPGM DCL CHGVAR IF ELSE DO ENDDO DOWHILE DOUNTIL DOFOR SELECT WHEN OTHERWISE ENDSELECT LEAVE ITERATE GOTO CALL RETURN MONMSG SNDPGMMSG SUBR ENDSUBR CALLSUBR RTNSUBR COPYRIGHT CRTPF DLTF CHKOBJ CHGJOB CRTDTAARA DLTDTAARA CRTDTAQ DLTDTAQ"
/* lines: the source; first: the number of its first line in the file.  -> an array of lines of Machine Interface */
::method translate
  expose commands at vars order code decls lists numbered label note said programs calls line loops monitorsA monitorsB programMonitors resume subs inSub bigText messages here jumps places handsOn
  use arg lines,name,first=1,members=.nil
  handsOn=.false; if members\==.nil then if members~isA(.directory) then handsOn=members~hasIndex("*HOSTCMD")     /* the source has the line HOSTCMD: unknown commands go to the host */
  line=first; signal on syntax name refused
  commands=self~commandsOf(lines,first); at=1
  vars=.directory~new; order=.array~new; code=.array~new; decls=.array~new; lists=.array~new; numbered=.directory~new; label=0; note=""; said=""; programs=.directory~new; calls=0
  loops=.array~new; monitorsA=.array~new; monitorsB=.array~new; programMonitors=.array~new; resume=.false; subs=.directory~new; inSub=""; bigText=0; messages=.false; here=""
  parms=.array~new; ended=.false; jumps=.array~new; places=.directory~new
  if commands~items=0 then call fault "NO_CODE","there is no command in this program"
  /* PGM and the declarations */
  c=commands[1]; line=c~line
  if c~verb=="PGM" then do; at=2; p=self~parametersOf(c,"PARM"); if p["PARM"]\==.nil then parms=self~listOf(p["PARM"]); end
  do while at<=commands~items
    c=commands[at]; line=c~line
    if c~verb\=="DCL" & c~verb\=="COPYRIGHT" then leave
    if c~verb=="DCL" then self~declare(c)
    at=at+1
  end
  /* the monitors of the whole program stand right behind the declarations */
  do while at<=commands~items
    c=commands[at]; if c~verb\=="MONMSG" then leave
    line=c~line; programMonitors~append(c); if self~parametersOf(c,"MSGID CMPDTA EXEC")["EXEC"]==.nil then resume=.true; at=at+1
  end
  entry="*"
  if parms~items>0 then do
    do p over parms; if vars[p]==.nil then call fault "UNDEFINED_LABEL","the parameter" p "is not declared","DCL VAR("p") TYPE(*CHAR) LEN(10)"; vars[p]~parm=.true; if vars[p]~value\==.nil then call fault "BAD_DIRECTIVE","the parameter" p "has a VALUE","A parameter gets its value from the caller."; end
    lists~append("DCL OL $PARMS ("parms~toString("L",", ")") PARM EXT;"); entry="* ($PARMS)"
  end
  self~emit("ENTRY" entry "EXT;")
  do k=1 to programMonitors~items; self~programMonitor(programMonitors[k],k); end; wideA=monitorsA; wideB=monitorsB; monitorsA=.array~new; monitorsB=.array~new
  do while at<=commands~items
    c=commands[at]; line=c~line
    if c~verb=="ENDPGM" then do; self~labelled(c); ended=.true; at=at+1; leave; end
    if c~verb=="SUBR" then do; self~subroutine; iterate; end
    if inSub\=="" then call fault "BAD_DIRECTIVE",c~verb "stands behind ENDSUBR","Routines stand at the end of the program."
    self~statement(self~next)
  end
  if at<=commands~items then do; line=commands[at]~line; call fault "BAD_DIRECTIVE",commands[at]~verb "stands behind ENDPGM","A further program begins with its name: /* CRTCLPGM: NAME */"; end
  note=""; if inSub=="" then self~emit("RTX *;")
  self~handlers
  do j over jumps; if places[j[1]]==.nil then do; line=j[2]; call fault "UNDEFINED_LABEL","GOTO leads to" j[1]", and there is no such label"; end; end
  do s over subs~allIndexes~sort; if subs[s]>0 then do; line=subs[s]; call fault "UNDEFINED_LABEL","there is no SUBR" s; end; end
  out=.array~new
  out~append("/* QPRCRTPG:" name "*/")
  do v over order; out~append(self~declaration(vars[v])); end
  do d over decls; out~append(d); end
  do d over numbered~allIndexes~sort; if d~left(2)=="$C" then out~append("DCL DD" d "CHAR("numbered[d]") AUTO;"); end
  do d over lists; out~append(d); end
  do a over .array~of(monitorsA,wideA,monitorsB,wideB); out~appendAll(a); end      /* a command before the program, a number before a function check */
  out~appendAll(code); out~append("PEND;")
  return out
refused:
  f=faultFrom(condition("O"))
  if f~line=0 then do; f~line=line; k=line-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  raise syntax 93.900 array(f)
/* ---- text to commands ---- */
::method commandsOf private
  expose line
  use arg lines,first
  out=.array~new; t=""; comment=.false; more=.false; n=first-1; begun=0
  do l over lines
    n=n+1; line=n; l=l~translate(" ","09"x); s=""; i=1; quote=.false; if more then quote=open
    do while i<=l~length
      c=l~subchar(i)
      if comment then do; if l~substr(i,2)=="*/" then do; comment=.false; i=i+1; end; i=i+1; iterate; end
      if \quote & l~substr(i,2)=="/*" then do; comment=.true; s=s" "; i=i+2; iterate; end
      if c=="'" then quote=\quote
      s=s||c; i=i+1
    end
    if more & mark=="+" then s=s~strip("L")
    if s="" then if more then do; if mark=="+" then iterate; end; else iterate
    x=s~strip("T"); e=x~right(1)
    if (e=="+" | e=="-") & (x~length=1 | x~substr(max(1,x~length-1),1)==" " | quote) then do      /* the command goes on */
      if \more then do; t=""; begun=n; end
      t=t||x~left(x~length-1); more=.true; mark=e; open=quote; iterate
    end
    if quote then call fault "BAD_OPERAND","a quote is not closed"
    if \more then do; t=""; begun=n; end
    t=t||s; more=.false; if t\="" then out~append(self~commandOf(t~strip,begun))
  end
  if comment then call fault "BAD_DIRECTIVE","a comment is not closed"
  if more then call fault "BAD_DIRECTIVE","the last command does not end: there is a" mark "at the end of its line"
  return out
::method commandOf private                 /* LABEL: VERB parameters */
  use arg t,n
  c=.ClCommand~new; c~line=n; c~text=t~space; c~labels=.array~new
  do forever
    p=t~pos(":"); if p=0 then leave
    l=t~left(p-1)~strip; if l=="" | l~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_$#@abcdefghijklmnopqrstuvwxyz")>0 | l~length>10 then leave
    c~labels~append(l~upper); t=t~substr(p+1)~strip
  end
  parse var t v rest; if v~pos("(")>0 then do; p=t~pos("("); v=t~left(p-1); rest=t~substr(p); end
  c~verb=v~upper; if c~verb~pos("/")>0 then c~verb=c~verb~substr(c~verb~lastPos("/")+1); c~rest=rest~strip
  return c
::method itemsOf private                   /* at blanks outside brackets and quotes */
  use arg t
  out=.array~new; depth=0; quote=.false; x=""
  do i=1 to t~length
    c=t~subchar(i)
    if c=="'" then quote=\quote
    if \quote then do
      if c=="(" then depth=depth+1; if c==")" then depth=depth-1
      if depth<0 then call fault "BAD_OPERAND","there is a ) too many in" t
      if c==" " & depth=0 then do; if x\=="" then out~append(x); x=""; iterate; end
    end
    x=x||c
  end
  if depth\=0 then call fault "BAD_OPERAND","brackets do not match in" t
  if quote then call fault "BAD_OPERAND","a quote is not closed in" t
  if x\=="" then out~append(x)
  return out
::method parametersOf private              /* a command and the names of its parameters in their order -> a directory of texts */
  use arg c,names
  d=.directory~new; k=0; keyed=.false
  do x over self~itemsOf(c~rest)
    parse var x w "("; w=w~upper
    if w\=="" & x~pos("(")>0 & x~right(1)==")" & w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ")=0 then do
      if wordpos(w,names)=0 then call fault "NOT_MODELLED",c~verb "with the parameter" w,"Modelled:" names
      if d[w]\==.nil then call fault "BAD_OPERAND",c~verb "has the parameter" w "twice"
      d[w]=x~substr(x~pos("(")+1); d[w]=d[w]~left(d[w]~length-1)~strip; keyed=.true; iterate
    end
    if keyed then call fault "BAD_OPERAND",c~verb":" x "stands behind a parameter with a name"
    k=k+1; w=names~word(k); if w=="" then call fault "BAD_OPERAND",c~verb "does not take" x
    if x~left(1)=="(" & x~right(1)==")" then if self~whole(x) then x=x~substr(2,x~length-2)~strip
    d[w]=x
  end
  return d
::method whole private                     /* does the first bracket close at the end? */
  use arg x
  depth=0; quote=.false
  do i=1 to x~length; c=x~subchar(i); if c=="'" then quote=\quote; if quote then iterate; if c=="(" then depth=depth+1; if c==")" then do; depth=depth-1; if depth=0 then return i=x~length; end; end
  return .false
::method listOf private                    /* the elements of a list */
  use arg t
  a=.array~new; do x over self~itemsOf(t); if x~left(1)=="&" | x~left(1)=="*" then x=x~upper; a~append(x); end
  return a
::method need private
  use arg d,name,c
  if d[name]==.nil then call fault "BAD_OPERAND",c~verb "needs the parameter" name
  return d[name]
/* ---- declarations ---- */
::method declare private
  expose vars order
  use arg c
  d=self~parametersOf(c,"VAR TYPE LEN VALUE STG"); v=.ClVariable~new; v~name=self~need(d,"VAR",c)~upper; v~type=self~need(d,"TYPE",c)~upper; v~static=.false
  if v~name~left(1)\=="&" | v~name~length<2 | v~name~length>11 then call fault "BAD_DIRECTIVE",v~name "is no name of a variable","&NAME, with up to 10 characters behind the &."
  if vars[v~name]\==.nil then call fault "LABEL_TWICE",v~name "is declared twice"
  if d["STG"]\==.nil then do; if d["STG"]~upper=="*STATIC" then v~static=.true; else if d["STG"]~upper\=="*AUTO" then call fault "NOT_MODELLED","DCL with STG("d["STG"]")"; end
  len=d["LEN"]; if len==.nil then len=""; len=len~space; if wordpos(v~type,"*DEC *CHAR *LGL *INT *UINT")=0 then call fault "NOT_MODELLED","DCL with TYPE("v~type")","Modelled: *DEC *CHAR *LGL *INT *UINT."
  do w over len~makearray(" "); if \w~datatype("W") then call fault "BAD_DIRECTIVE","LEN("len") is no length"; end
  v~decimals=0
  select case v~type
    when "*DEC" then do; if len=="" then len="15 5"; v~length=len~word(1); if len~words=2 then v~decimals=len~word(2); if v~length<1 | v~length>15 | v~decimals>9 | v~decimals>v~length then call fault "BAD_DIRECTIVE","LEN("len") for *DEC","At most 15 digits, and at most 9 of them behind the point."; end
    when "*CHAR" then do; if len=="" then do; len=32; end; v~length=len; if len~words\=1 | len<1 | len>9999 then call fault "BAD_DIRECTIVE","LEN("len") for *CHAR","1 to 9999."; end
    when "*LGL" then do; if len\=="" & len\==1 then call fault "BAD_DIRECTIVE","LEN("len") for *LGL"; v~length=1; end
    otherwise do; if len=="" then len=4; if wordpos(len,"2 4")=0 then call fault "NOT_MODELLED",v~type "with LEN("len")","2 or 4 bytes."; v~length=len; end
  end
  v~length=v~length~trunc; v~decimals=v~decimals~trunc; t=d["VALUE"]
  if t\==.nil then do
    x=self~literal(t)
    select case v~type
      when "*CHAR" then do
        if x[1]=="X" then do; if x[2]~length%2>v~length then call fault "BAD_DIRECTIVE","the VALUE of" v~name "has" x[2]~length%2 "bytes, and the variable has" v~length; end      /* X'00080F': the bytes as they are written */
        else do; if x[1]\=="C" then x=.array~of("C",t); if x[2]~length>v~length then call fault "BAD_DIRECTIVE","the VALUE of" v~name "has" x[2]~length "characters, and the variable has" v~length; end
      end
      when "*LGL" then if x[1]\=="C" | wordpos(x[2],"0 1")=0 then call fault "BAD_DIRECTIVE","the VALUE of" v~name "is '0' or '1'"
      otherwise if x[1]\=="N" then call fault "BAD_DIRECTIVE","the VALUE of" v~name "is no number:" t
    end
    v~value=x
  end
  vars[v~name]=v; order~append(v~name)
::method declaration private
  use arg v
  select case v~type
    when "*DEC" then do; t="PKD("v~length","v~decimals")"; first="P'0'"; if v~value\==.nil then first="P'"v~value[2]"'"; end
    when "*CHAR" then do; t="CHAR("v~length")"; first='" "'; if v~value\==.nil then do; if v~value[1]=="X" then first="X'"v~value[2]~upper||copies("40",v~length-v~value[2]~length%2)"'"; else first=self~quoted(v~value[2]); end; end
    when "*LGL" then do; t="CHAR(1)"; first='"0"'; if v~value\==.nil then first=self~quoted(v~value[2]); end
    otherwise do; t="BIN("v~length")"; if v~type=="*UINT" then t=t "UNSGND"; first="0"; if v~value\==.nil then first=v~value[2]; end
  end
  if v~parm then return "DCL DD" v~name t "PARM;"
  return "DCL DD" v~name t word("AUTO STAT",1+v~static) "INIT("first");"
/* ---- output ---- */
::method emit private
  expose code note here
  use arg t
  t=here~left(max(10,here~length+1))||t; here=""
  if note\=="" then do; t=t~left(max(64,t~length+1))"/*" note~changestr("*/","* /") "*/"; note=""; end
  code~append(t)
::method place private                     /* a label stands before the next instruction */
  expose here
  use arg l
  here=here||l":"
::method fresh private                     /* the next one of a kind: $N temporary numbers, $B binary ones, $L logical ones, @ labels */
  expose numbered label decls
  use arg kind,length=0
  if kind=="@" then do; label=label+1; return "@"label; end
  n=numbered["n"kind]; if n==.nil then n=0; numbered["n"kind]=n+1; n=kind||numbered["n"kind]
  if kind=="$C" then do; if numbered[n]==.nil then numbered[n]=length; else numbered[n]=max(length,numbered[n]); return n; end
  if numbered["d"n]==.nil then do; numbered["d"n]=1; decls~append("DCL DD" n word("PKD(31,9) BIN(4) CHAR(1)",wordpos(kind,"$N $B $L")) "AUTO;"); end
  return n
::method newCommand private                /* the temporaries are free again */
  expose numbered
  do k over .array~of("$N","$B","$L","$C"); numbered["n"k]=0; end
::method quoted private
  use arg t
  if t=="" then t=" "
  if t~verify("'""","M")=0 & t~length<200 then return '"'t'"'
  return "X'"c2x(toEbcdic(t))"'"
/* ---- the structure ---- */
::method next private
  expose commands at line
  if at>commands~items then return .nil
  c=commands[at]; line=c~line; at=at+1
  return c
::method peek private
  expose commands at
  if at>commands~items then return ""
  return commands[at]~verb
::method labelled private                  /* the labels of a command stand before its first instruction */
  expose places
  use arg c
  do l over c~labels; if places[l]\==.nil then call fault "LABEL_TWICE","the label" l "stands in the program twice"; places[l]=1; self~place("@"l); end
::method jump private
  expose jumps line
  use arg l
  jumps~append(.array~of(l~upper,line)); return "@"l~upper
::method nested private                    /* THEN(...), EXEC(...): a command inside another */
  expose line
  use arg t
  c=self~commandOf(t,line); return c
::method statement private                 /* one command, with what belongs to it */
  expose note line said resume here inSub
  use arg c,inside=.false
  self~labelled(c)
  if \inside then do; note=line c~text; self~newCommand; if resume & inSub=="" then self~resumePoint; end
  watched=.array~new
  if \inside & (wordpos(c~verb,"CHGVAR CALL SNDPGMMSG CALLSUBR CRTPF DLTF CHKOBJ CHGJOB CRTDTAARA DLTDTAARA CRTDTAQ DLTDTAQ")>0 | self~handedOn(c~verb)) then do while self~peek=="MONMSG"; watched~append(self~next); end
  if watched~items>0 then self~watched(c,watched); else self~one(c)
  if self~peek=="MONMSG" & \inside then do; line=self~next~line; call fault "NOT_MODELLED","MONMSG behind" c~verb,"Modelled behind CHGVAR, CALL, CALLSUBR, SNDPGMMSG and the commands of the system, and behind the declarations for the whole program."; end
::method one private
  expose line loops note handsOn
  use arg c
  select case c~verb
    when "CHGVAR" then self~chgvar(c)
    when "IF" then self~doIf(c)
    when "DO" then do; if c~rest\=="" then call fault "BAD_OPERAND","DO takes no parameter"; self~block("ENDDO",c); end
    when "DOWHILE","DOUNTIL" then do
      top=self~fresh("@"); again=self~fresh("@"); out=self~fresh("@"); cond=self~need(self~parametersOf(c,"COND"),"COND",c); from=line; loops~append(.array~of(again,out,c~labels))
      if c~verb=="DOWHILE" then do; self~place(again); self~test(cond,out); self~block("ENDDO",c); self~emit("B" again";"); end
      else do; self~place(top); self~block("ENDDO",c); was=line; line=from; self~place(again); note=from c~text; self~test(cond,top); line=was; end
      self~place(out); loops~delete(loops~items)
    end
    when "DOFOR" then self~doFor(c)
    when "SELECT" then self~select(c)
    when "GOTO" then self~emit("B" self~jump(self~need(self~parametersOf(c,"CMDLBL"),"CMDLBL",c))";")
    when "LEAVE","ITERATE" then do
      l=self~parametersOf(c,"CMDLBL")["CMDLBL"]; if l==.nil then l="*CURRENT"; l=l~upper; k=loops~items
      if l\=="*CURRENT" then do while k>0; if loops[k][3]~hasItem(l) then leave; k=k-1; end
      if k=0 then call fault "BAD_DIRECTIVE",c~verb "is in no loop" l~changestr("*CURRENT","")
      self~emit("B" loops[k][1+(c~verb=="LEAVE")]";")
    end
    when "CALL" then self~doCall(c)
    when "CRTPF" then do                         /* FILE, RCDLEN and TEXT are done here; with any other parameter, as SRCFILE, the command is for the host, when the source hands commands on */
      mine=.true; do x over self~itemsOf(c~rest); parse upper var x w "("; if x~pos("(")>0 & wordpos(w~strip,"FILE RCDLEN TEXT")=0 then mine=.false; end
      if \mine & handsOn then self~handOn(c); else self~system(c,"FILE RCDLEN TEXT")
    end
    when "DLTF" then self~system(c,"FILE")
    when "CRTDTAARA" then if handsOn then self~handOn(c); else self~system(c,"DTAARA TYPE LEN VALUE TEXT")
    when "DLTDTAARA" then if handsOn then self~handOn(c); else self~system(c,"DTAARA")
    when "CRTDTAQ" then if handsOn then self~handOn(c); else self~system(c,"DTAQ MAXLEN SEQ KEYLEN TEXT SENDERID TYPE")
    when "DLTDTAQ" then if handsOn then self~handOn(c); else self~system(c,"DTAQ")
    when "CHGJOB" then do                        /* DATE is done here; with any other parameter the command is for the host, when the source hands commands on */
      mine=.true; do x over self~itemsOf(c~rest); parse upper var x w "("; if w~strip\=="DATE" then mine=.false; end
      if \mine & handsOn then self~handOn(c); else self~system(c,"DATE")
    end
    when "CHKOBJ" then self~system(c,"OBJ OBJTYPE")
    when "" then nop                           /* a label alone on its line */
    when "RETURN" then self~emit("RTX *;")
    when "SNDPGMMSG" then self~send(c)
    when "CALLSUBR" then self~callSubroutine(c)
    when "RTNSUBR" then self~leaveSubroutine(c)
    when "DCL" then call fault "BAD_DIRECTIVE","DCL stands behind another command","Declarations stand right behind PGM."
    when "MONMSG" then call fault "BAD_DIRECTIVE","MONMSG belongs to no command here"
    when "ENDDO","ENDSELECT","ELSE","WHEN","OTHERWISE","ENDSUBR","PGM","ENDPGM","SUBR" then call fault "BAD_DIRECTIVE",c~verb "stands where it cannot stand"
    otherwise
      if self~handedOn(c~verb) then self~handOn(c)
      else call fault "NOT_MODELLED","the command" c~verb,"Modelled:" .ClTranslator~commandList". With the line /* HOSTCMD */ in the source, other commands go to the commander of the host while the program runs."
  end
::method block private                     /* up to ENDDO */
  expose line
  use arg end,c
  from=line
  do forever
    v=self~peek; if v=="" | v=="ENDPGM" | v=="SUBR" then do; line=from; call fault "BAD_DIRECTIVE",c~verb "has no" end; end
    x=self~next; if x~verb==end then do; self~labelled(x); return; end
    self~statement(x)
  end
::method doIf private
  expose line note
  use arg c
  d=self~parametersOf(c,"COND THEN"); no=self~fresh("@"); self~test(self~need(d,"COND",c),no)
  if d["THEN"]\==.nil then self~inner(d["THEN"])
  if self~peek\=="ELSE" then do; self~place(no); return; end
  e=self~next; end=self~fresh("@"); self~emit("B" end";"); self~place(no); note=e~line e~text; x=self~parametersOf(e,"CMD")["CMD"]
  if x\==.nil then self~inner(x)
  self~place(end)
::method inner private                     /* a command in THEN, CMD or EXEC */
  use arg t
  self~statement(self~nested(t),.true)
::method select private
  expose line note
  use arg c
  end=self~fresh("@"); from=line; other=.false; any=.false
  do forever
    v=self~peek; if v=="" then do; line=from; call fault "BAD_DIRECTIVE","SELECT has no ENDSELECT"; end
    x=self~next; if x~verb=="ENDSELECT" then leave
    if other then call fault "BAD_DIRECTIVE",x~verb "stands behind OTHERWISE"
    note=x~line x~text; self~newCommand
    if x~verb=="WHEN" then do; any=.true; d=self~parametersOf(x,"COND THEN"); no=self~fresh("@"); self~test(self~need(d,"COND",x),no); if d["THEN"]\==.nil then self~inner(d["THEN"]); self~emit("B" end";"); self~place(no); end
    else if x~verb=="OTHERWISE" then do; other=.true; t=self~parametersOf(x,"CMD")["CMD"]; if t\==.nil then self~inner(t); end
    else call fault "BAD_DIRECTIVE",x~verb "stands in SELECT without WHEN"
  end
  if \any then call fault "BAD_DIRECTIVE","SELECT has no WHEN"
  self~place(end)
::method doFor private
  expose vars loops line
  use arg c
  d=self~parametersOf(c,"VAR FROM TO BY"); v=vars[self~need(d,"VAR",c)~upper]; if v==.nil then call fault "UNDEFINED_LABEL",d["VAR"] "is not declared"
  if wordpos(v~type,"*INT *UINT")=0 then call fault "BAD_OPERAND","DOFOR counts with" v~name", which is" v~type,"*INT or *UINT."
  by=d["BY"]; if by==.nil then by=1; if \by~datatype("W") then call fault "BAD_OPERAND","BY("by") is no whole constant"; if by=0 then call fault "BAD_OPERAND","BY(0) would never end"
  test=self~fresh("@"); again=self~fresh("@"); out=self~fresh("@"); loops~append(.array~of(again,out,c~labels))
  self~emit("CPYNV" v~name"," self~number(self~need(d,"FROM",c))~text";"); self~place(test)
  self~emit("CMPNV(B)" v~name"," self~number(self~need(d,"TO",c))~text "/" word("LO HI",1+(by>0))"("out");")
  self~block("ENDDO",c); self~place(again); self~emit("ADDN(S)" v~name"," by";"); self~emit("B" test";"); self~place(out); loops~delete(loops~items)
/* ---- routines inside the program ---- */
::method subroutine private
  expose line note inSub subs decls resume
  c=self~next; name=self~need(self~parametersOf(c,"SUBR"),"SUBR",c)~upper
  if inSub=="" then self~emit("RTX *;")
  if subs[name]\==.nil then if subs[name]=0 then call fault "LABEL_TWICE","there are two routines" name
  if subs[name]==.nil then self~knownSubroutine(name,0); subs[name]=0; inSub=name
  note=c~line c~text; self~emit("ENTRY $S."name "INT;"); from=line
  do forever
    v=self~peek; if v=="" | v=="ENDPGM" | v=="SUBR" then do; line=from; call fault "BAD_DIRECTIVE","SUBR" name "has no ENDSUBR"; end
    x=self~next; if x~verb=="ENDSUBR" then leave
    self~statement(x)
  end
  self~labelled(x)
  if self~parametersOf(x,"RTNVAL")["RTNVAL"]\==.nil then call fault "NOT_MODELLED","ENDSUBR with RTNVAL"
  note=x~line x~text; self~emit("B $R."name";")
::method knownSubroutine private
  expose subs decls
  use arg name,line
  subs[name]=line; decls~append("DCL INSPTR $R."name";")
::method callSubroutine private
  expose subs line
  use arg c
  name=self~need(self~parametersOf(c,"SUBR"),"SUBR",c)~upper
  if subs[name]==.nil then self~knownSubroutine(name,line)
  self~emit("CALLI $S."name", *, $R."name";")
::method leaveSubroutine private
  expose inSub
  use arg c
  if inSub=="" then call fault "BAD_DIRECTIVE","RTNSUBR stands outside of a routine"
  if self~parametersOf(c,"RTNVAL")["RTNVAL"]\==.nil then call fault "NOT_MODELLED","RTNSUBR with RTNVAL"
  self~emit("B $R."inSub";")
/* ---- CHGVAR ---- */
::method chgvar private
  expose vars
  use arg c
  d=self~parametersOf(c,"VAR VALUE"); to=self~need(d,"VAR",c); t=self~need(d,"VALUE",c)
  if to~left(1)=="%" then do
    x=self~expression(to,.true); if x~kind=="N" then call fault "NOT_MODELLED","CHGVAR into" to,"Modelled: a variable, and %SST of one."
    v=self~expression(t); self~intoText(x~text,x~max*(x~len==""),v); return
  end
  v=vars[to~upper]; if v==.nil then call fault "UNDEFINED_LABEL",to "is not declared"
  x=self~expression(t)
  select case v~type
    when "*CHAR" then self~intoText(v~name,v~length,x)
    when "*LGL" then do
      if x~kind=="N" | x~kind=="C" & (x~constant==.nil | wordpos(x~constant,"0 1")=0) then call fault "BAD_OPERAND","CHGVAR gives" v~name", which is logical, the value" t,"'0', '1', a logical variable or a comparison."
      self~emit("CPYBLA" v~name"," x~text";")
    end
    otherwise do
      if x~kind=="L" then call fault "BAD_OPERAND","CHGVAR gives" v~name", which is a number, a logical value"
      if x~kind=="C" then do; x=self~textToNumber(x); self~emit("CPYNV"word("(R)",1+(v~type=="*DEC")) v~name"," x~text";"); end      /* IBM: rounded for an integer, cut off for *DEC */
      else self~emit("CPYNV" v~name"," x~text";")
    end
  end
::method intoText private                  /* a value into characters */
  expose decls line
  use arg to,n,x
  if x~kind\=="N" then do; self~emit("CPYBLAP" to"," x~text', " ";'); return; end
  if n=0 then call fault "NOT_MODELLED","puts a number into a part of a string whose length is not a constant"
  if x~decimals==.nil then call fault "NOT_MODELLED","puts the result of a division into characters","Put it into a decimal variable first; that says how many decimal places there are."
  q=x~decimals; i=n-q; if q>0 then i=i-1
  if i<0 then call fault "SIZE","a number with" q "decimal places and its point does not fit into" n "character(s)"
  d=min(31,i+q); i2=d-q; if i2<0 then call fault "NOT_MODELLED","a number with" q "decimal places into characters"
  z="$Z"d"."q; self~once(z,"DCL DD" z "ZND("d","q") AUTO;"); self~once(z"C","DCL DD" z"C CHAR("d") DEF("z");")
  plus=self~fresh("@")
  self~emit("EXTRMAG" z"," x~text";")
  if i>i2 then self~emit("CPYBREP" to', "0";')
  if i2>0 then self~emit("CPYBLA" self~part(to,i-i2+1,i2)"," z"C(1:"i2");")
  if q>0 then do; self~emit("CPYBLA" self~part(to,i+1,1)', ".";'); self~emit("CPYBLA" self~part(to,i+2,q)"," z"C("i2+1":"q");"); end
  if x~positive then return
  self~emit("CMPNV(B)" x~text", 0 / NLO("plus");")
  if i=0 then self~message("CPF0819","*",0)
  else do; ok=self~fresh("@"); self~emit("CMPBLA(B)" self~part(to,1,1)', "0" / EQ('ok");"); self~message("CPF0819","*",0); self~place(ok); self~emit("CPYBLA" self~part(to,1,1)', "-";'); end
  self~place(plus)
::method part private                      /* a part of a variable, or of a part of it with constant places */
  use arg to,from,n
  if to~pos("(")=0 then return to"("from":"n")"
  parse var to v "(" f ":" l ")"
  if f~datatype("W") then return v"("f+from-1":"n")"
  b=self~fresh("$B"); self~emit("ADDN" b"," f"," from-1";"); return v"("||b":"n")"
::method once private
  expose numbered decls
  use arg name,t
  if numbered["d"name]==.nil then do; numbered["d"name]=1; decls~append(t); end
::method textToNumber private              /* IBM: digits, one point or comma, a sign right before them; blanks before and behind; blank is 0 */
  use arg x
  if x~constant\==.nil then do
    t=x~constant~strip~changestr(",","."); if t=="" then t=0
    u=t; if "+-"~pos(u~left(1))>0 then u=u~substr(2)
    if u~verify("0123456789.")>0 | \u~datatype("N") then call fault "CONVERSION","'"||x~constant"' is no number","On the machine CPF0818 comes."
    return .ClValue~number("P'"t~format"'",self~decimalsOf(t))
  end
  r=self~fresh("$N"); l=self~fresh("$B"); p=self~fresh("$B"); bad=self~fresh("@"); empty=self~fresh("@"); ok=self~fresh("@"); dot=self~fresh("@"); v=x~text
  if v~pos("(")>0 | v~left(2)\=="$C" & x~len\=="" then do; h=self~fresh("$C",x~max); self~emit("CPYBLAP" h"," v', " ";'); v=h; end
  self~emit("CPYNV" r", 0;"); self~emit("TRIML" l"," v', " ";'); self~emit("CMPNV(B)" l", 0 / EQ("ok");")
  self~emit("VERIFY(B)" p"," v', " +-.,0123456789" / POS('bad");")
  self~emit("CMPBLA(B)" v"("l':1), "+" / EQ('bad");"); self~emit("CMPBLA(B)" v"("l':1), "-" / EQ('bad");")
  if x~max>1 then do; self~emit("SCAN(B)" p"," v', "+ " / POS('bad");"); self~emit("SCAN(B)" p"," v', "- " / POS('bad");"); end
  self~once("$TWO","DCL DD $TWO(2) BIN(2) AUTO;")
  self~emit("SCAN $TWO," v', ".";'); self~emit("CMPNV(B) $TWO(2), 0 / HI("bad");"); self~emit("SCAN $TWO," v', ",";'); self~emit("CMPNV(B) $TWO(2), 0 / HI("bad");")
  self~emit("CMPNV(B) $TWO(1), 0 / EQ("dot");")
  self~emit("CVTEFN" r"," v"(1:"l"), X'00016B';"); self~emit("B" ok";")
  self~place(dot); self~emit("CVTEFN" r"," v"(1:"l"), X'00014B';"); self~emit("B" ok";")
  self~place(bad); self~message("CPF0818","*",0); self~place(ok)
  return .ClValue~number(r,9)
::method decimalsOf private
  use arg t
  p=t~pos("."); if p=0 then return 0
  return t~length-p
/* ---- calls ---- */
::method doCall private
  expose programs decls lists calls vars
  use arg c
  d=self~parametersOf(c,"PGM PARM"); p=self~need(d,"PGM",c)~upper; if p~pos("/")>0 then p=p~substr(p~lastPos("/")+1); if p~left(1)=="'" then p=self~literal(p)[2]~strip
  calls=calls+1; args=.array~new; n=0
  if d["PARM"]\==.nil then do a over self~itemsOf(d["PARM"])
    n=n+1
    if a~left(1)=="&" then do; if vars[a~upper]==.nil then call fault "UNDEFINED_LABEL",a "is not declared"; args~append(a~upper); iterate; end
    if a~left(1)=="(" | a~left(1)=="%" then call fault "NOT_MODELLED","CALL passes the expression" a,"Put it into a variable first."
    if a~length=1 & a~verify("+-*/=<>|&")=0 then call fault "NOT_MODELLED","CALL passes the expression" d["PARM"],"Put it into a variable first."
    x=self~literal(a); t="$A"calls"."n
    if x[1]=="N" then do; decls~append("DCL DD" t "PKD(15,5) AUTO;"); self~emit("CPYNV" t", P'"||x[2]"';"); end      /* IBM: numbers are passed as decimal 15 5, characters in at least 32 bytes */
    else if x[1]=="X" then do; decls~append("DCL DD" t "CHAR("max(32,x[2]~length%2)") AUTO;"); self~emit("CPYBLAP" t", X'"||x[2]~upper||"'"', " ";'); end      /* a hexadecimal literal: its bytes, and blanks behind them */
    else do; decls~append("DCL DD" t "CHAR("max(32,x[2]~length)") AUTO;"); self~emit("CPYBLAP" t"," self~quoted(x[2])', " ";'); end
    args~append(t)
  end
  list="*"; if args~items>0 then do; list="$ARGS"calls; lists~append("DCL OL" list "("args~toString("L",", ")") ARG;"); end
  if p~left(1)=="&" then do                    /* the name is in a variable */
    v=vars[p]; if v==.nil then call fault "UNDEFINED_LABEL",p "is not declared"; if v~type\=="*CHAR" then call fault "BAD_OPERAND","CALL takes the name of a program from" p", which is" v~type
    self~once("$NAME","DCL DD $NAME CHAR(34) AUTO;"); self~once("$CALLED","DCL SYSPTR $CALLED;")
    self~emit("CPYBREP $NAME, X'00';"); self~emit("CPYBLA $NAME(1:2), X'0201';"); self~emit("CPYBLAP $NAME(3:30)," p', " ";'); self~emit("RSLVSP $CALLED, $NAME, *, *;"); self~emit("CALLX $CALLED," list", *;"); return
  end
  if p~length>10 | p=="" then call fault "BAD_OPERAND","'"p"' is no name of a program"
  self~program(p); self~emit("CALLX .P."p"," list", *;")
::method program private
  expose programs decls
  use arg p
  if programs[p]==.nil then do; programs[p]=1; decls~append('DCL SYSPTR .P.'p 'INIT("'p'", TYPE(PGM));'); end
::method system private                    /* a command that the system carries out: its text, with the values of the variables, goes to QCMDEXC */
  expose vars lists
  use arg c,names
  d=self~parametersOf(c,names); now=.nil; t=c~verb; trim=.false
  do n over names~makearray(" ")
    if d[n]==.nil then iterate
    p=d[n]; quoted=(n=="TEXT" & p~left(1)=="&"); t=t n"("; if quoted then t=t"'"; i=1; quote=.false
    do while i<=p~length
      ch=p~subchar(i); if ch=="'" then quote=\quote
      if ch\=="&" | quote then do; t=t||ch; i=i+1; iterate; end
      j=i+1; do while j<=p~length; if " /()'"~pos(p~subchar(j))>0 then leave; j=j+1; end
      v=p~substr(i,j-i)~upper; i=j; o=vars[v]; if o==.nil then call fault "UNDEFINED_LABEL",v "is not declared"
      now=self~piece(now,t,trim); if o~type=="*CHAR" then x=.ClValue~characters(o~name,o~length); else x=self~shown(self~value(.array~of("V",v)))
      if x~len=="" & o~type\=="*CHAR" then nop; now=self~joined(now,"*CAT",x); t=""; trim=.true
    end
    if quoted then t=t"'"; t=t")"
  end
  now=self~piece(now,t,trim); self~program("QCMDEXC"); self~once("$CMD","DCL DD $CMD CHAR(512) AUTO;"); self~once("$CMDLEN","DCL DD $CMDLEN PKD(15,5) AUTO;")
  if now~max>512 then call fault "NOT_MODELLED","a command of" now~max "characters; 512 are the most here"
  self~emit("CPYBLAP $CMD," now~text', " ";'); if now~len=="" then self~emit("CPYNV $CMDLEN," now~max";"); else self~emit("CPYNV $CMDLEN," now~len";")
  if self~first("$COMMAND") then lists~append("DCL OL $COMMAND ($CMD, $CMDLEN) ARG;")
  self~emit("CALLX .P.QCMDEXC, $COMMAND, *;")
::method handedOn private                  /* is this a command for the host? */
  expose handsOn
  use arg verb
  if \handsOn | verb=="" then return .false
  return wordpos(verb,.ClTranslator~commandList)=0 & verb~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")=0
/* A command that is not modelled here, when the source allows it with the line HOSTCMD: its text, with the values of the variables, goes to
 * QCMDEXC, and that gives it to the commander of the host.  A parameter that is one variable alone, as RTNVAR(&X), can get a value back. */
::method handOn private
  expose vars lists
  use arg c
  now=.nil; t=c~verb" "; trim=.false; p=c~rest~strip; i=1; quote=.false; back=.array~new
  do item over self~itemsOf(c~rest)
    parse var item w "(" v ")" r; w=w~upper
    if w\=="" & r=="" & v~left(1)=="&" & v~verify("()' /","M")=0 & item~right(1)==")" & w~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")=0 then do
      if w~length>10 then call fault "BAD_OPERAND",c~verb "has the parameter" w", and a name has 10 characters at most"; back~append(.array~of(w,v~upper))
    end
  end
  do while i<=p~length
    ch=p~subchar(i); if ch=="'" then quote=\quote
    if ch\=="&" | quote then do; t=t||ch; i=i+1; iterate; end
    j=i+1; do while j<=p~length; if " /()'"~pos(p~subchar(j))>0 then leave; j=j+1; end
    v=p~substr(i,j-i)~upper; o=vars[v]; if o==.nil then call fault "UNDEFINED_LABEL",v "is not declared"
    alone=.false; if i>1 then alone=(p~subchar(i-1)=="(" & p~subchar(j)==")")
    long=(alone & o~type=="*CHAR" & o~length>10); i=j        /* a text, not a name: it goes in apostrophes */
    if long then t=t"'"
    now=self~piece(now,t,trim); if o~type=="*CHAR" then x=.ClValue~characters(o~name,o~length); else x=self~shown(self~value(.array~of("V",v)))
    now=self~joined(now,"*CAT",x); t=""; if long then t="'"; trim=.true
  end
  now=self~piece(now,t,trim); self~program("QCMDEXC"); self~once("$CMD","DCL DD $CMD CHAR(512) AUTO;"); self~once("$CMDLEN","DCL DD $CMDLEN PKD(15,5) AUTO;")
  if now~max>512 then call fault "NOT_MODELLED","a command of" now~max "characters; 512 are the most here"
  self~emit("CPYBLAP $CMD," now~text', " ";'); if now~len=="" then self~emit("CPYNV $CMDLEN," now~max";"); else self~emit("CPYNV $CMDLEN," now~len";")
  if self~first("$COMMAND") then lists~append("DCL OL $COMMAND ($CMD, $CMDLEN) ARG;")
  self~emit("CALLX .P.QCMDEXC, $COMMAND, *;")
  if back~items=0 then return
  self~program("MICMDVAL"); self~once("$CVN","DCL DD $CVN CHAR(10) AUTO;"); self~once("$CVB","DCL DD $CVB CHAR(512) AUTO;"); self~once("$CVT","DCL DD $CVT CHAR(32) DEF($CVB) POS(1);")
  self~once("$CVL","DCL DD $CVL BIN(4) AUTO;"); self~once("$CVS","DCL DD $CVS BIN(4) AUTO;"); if self~first("$CMDVAL") then lists~append("DCL OL $CMDVAL ($CVN, $CVB, $CVL, $CVS) ARG;")
  do b over back
    o=vars[b[2]]; skip=self~fresh("@")
    self~emit('CPYBLAP $CVN, "'||b[1]'", " ";'); self~emit('CPYBREP $CVB, " ";'); self~emit("CALLX .P.MICMDVAL, $CMDVAL, *;"); self~emit("CMPNV(B) $CVS, 0 / NEQ("skip");")
    select case o~type
      when "*CHAR" then self~emit('CPYBLAP' o~name', $CVB, " ";')
      when "*LGL" then self~emit("CPYBLA" o~name", $CVB(1:1);")
      otherwise do; n=self~textToNumber(.ClValue~characters("$CVT",32)); self~emit("CPYNV"word("(R)",1+(o~type=="*DEC")) o~name"," n~text";"); end
    end
    self~place(skip)
  end
::method piece private                     /* more text behind what there is; the blanks at the end of a variable go */
  use arg now,t,trim
  if t=="" then return now
  x=.ClValue~characters(self~quoted(t),t~length); x~constant=t
  if now==.nil then return x
  return self~joined(now,word("*CAT *TCAT",1+trim),x)
::method first private
  expose numbered
  use arg name
  if numbered["d"name]\==.nil then return .false
  numbered["d"name]=1; return .true
::method shown private                     /* %CHAR: a number without leading zeros, its sign in front; .50 has no zero before the point, as IBM's own compilers do it */
  use arg x
  if x~kind\=="N" then return x
  if x~decimals==.nil then call fault "NOT_MODELLED","%CHAR of the result of a division","Put it into a decimal variable first; that says how many decimal places there are."
  q=x~decimals; if q>9 then call fault "NOT_MODELLED","%CHAR of a number with" q "decimal places"
  z="$E."q; self~once(z,"DCL DD" z "PKD(31,"q") AUTO;"); n=32+(q>0); r=self~fresh("$C",n); p=self~fresh("$B"); l=self~fresh("$B")
  m="B140AE60AEB2"copies("B2",30-q); if q=0 then m=m"AA"; else m=m"B2B34BAE"copies("AA",q)
  self~emit("CPYNV" z"," x~text";"); self~emit("EDIT" r"(1:"n")," z", X'"m"';"); self~emit("VERIFY" p"," r"(1:"n')," ";'); self~emit("SUBN" l"," n+1"," p";")
  v=.ClValue~characters(r"("||p":"l")",n); v~len=l; return v
/* ---- messages ---- */
::method areas private                     /* the parameters of QMHSNDPM */
  expose messages decls lists
  if messages then return
  messages=.true; self~program("QMHSNDPM")
  do x over .array~of('ID CHAR(7)','FILE CHAR(20)','TEXT CHAR(512)','SIZE BIN(4)','TYPE CHAR(10)','TO CHAR(10)','UP BIN(4)','KEY CHAR(4)','ERR BIN(4)')
    parse var x n t; if n=="ERR" then t=t "AUTO INIT(0)"; else t=t "AUTO"; decls~append("DCL DD $M."n t";")
  end
  lists~append("DCL OL $MESSAGE ($M.ID, $M.FILE, $M.TEXT, $M.SIZE, $M.TYPE, $M.TO, $M.UP, $M.KEY, $M.ERR) ARG;")
::method message private                   /* an escape message that a command of the system would send */
  use arg id,to,up
  self~areas
  self~emit('CPYBLA $M.ID, "'id'";'); self~emit('CPYBLAP $M.FILE, "QCPFMSG   *LIBL", " ";'); self~emit('CPYBREP $M.TEXT, " ";'); self~emit("CPYNV $M.SIZE, 0;")
  self~emit('CPYBLAP $M.TYPE, "*ESCAPE", " ";'); self~emit('CPYBLAP $M.TO, "'to'", " ";'); self~emit("CPYNV $M.UP," up";"); self~emit("CALLX .P.QMHSNDPM, $MESSAGE, *;")
::method send private
  use arg c
  d=self~parametersOf(c,"MSG MSGID MSGF MSGDTA TOPGMQ MSGTYPE"); self~areas
  if (d["MSG"]==.nil)=(d["MSGID"]==.nil) then call fault "BAD_OPERAND","SNDPGMMSG takes MSG, or MSGID with MSGF"
  if d["MSGID"]\==.nil then if d["MSGF"]==.nil then call fault "BAD_OPERAND","SNDPGMMSG with MSGID needs MSGF"
  id=d["MSGID"]; if id==.nil then id="' '"; text=d["MSG"]; if text==.nil then text=d["MSGDTA"]
  if text==.nil then text="' '"
  x=self~text(text); if x~max>512 then call fault "NOT_MODELLED","a message of" x~max "characters; 512 are the most here"
  self~emit('CPYBLAP $M.TEXT,' x~text', " ";')
  if x~len=="" then self~emit("CPYNV $M.SIZE," x~max";"); else self~emit("CPYNV $M.SIZE," x~len";")
  self~emit('CPYBLAP $M.ID,' self~text(id)~text', " ";')
  f=d["MSGF"]; if f==.nil then f=" "; if f~pos("/")>0 then parse var f lib "/" f; self~emit("CPYBLAP $M.FILE," self~quoted(f~upper)', " ";')
  type=d["MSGTYPE"]; if type==.nil then type="*INFO"; self~emit('CPYBLAP $M.TYPE,' self~text(type)~text', " ";')
  to=d["TOPGMQ"]; if to==.nil then to="*PRV"; to=to~upper
  select
    when to~word(1)=="*PRV" & wordpos(to~word(2),"* ")>0 | to=="*PRV" then do; q="*"; up=1; end
    when to=="*SAME" | to=="*SAME *" then do; q="*"; up=0; end
    when to=="*EXT" then do; q="*EXT"; up=0; end
    when wordpos(to~word(1),"*PRV *SAME")>0 & to~words>1 then do      /* (*SAME (NAME)): the queue of the newest invocation of that program; *PRV: of the one before it */
      entry=to~subword(2)~strip; if entry~left(1)=="(" & entry~right(1)==")" then entry=entry~substr(2,entry~length-2)~strip; up=(to~word(1)=="*PRV"); q=""
      if entry=="*" | entry=="*PGMBDY" then q="*"; else if entry~words\=1 | entry~left(1)=="*" then call fault "NOT_MODELLED","SNDPGMMSG with TOPGMQ("to")","Modelled: *PRV, *SAME and *EXT, and behind the first two *, *PGMBDY or the name of a program."
      if q=="" then self~emit("CPYBLAP $M.TO," self~text(entry)~text', " ";')
    end
    otherwise call fault "NOT_MODELLED","SNDPGMMSG with TOPGMQ("to")","Modelled: *PRV, *SAME and *EXT."
  end
  if q\=="" then self~emit('CPYBLAP $M.TO, "'q'", " ";'); self~emit("CPYNV $M.UP," up";"); self~emit("CALLX .P.QMHSNDPM, $MESSAGE, *;")
/* ---- MONMSG ---- */
::method identifiers private               /* MSGID -> an array of (compare value, numbers), and whether a function check belongs to it */
  use arg t
  sets=.directory~new; all=.false
  do id over self~itemsOf(t)
    id=id~upper; if id~length\=7 | \id~right(4)~datatype("X") | id~left(1)~datatype("U")=0 then call fault "BAD_OPERAND","MONMSG:" id "is no message identifier"
    p=id~left(3); h=id~right(4); if p=="MCH" then h=d2x(h~left(2),2)d2x(h~right(2),2)
    if wordpos(id,"CPF9999 CPF9900 CPF0000")>0 then all=.true
    if id=="CPF9999" then iterate
    if sets[p]==.nil then sets[p]=.array~new; sets[p]~append(h)
  end
  return .array~of(sets,all)
::method monitorsFor private               /* the declarations -> their names */
  expose monitorsA monitorsB counted
  use arg t,to,how
  if \counted~datatype("W") then counted=0
  x=self~identifiers(t); names=.array~new
  do p over x[1]~allIndexes~sort
    l=x[1][p]; do k=1 to l~items by 5
      counted=counted+1; n="$MON"counted; names~append(n); h=""; do j=k to min(k+4,l~items); h=h", H'"l[j]"'"; end
      monitorsA~append("DCL EXCM" n "EXCID("h~substr(3)') CV("'p'") BP('to")" how";")
    end
  end
  if x[2] then do; counted=counted+1; n="$MON"counted; names~append(n); monitorsB~append("DCL EXCM" n "EXCID(H'0000') BP("to")" how";"); end
  return names
::method watched private                   /* a command, and the MONMSG commands behind it */
  expose note line handling
  use arg c,watched
  end=self~fresh("@"); on=.array~new; mine=.array~new
  do w over watched
    line=w~line; d=self~parametersOf(w,"MSGID CMPDTA EXEC"); if d["CMPDTA"]\==.nil then call fault "NOT_MODELLED","MONMSG with CMPDTA"
    h=self~fresh("@"); names=self~monitorsFor(self~need(d,"MSGID",w),h,"SKP"); on~appendAll(names); mine~append(.array~of(h,w,d["EXEC"]))
  end
  line=c~line; do n over on; self~emit("MODEXCPD" n", X'A000', X'01';"); end
  self~one(c); line=c~line
  do n over on; self~emit("MODEXCPD" n", X'2000', X'01';"); end
  self~emit("B" end";")
  do m over mine
    line=m[2]~line; self~place(m[1]); note=line m[2]~text; do n over on; self~emit("MODEXCPD" n", X'2000', X'01';"); end
    if m[3]\==.nil then self~inner(m[3])
    self~emit("B" end";")
  end
  self~place(end)
::method programMonitor private
  expose later resumed
  use arg c,k
  if k=1 then later=.array~new
  d=self~parametersOf(c,"MSGID CMPDTA EXEC"); if d["CMPDTA"]\==.nil then call fault "NOT_MODELLED","MONMSG with CMPDTA"
  if d["EXEC"]==.nil then to="$GOON"
  else do; g=self~nested(d["EXEC"]); if g~verb\=="GOTO" then call fault "BAD_DIRECTIVE","MONMSG for the whole program can only do GOTO, not" g~verb; to=self~jump(self~need(self~parametersOf(g,"CMDLBL"),"CMDLBL",g)); end
  self~monitorsFor(self~need(d,"MSGID",c),to,"IMD")
::method resumePoint private               /* a monitor for the whole program without EXEC goes on with the next command */
  expose resumes
  self~once("$NEXT","DCL INSPTR $NEXT;")
  if \resumes~datatype("W") then resumes=0
  if resumes>0 then self~place("$G"resumes); resumes=resumes+1; self~emit("SETIP $NEXT, $G"resumes";")
::method handlers private
  expose resume resumes
  if \resume then return
  if \resumes~datatype("W") then return
  self~place("$G"resumes); self~emit("RTX *;"); self~place("$GOON"); self~emit("B $NEXT;")
/* ---- expressions ---- */
::method literal private                   /* 'text', X'..', a number, or a word -> array: C text, or N number */
  use arg t
  t=t~strip; u=t~upper
  if t~left(1)=="'" & t~right(1)=="'" & t~length>1 then return .array~of("C",t~substr(2,t~length-2)~changestr("''","'"))
  if u~left(2)=="X'" & t~right(1)=="'" then do; h=t~substr(3,t~length-3); if \h~datatype("X") | h~length//2=1 then call fault "BAD_OPERAND",t "is not pairs of hexadecimal digits"; return .array~of("X",h); end
  if t~datatype("N") & t~verify("+-0123456789.")=0 then return .array~of("N",t)
  return .array~of("C",u)
::method tokens private
  use arg t
  out=.array~new; i=1; n=t~length
  do while i<=n
    c=t~subchar(i); two=t~substr(i,2)
    select
      when c==" " then i=i+1
      when c=="'" | two~upper=="X'" then do
        j=i; if c\=="'" then j=i+1
        k=j+1; do forever; k=t~pos("'",k); if k=0 then call fault "BAD_OPERAND","a quote is not closed in" t; if t~subchar(k+1)=="'" then do; k=k+2; iterate; end; leave; end
        out~append("K"t~substr(i,k-i+1)); i=k+1
      end
      when c=="(" | c==")" then do; out~append(c); i=i+1; end
      when wordpos(two,"|| |> |< >= <= ¬= ¬> ¬<")>0 & two~pos(" ")=0 then do; out~append("O"word("*CAT *BCAT *TCAT *GE *LE *NE *NG *NL",wordpos(two,"|| |> |< >= <= ¬= ¬> ¬<"))); i=i+2; end
      when t~substr(i,2)=="¬" then do; r=t~substr(i+2,1); if "=><"~pos(r)>0 & r\=="" then do; out~append("O"word("*NE *NG *NL","=><"~pos(r))); i=i+3; end; else do; out~append("O*NOT"); i=i+2; end; end      /* the sign has two bytes in UTF-8 */
      when "=<>+/|"~pos(c)>0 then do; out~append("O"word("*EQ *LT *GT + / *OR","=<>+/|"~pos(c))); i=i+1; end
      when c=="-" then do; out~append("O-"); i=i+1; end
      when c=="&" & t~subchar(i+1)~upper~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ$#@")>0 then do; out~append("O*AND"); i=i+1; end
      when c=="*" & t~subchar(i+1)~upper~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ")>0 then do; out~append("O*"); i=i+1; end
      otherwise do
        j=i+1; do while j<=n; if " ()'=<>+-/|"~pos(t~subchar(j))>0 then leave; j=j+1; end
        w=t~substr(i,j-i); u=w~upper; i=j
        if wordpos(u,"*CAT *BCAT *TCAT *EQ *GT *LT *GE *LE *NE *NG *NL *AND *OR *NOT")>0 then out~append("O"u)
        else if c=="&" then out~append("V"u)
        else if c=="%" then out~append("F"u)
        else out~append("K"w)
      end
    end
  end
  return out
::method expression private                /* text -> a value; the code that works it out is emitted */
  expose toks tp
  use arg t,receiver=.false
  if t=="" then call fault "BAD_OPERAND","an expression is missing"
  toks=self~tokens(t); tp=1; tree=self~parse(1)
  if tp<=toks~items then call fault "BAD_OPERAND","'"toks[tp]~substr(1+("OVFK"~pos(toks[tp]~left(1))>0))"' is not understood in" t
  return self~value(tree,receiver)
::method parse private                     /* 1 *OR, 2 *AND, 3 comparisons, 4 *CAT, 5 + -, 6 * /, 7 signs and *NOT */
  expose toks tp
  use arg level
  if level=7 then do
    k=toks[tp]; if k==.nil then call fault "BAD_OPERAND","an expression ends too early"
    if k=="O*NOT" | k=="O-" | k=="O+" then do; tp=tp+1; return .array~of(k~substr(2),self~parse(7)); end
    tp=tp+1
    if k=="(" then do; x=self~parse(1); if toks[tp]\==")" then call fault "BAD_OPERAND","a ) is missing in an expression"; tp=tp+1; return x; end
    if k~left(1)=="F" then do
      if toks[tp]\=="(" then call fault "BAD_OPERAND",k~substr(2) "needs ( and )"
      tp=tp+1; a=.array~of("F",k~substr(2)); do while toks[tp]\==")"; if toks[tp]==.nil then call fault "BAD_OPERAND","a ) is missing behind" k~substr(2); a~append(self~parse(5)); end; tp=tp+1; return a
    end
    if k~left(1)=="V" | k~left(1)=="K" then return .array~of(k~left(1),k~substr(2))
    call fault "BAD_OPERAND","an operand is missing before" k~substr(1+(k~left(1)=="O"))
  end
  ops=word("*OR|*AND|*EQ_*GT_*LT_*GE_*LE_*NE_*NG_*NL|*CAT_*BCAT_*TCAT|+_-|*_/"~translate(" ","|"),level)~translate(" ","_")
  x=self~parse(level+1)
  do forever
    k=toks[tp]; if k==.nil then return x
    if k~left(1)\=="O" | wordpos(k~substr(2),ops)=0 then return x
    tp=tp+1; x=.array~of(k~substr(2),x,self~parse(level+1))
  end
::method value private
  expose vars
  use arg x,receiver=.false
  select
    when x[1]=="K" then do
      l=self~literal(x[2])
      if l[1]=="N" then do; v=.ClValue~number("P'"l[2]~format"'",self~decimalsOf(l[2])); v~constant=l[2]; v~positive=(l[2]>=0); return v; end
      if l[1]=="X" then return .ClValue~characters("X'"l[2]"'",l[2]~length/2)
      v=.ClValue~characters(self~quoted(l[2]),max(1,l[2]~length)); v~constant=l[2]; return v
    end
    when x[1]=="V" then do
      o=vars[x[2]]; if o==.nil then call fault "UNDEFINED_LABEL",x[2] "is not declared","DCL VAR("||x[2]") TYPE(*CHAR) LEN(10)"
      if o~type=="*CHAR" then return .ClValue~characters(o~name,o~length)
      if o~type=="*LGL" then return .ClValue~logical(o~name)
      v=.ClValue~number(o~name,o~decimals); v~positive=(o~type=="*UINT"); return v
    end
    when x[1]=="F" then return self~builtIn(x,receiver)
    when x~items=2 then do
      v=self~value(x[2])
      if x[1]=="*NOT" then do; if v~kind=="C" then if wordpos(v~constant,"0 1")>0 then v~kind="L"; if v~kind\=="L" then call fault "BAD_OPERAND","*NOT stands before something that is not logical"; r=self~fresh("$L"); self~emit("XOR" r"," v~text", X'01';"); return .ClValue~logical(r); end
      if v~kind\=="N" then call fault "BAD_OPERAND","the sign" x[1] "stands before something that is no number"
      if x[1]=="+" then return v
      if v~constant\==.nil then do; w=.ClValue~number("P'"||(-v~constant)"'",v~decimals); w~constant=-v~constant; return w; end
      r=self~fresh("$N"); self~emit("NEG" r"," v~text";"); return .ClValue~number(r,v~decimals)
    end
    when wordpos(x[1],"+ - * /")>0 then do
      a=self~value(x[2]); b=self~value(x[3])
      do v over .array~of(a,b); if v~kind\=="N" then call fault "BAD_OPERAND","calculates ("||x[1]") with something that is no number:" v~text,"Put characters into a decimal variable first."; end
      r=self~fresh("$N"); self~emit(word("ADDN SUBN MULT DIV",wordpos(x[1],"+ - * /")) r"," a~text"," b~text";")
      q=max(a~decimals,b~decimals); if x[1]=="*" then q=a~decimals+b~decimals; if x[1]=="/" then q=.nil; if a~decimals==.nil | b~decimals==.nil then q=.nil
      return .ClValue~number(r,q)
    end
    when wordpos(x[1],"*CAT *BCAT *TCAT")>0 then return self~joined(self~value(x[2]),x[1],self~value(x[3]))
    when wordpos(x[1],"*AND *OR")>0 then do
      a=self~value(x[2]); b=self~value(x[3]); do v over .array~of(a,b); if v~kind=="C" then if wordpos(v~constant,"0 1")>0 then v~kind="L"; if v~kind\=="L" then call fault "BAD_OPERAND",x[1] "joins something that is not logical:" v~text,"((&A=1)" x[1] "(&B=1))"; end
      r=self~fresh("$L"); self~emit(x[1]~substr(2) r"," a~text"," b~text";"); return .ClValue~logical(r)
    end
    otherwise do; r=self~fresh("$L"); self~compare(x,"I",r); return .ClValue~logical(r); end
  end
::method compare private                   /* how: B with the label for "true" or "false", I with the logical variable that gets the answer */
  use arg x,how,to,false=.false
  a=self~value(x[2]); b=self~value(x[3])
  k=wordpos(x[1],"*EQ *GT *LT *GE *LE *NE *NG *NL"); if k=0 then call fault "NOT_MODELLED","the operator" x[1]
  c=word("EQ HI LO NLO NHI NEQ NHI NLO",k); if false then c=word("NEQ NHI NLO LO HI EQ HI LO",k)
  if (a~kind=="N")\=(b~kind=="N") then call fault "BAD_OPERAND","compares a number with characters:" a~text "and" b~text,"Both must be numbers, or both characters."
  if a~kind=="N" then self~emit("CMPNV("how")" a~text"," b~text "/" c"("to");")
  else self~emit("CMPBLAP("how")" a~text"," b~text', " " /' c"("to");")
::method test private                      /* goes to the label when the condition is false */
  expose toks tp
  use arg t,no
  toks=self~tokens(t); tp=1; x=self~parse(1); if tp<=toks~items then call fault "BAD_OPERAND","'"toks[tp]~substr(2)"' is not understood in" t
  if wordpos(x[1],"*EQ *GT *LT *GE *LE *NE *NG *NL")>0 then do; self~compare(x,"B",no,.true); return; end
  v=self~value(x); if v~kind=="C" then if wordpos(v~constant,"0 1")>0 then v~kind="L"
  if v~kind\=="L" then call fault "BAD_OPERAND","the condition" t "is not logical","COND(&A *EQ 1), or a variable of TYPE(*LGL)."
  self~emit("CMPBLA(B)" v~text', "1" / NEQ('no");")
::method text private
  use arg t
  x=self~expression(t); if x~kind\=="C" then call fault "BAD_OPERAND","characters belong here, not" t
  return x
::method joined private                    /* *CAT; *TCAT without the blanks at the end of the first; *BCAT with one blank between */
  use arg a,op,b
  do v over .array~of(a,b); if v~kind=="L" then v~kind="C"; if v~kind=="N" then call fault "BAD_OPERAND",op "joins a number:" v~text,"Put the number into a variable of TYPE(*CHAR) first."; end
  gap=(op=="*BCAT"); r=self~fresh("$C",a~max+b~max+gap)
  self~emit("CPYBREP" r', " ";')
  if a~constant\==.nil & op\=="*CAT" then do; t=a~constant~strip("T"); a=.ClValue~characters(self~quoted(t),t~length); if t=="" then a~max=0; op="*CAT"; end
  if a~len=="" & op=="*CAT" then do
    if a~max>0 then self~emit("CPYBLA" r"," a~text";"); from=a~max+gap+1
    if b~len=="" then do; self~emit("CPYBLA" r"("from":"||b~max")," b~text";"); return .ClValue~characters(r,from-1+b~max); end
  end
  else do
    skip=self~fresh("@"); from=self~fresh("$B"); l=a~len; s=a~text
    if op\=="*CAT" then do; l=self~fresh("$B"); self~emit("TRIML" l"," s', " ";'); self~emit("CMPNV(B)" l", 0 / EQ("skip");"); end
    else self~emit("CMPNV(B)" l", 0 / EQ("skip");")
    self~emit("CPYBLA" r"(1:"l")," s";"); self~place(skip); self~emit("ADDN" from"," l"," gap+1";")
    end2=self~fresh("$B")
    if b~len=="" then do; self~emit("CPYBLA" r"("from":"||b~max")," b~text";"); self~emit("ADDN" end2"," from"," b~max-1";"); v=.ClValue~characters(r,a~max+b~max+gap); v~len=end2; return v; end
  end
  after=self~fresh("@"); end2=self~fresh("$B"); self~emit("CMPNV(B)" b~len", 0 / EQ("after");"); self~emit("CPYBLA" r"("from":"||b~len")," b~text";"); self~place(after); self~emit("ADDN" end2"," from"," b~len";"); self~emit("SUBN(S)" end2", 1;")
  v=.ClValue~characters(r,a~max+b~max+gap); v~len=end2; return v
::method builtIn private
  expose vars
  use arg x,receiver
  f=x[2]
  if f=="%CHAR" then do; if receiver | x~items\=3 then call fault "BAD_OPERAND","%CHAR takes one value, and is one"; return self~shown(self~value(x[3])); end
  if wordpos(f,"%SST %SUBSTRING %BIN %BINARY")=0 then call fault "NOT_MODELLED","the built-in function" f,"Modelled: %SST (%SUBSTRING), %BIN (%BINARY) and %CHAR."
  binary=(f~left(4)=="%BIN")
  if x[3]==.nil then call fault "BAD_OPERAND",f "needs a variable"
  if x[3][1]\=="V" then call fault "BAD_OPERAND",f "needs a variable of TYPE(*CHAR)"
  o=vars[x[3][2]]; if o==.nil then call fault "UNDEFINED_LABEL",x[3][2] "is not declared"; if o~type\=="*CHAR" then call fault "BAD_OPERAND",f "takes a part of" o~name", which is" o~type
  if x~items\=5 & \(binary & x~items=3) then call fault "BAD_OPERAND",f "needs a variable, a place and a length"
  if x~items=3 then do; from=1; n=o~length; end
  else do; from=self~whole2(x[4]); n=self~whole2(x[5]); end
  if from~datatype("W") & n~datatype("W") then if from<1 | n<1 | from+n-1>o~length then call fault "OUTSIDE_STRING",f "takes" n "characters from place" from "of" o~name", which has" o~length
  if binary then do
    if receiver then call fault "NOT_MODELLED","changes" f
    if wordpos(n,"2 4")=0 then call fault "NOT_MODELLED",f "with a length of" n,"2 or 4 bytes, as a constant."
    r=self~fresh("$B"); self~emit("CVTCN" r"," o~name"("from":"n"), X'00000"n"00000000';"); return .ClValue~number(r,0)
  end
  max=o~length; len=n; if n~datatype("W") then do; max=n; len=""; end
  if from==1 & n==o~length then v=.ClValue~characters(o~name,max); else v=.ClValue~characters(o~name"("from":"n")",max); v~len=len
  return v
::method whole2 private                    /* a place or a length: a constant, or a binary number */
  use arg x
  v=self~value(x); if v~kind\=="N" then call fault "BAD_OPERAND","a place or a length is no number:" v~text
  if v~constant\==.nil then do; if \v~constant~datatype("W") then call fault "BAD_OPERAND","a place or a length is" v~constant; return v~constant~trunc; end
  b=self~fresh("$B"); self~emit("CPYNV" b"," v~text";"); return b
::method number private
  use arg t
  x=self~expression(t); if x~kind\=="N" then call fault "BAD_OPERAND","a number belongs here, not" t
  return x

::class ClCommand private
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-25"
::attribute line
::attribute labels
::attribute verb
::attribute rest
::attribute text

::class ClVariable private
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-25"
::attribute name
::attribute type
::attribute length
::attribute decimals
::attribute value
::attribute parm
::attribute static
::method init
  expose value parm static
  value=.nil; parm=.false; static=.false

::class ClValue private                    /* what an expression became: N a number, C characters, L '0' or '1' */
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-25"
::attribute kind
::attribute text
::attribute max                            /* characters: the most it can have */
::attribute len                            /* the variable that has its length, or "": always the most */
::attribute decimals
::attribute constant
::attribute positive
::method init
  expose kind text max len decimals constant positive
  use arg kind,text
  max=1; len=""; decimals=0; constant=.nil; positive=.false
::method number class
  use arg t,q
  v=self~new("N",t); v~decimals=q; return v
::method characters class
  use arg t,n
  v=self~new("C",t); v~max=n; return v
::method logical class
  use arg t
  v=self~new("L",t); return v
