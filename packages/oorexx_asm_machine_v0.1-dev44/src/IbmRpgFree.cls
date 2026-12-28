/* IbmRpgFree.cls - RPG IV in free form, turned into the specifications that IbmRpg.cls reads.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 *
 * A source that begins with **FREE is free form throughout.  In a source in fixed form, the lines between /FREE and
 * /END-FREE are free form, and so is a line that has nothing in columns 1 to 7.
 *
 * Each statement becomes one specification of the fixed form: a definition (D), a calculation (C) or a control
 * specification (H).  So there is one translator, and what a statement means is decided in one place.
 * A line made here starts with a mark and the number of the source line it came from, and it may be longer than
 * 80 characters:  ^00012     C ...   The reader in IbmRpg.cls knows the mark.  A line of the fixed form that is
 * passed on unchanged gets the mark ~ and keeps its 80 columns.
 * What the fixed form of this translator does not have is refused there, by its name; what has no fixed form
 * at all is refused here. */
::requires "AsmMachineCore.cls"
::options digits 45

::class RpgFreeForm public
::constant module_version "0.1-dev42"
::constant module_lastChanged "2026-12-27"
::method isFree class                      /* is there anything for this class to do? */
  use arg lines
  n=0
  do l over lines
    n=n+1
    if n=1 then if l~strip~upper~left(6)=="**FREE" then return .true
    if l~left(2)=="**" then return .false          /* the data at the end */
    if l~substr(7,1)=="/" then if wordpos(l~substr(8)~word(1)~upper,"FREE END-FREE")>0 then return .true
    if l~left(7)="" & l~strip\=="" then return .true
  end
  return .false
::method init
  expose out pending start inDs inPi opcodes procedures inProc inPr klists
  klists=0; out=.array~new; pending=""; start=0; inDs=.false; inPi=.false; procedures=.directory~new; inProc=""; inPr=.false
  opcodes="IF ELSEIF ELSE ENDIF DOW DOU ENDDO FOR ENDFOR SELECT WHEN OTHER ENDSL LEAVE ITER RETURN BEGSR ENDSR EXSR EVAL EVALR DSPLY CLEAR",
    "SORTA RESET DEALLOC READE READP READPE CHAIN SETLL SETGT UPDATE DELETE OPEN CLOSE EXCEPT",
    "CALL IN OUT UNLOCK TEST XFOOT DUMP EVAL-CORR ON-EXIT SND-MSG DATA-INTO DATA-GEN XML-INTO ACQ REL COMMIT ROLBK FEOD FORCE NEXT POST"
::method convert                           /* the lines of a source -> the lines for the reader of the fixed form */
  expose out pending start procedures program
  use arg lines,program=""
  program=program~upper
  whole=.false; region=.false; raw=.false; n=0
  do l over lines                                 /* the procedures of this source: their prototypes say nothing new, and their names are calls */
    u=l~strip~upper~translate(" ",";"); if u~word(1)=="DCL-PROC" & u~words>1 then procedures[u~word(2)]=1
  end
  do l over lines
    n=n+1
    if raw then do; out~append(l); iterate; end
    u=l~strip~upper
    if n=1 & u~left(6)=="**FREE" then do; whole=.true; out~append(self~mark("~",n,"")); iterate; end
    if l~left(2)=="**" then do                    /* the data at the end of the source: as it is, to its last line */
      self~unfinished(n); raw=.true; out~append(l); iterate
    end
    if \whole then do
      if l~substr(7,1)=="/" then do
        w=l~substr(8)~word(1)~upper
        if w=="FREE" then do; region=.true; out~append(self~mark("~",n,"")); iterate; end
        if w=="END-FREE" then do; self~unfinished(n); region=.false; out~append(self~mark("~",n,"")); iterate; end
      end
      free=region | (l~left(7)="" & l~strip\=="")
      if \free then do; self~unfinished(n); out~append(self~mark("~",n,l~substr(6))); iterate; end
    end
    self~text(l,n)
  end
  if \raw then self~unfinished(n+1)
  return out
::method problem private                   /* a refusal travels as a line, so that it is reported with its own line number */
  expose out
  use arg n,code,message,hint
  out~append(self~mark("^",n,"!"code"|"message"|"hint))
::method safely private                    /* one statement; what is refused in it becomes a line */
  use arg s,n
  signal on syntax name refused
  self~statement(s,n)
  return
refused:
  f=faultFrom(condition("O")); self~problem(n,f~code,f~message,f~hint)
::method mark private                      /* the mark, the line number, and the line from its column 6 on */
  use arg m,n,rest
  if n>99999 then n=99999
  return m||n~right(5,"0")||rest
::method unfinished private
  expose pending start
  use arg n
  if pending~strip\=="" then self~problem(start,"BAD_DIRECTIVE","the statement that begins here has no semicolon at its end","")
  pending=""
::method text private                      /* a line of free form: its statements end with a semicolon and can go over lines */
  expose pending start out
  use arg l,n
  if l~pos("09"x)>0 then l=l~translate(" ","09"x)
  quote=.false; t=""
  do i=1 to l~length
    c=l~subchar(i)
    if c=="'" then quote=\quote
    if \quote then do
      if c=="/" & l~substr(i+1,1)=="/" then leave
      if c==";" then do
        if pending~strip=="" then start=n
        self~safely((pending t)~strip,start); pending=""; t=""; iterate
      end
    end
    t=t||c
  end
  if quote then do; self~problem(n,"BAD_DIRECTIVE","a literal in free form does not end on its line","A literal that goes on ends its line with + or -, which is not modelled."); return; end
  if t~strip\=="" then do
    if t~strip~left(1)=="/" & pending~strip=="" then do      /* a directive has no semicolon */
      out~append(self~mark("^",n," "t~strip)); return
    end
    if pending~strip=="" then start=n
    pending=pending t~strip
  end
::method upper private                     /* not inside quotes */
  use arg t
  o=""; quote=.false
  do c over t~makearray(""); if c=="'" then quote=\quote; if quote then o=o||c; else o=o||c~upper; end
  return o
::method emit private
  expose out
  use arg n,line
  out~append(self~mark("^",n,line~substr(6)))
::method calc private                      /* a calculation with an expression, or with factor 2 and a result */
  use arg n,op,ext="",one="",two="",into=""
  if ext\=="" then do; self~emit(n,"     C"copies(" ",19)op~left(10)ext); return; end
  self~emit(n,("     C"copies(" ",5)one~left(14)op~left(10)two~left(14)into~left(14))~strip("T"))
::method name private                      /* a name as the columns of a definition can hold it */
  use arg w,what
  if w=="*N" then return ""
  if w~length>14 then call fault "NOT_MODELLED","the name" w "of" w~length "characters","Names have up to 14 characters in this translator."
  return w
::method statement private
  expose inDs inPi opcodes pending procedures inProc inPr program
  use arg s,n
  if s=="" then return
  u=self~upper(s); w=u~word(1); rest=s~subword(2)~strip; urest=u~subword(2)~strip; glued=(w~pos("(")>1)
  p=w~pos("("); if p>1 then do; w=w~left(p-1); rest=s~substr(s~pos("("))~strip; urest=self~upper(rest); end
  if inPr then do; if w=="END-PR" then inPr=.false; return; end        /* the prototype of a procedure of this source */
  /* ---- inside a data structure or a procedure interface: one subfield or one parameter each ---- */
  if inDs then do
    if w=="END-DS" then do; inDs=.false; return; end
    if w=="DCL-SUBF" then do; s=rest; u=urest; w=u~word(1); rest=s~subword(2)~strip; end
    self~field(n,self~name(w,"a subfield"),"",rest); return
  end
  if inPi then do
    if w=="END-PI" then do; inPi=.false; return; end
    if w=="DCL-PARM" then do; s=rest; u=urest; w=u~word(1); rest=s~subword(2)~strip; end
    if inProc\=="" then do; self~field(n,self~name(w,"a parameter"),"PA",rest); return; end
    self~field(n,self~name(w,"a parameter"),"S",rest)
    self~calc(n,"PARM",,,,w); return
  end
  select
    when urest~left(1)=="=" | (pos(urest~left(1),"+-*/")>0 & urest~substr(2,1)=="=") then self~calc(n,"EVAL",u)      /* a field can have the name of an operation */
    when w=="CTL-OPT" then self~emit(n,"     H "urest)
    when w=="DCL-S" then do; nm=u~word(2); self~field(n,self~name(nm,"a field"),"S",s~subword(3)); end
    when w=="DCL-C" then do
      nm=u~word(2); v=s~subword(3)~strip; if self~upper(v)~left(6)=="CONST(" & v~right(1)==")" then v=v~substr(7,v~length-7)
      self~emit(n,"     D"self~name(nm,"a constant")~left(15)"  C"copies(" ",19)"CONST("v")")
    end
    when w=="DCL-DS" then do
      nm=u~word(2); kw=u~subword(3)~strip
      self~emit(n,("     D"self~name(nm,"a data structure")~left(15)"  DS"copies(" ",18)kw)~strip("T"))
      /* a structure that is laid out like another one, or like a file, has no subfields of its own and no END-DS */
      if kw~pos("LIKEDS(")=0 & kw~pos("LIKEREC(")=0 & kw~pos("EXTNAME(")=0 & kw~pos("END-DS")=0 then inDs=.true
    end
    when w=="DCL-PI" & inProc\=="" then do        /* what a procedure returns, and its parameters */
      if u~word(2)\=="*N" & u~word(2)\==inProc then call fault "BAD_OPERAND","DCL-PI" u~word(2) "in the procedure" inProc
      t=s~subword(3)~strip; ended=(self~upper(t)~right(6)=="END-PI"); if ended then t=t~left(t~length-6)~strip
      if t\=="" then self~field(n,inProc,"PV",t)
      inPi=\ended
    end
    when w=="DCL-PI" then do                      /* the parameters of the program: its entry parameter list */
      /* the name is *N or the name of the program itself; EXTPGM says the same thing once more */
      if u~word(2)\=="*N" & u~word(2)\==program then call fault "NOT_MODELLED","DCL-PI" u~word(2) "in the program" program,"Modelled: DCL-PI *N or DCL-PI" program", the parameters of the program itself. Procedures need DCL-PROC."
      k=u~subword(3)~space(0); ended=(k~right(6)=="END-PI"); if ended then k=k~left(k~length-6)
      if k\=="" & k\=="EXTPGM" & k\=="EXTPGM('"program"')" then call fault "NOT_MODELLED","a program that returns a value, or keywords of DCL-PI:" u~subword(3),"Modelled: EXTPGM, and EXTPGM('"program"')."
      self~calc(n,"PLIST",,"*ENTRY"); inPi=\ended
    end
    when w=="DCL-PR" then do
      if procedures[u~word(2)]==.nil then call fault "NOT_MODELLED","the prototype" u~word(2) "of something outside of this source","Modelled: procedures that stand in the same source. Programs call each other with CALL and PARM."
      if u~right(6)\=="END-PR" then inPr=.true
    end
    when w=="DCL-PROC" then do
      if inProc\=="" then call fault "BAD_DIRECTIVE","DCL-PROC stands inside the procedure" inProc
      if u~subword(3)~strip\=="" & u~subword(3)~strip\=="EXPORT" then call fault "NOT_MODELLED","DCL-PROC with" u~subword(3)~strip,"Modelled: DCL-PROC NAME, and EXPORT, which changes nothing in a program of one source."
      inProc=self~name(u~word(2),"a procedure"); self~calc(n,"PROC",,inProc)
    end
    when w=="END-PROC" then do; if inProc=="" then call fault "BAD_DIRECTIVE","END-PROC ends nothing here"; inProc=""; self~calc(n,"PROCEND"); end
    when w=="CALLP" then self~calc(n,"CALLP",urest)
    when procedures[w]\==.nil & urest~left(1)\=="=" then self~calc(n,"CALLP",u)
    when w=="DCL-F" then self~file(n,urest)
    when w=="DCL-ENUM" | w=="END-ENUM" then call fault "NOT_MODELLED","enumerations (DCL-ENUM)"
    when w=="END-DS" | w=="END-PI" | w=="END-PR" then call fault "BAD_DIRECTIVE",w "ends nothing here"
    when w=="DSPLY" then self~display(n,rest)
    when wordpos(w,"EXFMT WRITE READ READC READE READP UPDATE CHAIN SETLL SETGT DELETE OPEN CLOSE")>0 then self~fileOperation(n,w,urest,glued)
    when w=="COMMIT" | w=="ROLBK" then do                 /* commitment control is the host's: the command goes to its commander */
      if urest\=="" then call fault "NOT_MODELLED",w urest,"Modelled:" w "alone."
      self~calc(n,word("COMIT ROLBK",1+(w=="ROLBK")))
    end
    when w=="BEGSR" then self~calc(n,w,,self~name(urest,"a subroutine"))
    when w=="EXSR" then self~calc(n,w,,,self~name(urest,"a subroutine"))
    when w=="CLEAR" | w=="RESET" then self~calc(n,w,,,,self~operand(urest,w))
    when w=="RETURN" then do
      if rest\=="" & inProc=="" then call fault "BAD_OPERAND","RETURN with a value outside of a procedure","A program returns no value."
      if rest\=="" then self~calc(n,"RETURN",self~upper(rest)); else self~calc(n,"RETURN")
    end
    when w=="EVAL" | w=="EVALR" then do
      op=w; if rest~left(1)=="(" then do; p=rest~pos(")"); op=w||self~upper(rest~left(p))~space(0); rest=rest~substr(p+1)~strip; end
      self~calc(n,op,self~upper(rest))
    end
    when wordpos(w,"IF ELSEIF DOW DOU WHEN FOR")>0 then do
      if rest=="" then call fault "BAD_OPERAND",w "needs an expression"
      self~calc(n,w,self~upper(rest))
    end
    when w=="ON-ERROR" then self~calc(n,"ON-ERROR",urest" ")
    when wordpos(w,"ELSE ENDIF ENDDO ENDFOR SELECT OTHER ENDSL LEAVE ITER ENDSR MONITOR ENDMON")>0 then do
      if rest\=="" then call fault "BAD_OPERAND",w "takes nothing behind it:" rest
      self~calc(n,w)
    end
    when wordpos(w,opcodes)>0 then call fault "NOT_MODELLED","the operation" w "in free form","Modelled in free form: assignments, IF ELSEIF ELSE ENDIF, DOW DOU ENDDO, FOR ENDFOR, SELECT WHEN OTHER ENDSL, LEAVE ITER, BEGSR ENDSR EXSR, DSPLY, CLEAR, RETURN."
    otherwise
      if self~assigns(u) then self~calc(n,"EVAL",u)
      else call fault "NOT_MODELLED","the statement" s~left(40)~strip,"An assignment, or one of:" opcodes~subword(1,24)". A call of a procedure by its name alone is not modelled."
  end
::method assigns private                   /* is there an = that assigns, outside of quotes and brackets, behind a name? */
  use arg u
  quote=.false; depth=0
  do i=1 to u~length
    c=u~subchar(i)
    if c=="'" then quote=\quote
    if quote then iterate
    if c=="(" then depth=depth+1; if c==")" then depth=depth-1
    if c=="=" & depth=0 then return i>1
  end
  return .false
/* DCL-F name device keywords -> a file specification.  The file is described outside of the program: DISK or WORKSTN, with *EXT or without.
 * USAGE says what the program does with it; without USAGE a disk file is read, and a display file is written and read. */
::method file private
  expose klists
  use arg n,t
  nm=t~word(1); if nm=="" then call fault "BAD_OPERAND","DCL-F needs the name of a file"; if nm~length>10 then call fault "BAD_OPERAND","the name" nm "of a file has" nm~length "characters; 10 are the most"
  device=""; keyed=.false; in=.false; out=.false; upd=.false; said=.false; kw=""
  do k over self~pieces(t~subword(2),"DCL-F" nm)
    parse var k w "(" v; w=w~strip; if v\=="" then v=v~left(v~length-1)~space(0)
    select
      when w=="DISK" | w=="WORKSTN" then do
        if device\=="" then call fault "BAD_OPERAND","DCL-F" nm "names two devices"; if v\=="" & v\=="*EXT" then call fault "NOT_MODELLED","DCL-F" nm w"("v"): a file that the program describes","Modelled in free form: a file that is described outside of the program," w "or" w"(*EXT)."
        device=w
      end
      when w=="PRINTER" | w=="SEQ" | w=="SPECIAL" then call fault "NOT_MODELLED","DCL-F" nm "with the device" w,"Modelled in free form: DISK and WORKSTN."
      when w=="KEYED" then do; if v\=="" then call fault "NOT_MODELLED","DCL-F" nm "KEYED("v"): a file that the program describes"; keyed=.true; end
      when w=="USAGE" then do
        said=.true
        do x over v~makearray(":")
          select case x
            when "*INPUT" then in=.true
            when "*OUTPUT" then out=.true
            when "*UPDATE" then do; upd=.true; in=.true; end
            when "*DELETE" then do; upd=.true; in=.true; end
            otherwise call fault "BAD_OPERAND","USAGE("v") of" nm,"IBM: *INPUT, *OUTPUT, *UPDATE and *DELETE, with colons between."
          end
        end
      end
      when w=="USROPN" then kw=kw "USROPN"
      when w=="SFILE" then kw=kw "SFILE("v")"
      otherwise call fault "NOT_MODELLED","the keyword" w "of DCL-F" nm,"Modelled: DISK, WORKSTN, KEYED, USAGE, USROPN and SFILE."
    end
  end
  if device=="" then device="DISK"
  if device=="WORKSTN" then do
    if said & \(in & out & \upd) then call fault "NOT_MODELLED","a display file with this USAGE","Modelled: a display file that is written and read, USAGE(*INPUT:*OUTPUT), which is what it has without USAGE."
    if keyed then call fault "BAD_OPERAND","KEYED for the display file" nm; ty="C"; add=" "
  end
  else do
    if \said then in=.true
    add=" "; if upd then do; ty="U"; if out then add="A"; end; else if in then do; ty="I"; if out then add="A"; end; else ty="O"
  end
  self~emit(n,("     F"nm~left(10)||ty||word("F -",1+(ty=="O"))~translate(" ","-")" "add" E"copies(" ",11)||copies("K",keyed)~left(1)" "device~left(7)" "kw~strip)~strip("T"))
::method pieces private                    /* words, and brackets hold together what stands in them */
  use arg t,what
  a=.array~new; w=""; depth=0
  do c over (t" ")~makearray("")
    if c=="(" then depth=depth+1; if c==")" then depth=depth-1
    if c==" " & depth=0 then do; if w\=="" then a~append(w); w=""; iterate; end
    if c\==" " then w=w||c; else w=w||c
  end
  if depth\=0 then call fault "BAD_OPERAND","a bracket is not closed in" what
  return a
/* An operation on a file.  What it works on is the last word: a file, or a record format.  Before it stands the key of CHAIN, SETLL, SETGT,
 * READE and DELETE: one field or literal, or a list (A : B), which becomes a KLIST of its own. */
::method fileOperation private
  expose klists
  use arg n,w,t,glued
  if glued then do                              /* the operation extender */
    q=t~pos(")"); x=t~left(q)~space(0); t=t~substr(q+1)~strip
    if x\=="(N)" | wordpos(w,"READ READE READP CHAIN")=0 then call fault "NOT_MODELLED","the operation extender" x "of" w,"Modelled: (N) on READ, READE, READP and CHAIN, where it changes nothing, because no record is locked here. For (E): MONITOR and ON-ERROR."
  end
  a=self~pieces(t,w); if a~items=0 then call fault "BAD_OPERAND",w "needs the name of a file or of a record format"
  key=""; if a~items>1 then key=a[1]; nm=a[a~items]
  takes=word("0 0 0 0 1 0 0 1 1 1 2 0 0",wordpos(w,"EXFMT WRITE READ READC READE READP UPDATE CHAIN SETLL SETGT DELETE OPEN CLOSE"))     /* a key: none, needed, can be */
  if a~items>2 | (a~items=2 & takes=0) then do
    if w=="UPDATE" & a[2]~left(8)=="%FIELDS(" then call fault "NOT_MODELLED","UPDATE with %FIELDS","UPDATE writes the whole record."
    if takes=0 then call fault "NOT_MODELLED",w t,"Modelled:" w "and one name. A data structure for the record is not."
    call fault "NOT_MODELLED",w t,"Modelled:" w", a key, and the name of a file or record format. A data structure for the record is not; a key is one field or literal, or a list in brackets."
  end
  if takes=1 & key=="" then call fault "BAD_OPERAND",w "needs a key before the name" nm,w "KEY" nm"; or" w "(KEY1 : KEY2)" nm";"
  if nm=="*ALL" then call fault "NOT_MODELLED",w "*ALL"
  nm=self~name(nm,"a file or record format"); if key\=="" then key=self~keyOf(n,key,w)
  select case w
    when "EXFMT" then self~calc(n,"EXFMT",,,nm)
    when "WRITE" then self~calc(n,"DSPWRITE",,,nm)
    when "READ" then self~calc(n,"DSPREAD",,,nm)
    when "UPDATE" then self~calc(n,"UPDAT",,,nm)
    when "DELETE" then self~calc(n,"DELET",,key,nm)
    otherwise self~calc(n,w,,key,nm)
  end
::method keyOf private                     /* the key of a file operation -> what factor 1 can hold */
  expose klists
  use arg n,key,w
  if key~left(1)\=="(" then do
    if key~left(5)=="%KDS(" then call fault "NOT_MODELLED","%KDS as the key of" w,"A list in brackets: (KEY1 : KEY2)."
    if key~length>14 | key~verify("+-/","M")>0 & key~left(1)\=="'" & \key~datatype("N") & key~left(1)\=="*" then call fault "NOT_MODELLED","the key" key "of" w,"A key is a field, or a literal of up to 14 characters; put an expression into a field first."
    return key
  end
  klists=klists+1; id="KL#"klists
  self~calc(n,"KLIST",,id)
  do f over key~substr(2,key~length-2)~makearray(":")
    f=f~strip; if f=="" | f~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_#@$.")>0 | f~left(1)~datatype("W") then call fault "NOT_MODELLED","'"f"' in the key list of" w,"The parts of a key list are fields; put a literal or an expression into a field first."
    self~calc(n,"KFLD",,,,self~name(f,"a key field"))
  end
  return id
::method operand private                   /* one name, as a result field can hold it */
  use arg t,op
  if t=="" | t~words>1 then call fault "NOT_MODELLED",op t,op "of one field, array or data structure is modelled."
  return self~name(t,"a field")
::method display private                   /* DSPLY expression [message queue [answer]] */
  use arg n,rest
  if rest=="" then call fault "BAD_OPERAND","DSPLY needs something to show"
  quote=.false; depth=0; cut=0
  do i=1 to rest~length
    c=rest~subchar(i)
    if c=="'" then quote=\quote
    if quote then iterate
    if c=="(" then depth=depth+1; if c==")" then depth=depth-1
    if c==" " & depth=0 then do
      /* a blank ends the operand, unless an operator stands before or behind it */
      before=rest~left(i)~strip~right(1); after=rest~substr(i)~strip~left(1)
      if pos(before,"+-*/<>=:")=0 & pos(after,"+-*/<>=")=0 then do; cut=i; leave; end
    end
  end
  if cut>0 then if rest~substr(cut)~strip\=="" then call fault "NOT_MODELLED","DSPLY with a message queue or an answer:" rest~substr(cut)~strip
  self~calc(n,"DSPLYX",self~upper(rest~strip))
/* a field, subfield or parameter: NAME TYPE(...) keywords -> a definition specification */
::method field private
  use arg n,nm,dt,rest
  u=self~upper(rest)~strip; ty=u~word(1); kw=""; len=""; dec=""; code=" "
  p=ty~pos("("); args=""
  if p>0 then do
    /* the type and what stands in its brackets; keywords follow behind the closing bracket */
    q=self~closing(u,u~pos("(")); args=u~substr(u~pos("(")+1,q-u~pos("(")-1)~space(0); kw=self~upper(rest)~strip~substr(q+1)~strip; ty=ty~left(p-1)
  end
  else kw=u~subword(2)
  parse var args a1 ":" a2
  select
    when ty=="CHAR" then do; code="A"; len=a1; end
    when ty=="VARCHAR" then do; code="A"; len=a1; kw="VARYING" kw; end
    when ty=="INT" then do; code="I"; len=a1; dec=0; end
    when ty=="UNS" then do; code="U"; len=a1; dec=0; end
    when ty=="PACKED" then do; code="P"; len=a1; dec=word(a2 0,1); end
    when ty=="ZONED" then do; code="S"; len=a1; dec=word(a2 0,1); end
    when ty=="BINDEC" then do; code="B"; len=a1; dec=word(a2 0,1); end
    when ty=="IND" then do; code="N"; len=1; end
    when ty=="DATE" then do; code="D"; if args\=="" then kw="DATFMT("args")" kw; end
    when ty=="TIME" then code="T"
    when ty=="TIMESTAMP" then code="Z"
    when ty=="POINTER" then code="*"
    when ty=="FLOAT" then do; code="F"; len=a1; end
    when ty=="GRAPH" | ty=="UCS2" | ty=="VARGRAPH" | ty=="VARUCS2" | ty=="OBJECT" then call fault "NOT_MODELLED","the type" ty "of" nm
    when ty=="LIKE" then kw="LIKE("args")" kw
    when ty=="LIKEDS" & dt=="" then do; code=" "; len=""; dec=""; kw="LIKEDS("args")" kw; end      /* a subfield that is a structure itself */
    when ty=="LIKEDS" | ty=="LIKEREC" then call fault "NOT_MODELLED",ty "for" nm
    when ty=="" then call fault "BAD_OPERAND",nm "has no type"
    otherwise call fault "BAD_OPERAND","'"ty"' is no type for" nm,"CHAR(n), INT(n), PACKED(d:p), ZONED(d:p), BINDEC(d:p), IND, LIKE(name)."
  end
  if wordpos(code,"A I U P S B F")>0 then if \len~datatype("W") then call fault "NOT_MODELLED","the length" len "of" nm", which is no plain number"
  self~emit(n,("     D"nm~left(15)"  "dt~left(2)copies(" ",7)len~right(7)code||dec~right(2)" "kw~strip)~strip("T"))
::method closing private                   /* the bracket that closes the one at p */
  use arg t,p
  depth=0; quote=.false
  do i=p to t~length
    c=t~subchar(i)
    if c=="'" then quote=\quote
    if quote then iterate
    if c=="(" then depth=depth+1
    if c==")" then do; depth=depth-1; if depth=0 then return i; end
  end
  call fault "BAD_OPERAND","a bracket is not closed in" t~left(40)
