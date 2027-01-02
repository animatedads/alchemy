/* IbmCobol.cls - COBOL as COBOL/400 has it (ANSI X3.23-1985, the part that is listed in README.md) -> Machine Interface.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * A translator like IbmCl.cls and IbmRpg.cls: translate(lines, name, first line, members) -> the lines of a Machine Interface program.
 * Storage: every level 01 and 77 is one piece of bytes, .S.n, and each item a view of it (DEF and POS).  An item under OCCURS lies behind
 * a pointer of its own, .Q.name, which is set before each use; so a source is copied before the receiver is looked at.
 * A paragraph that is the end of a PERFORM asks at its own end whether somebody waits for it (.X.n), and goes there (.R.n).
 * Files go through MIFILEIO, as those of RPG do.  What is not modelled is refused by its name, never passed over. */
::requires "AsmMachineCore.cls"
::requires "IbmMi.cls"
::requires "IbmDds.cls"
::options digits 40

::class CobolItem
::constant module_version "0.1-dev68"
::constant module_lastChanged "2026-12-29"
::attribute name
::attribute level
::attribute parent
::attribute kids
::attribute cat                            /* G group, X characters, N a number, E an edited number */
::attribute digits
::attribute dec
::attribute signed
::attribute usage                          /* D display (zoned), P packed, B binary */
::attribute size                           /* bytes of one occurrence */
::attribute offset                         /* in its storage, from 1, of the first occurrence */
::attribute occurs
::attribute repeats                        /* has it an OCCURS? */
::attribute dims                           /* of it and those above it: .Array of .Array(stride, count), the outermost first */
::attribute value                          /* .Array(kind, text) or .nil */
::attribute redef
::attribute wide                            /* of a level 01 that a larger record redefines (dev68): the bytes of the largest view */
::attribute conds                          /* its level 88: .Array of .Array(name, values) */
::attribute section                        /* W L F */
::attribute store                          /* the number of its storage */
::attribute mi                             /* its name in the Machine Interface */
::attribute picture
::attribute line
::attribute given                          /* a level 01 of LINKAGE: is it in USING? */
::attribute twin                           /* its view as characters is declared */
::attribute made
::method init
  expose name level
  use arg name,level
  self~kids=.array~new; self~cat="G"; self~digits=0; self~dec=0; self~signed=.false; self~usage="D"; self~size=0; self~offset=1; self~occurs=1; self~repeats=.false
  self~dims=.array~new; self~value=.nil; self~redef=.nil; self~wide=0; self~conds=.array~new; self~section="W"; self~store=0; self~mi=name; self~picture=""; self~line=0; self~parent=.nil
  self~given=.false; self~twin=.false; self~made=.false
::method filler
  expose name
  return name=="FILLER"
::method type                              /* as the Machine Interface declares it */
  if self~cat\=="N" then return "CHAR("self~size")"
  if self~usage=="D" then return "ZND("self~digits","self~dec")"; if self~usage=="P" then return "PKD("self~digits","self~dec")"; return "BIN("self~size")"

::class CobolFile
::constant module_version "0.1-dev49"
::constant module_lastChanged "2026-12-29"
::attribute name
::attribute database
::attribute keyed
::attribute access                         /* S R D */
::attribute keyName
::attribute status                         /* the name of its FILE STATUS item, or "" */
::attribute record                         /* its first level 01 */
::attribute dds
::attribute keyLength
::attribute made
::method init
  expose name
  use arg name
  self~database=""; self~keyed=.false; self~access="S"; self~keyName=""; self~status=""; self~record=.nil; self~dds=.nil; self~keyLength=4; self~made=.false

::class CobolValue                         /* what an operand became */
::constant module_version "0.1-dev52"
::constant module_lastChanged "2026-12-29"
::attribute kind                           /* N a number, C characters, F a figurative constant */
::attribute text                           /* the operand of the Machine Interface */
::attribute base                           /* its characters: an object, */
::attribute at                             /* a place in it, */
::attribute size                           /* and so many; "" when only the run knows */
::attribute whole                          /* the object is nothing else */
::attribute digits
::attribute dec
::attribute signed
::attribute const
::attribute fig
::attribute item
::attribute span                           /* the length as the run knows it, or "" */
::attribute pre                            /* of a receiver: the instructions that lead to it */
::attribute scale                          /* of an intermediate result in a COMPUTE: the decimal places that IBM's table gives it; "" for everything else */
::method init
  expose kind text
  use arg kind,text=""
  self~base=.nil; self~at=1; self~size=""; self~whole=.true; self~digits=0; self~dec=0; self~signed=.false; self~const=.nil; self~fig=""; self~item=.nil; self~pre=.nil; self~span=""; self~scale=""
::method constIs                           /* is it a literal of that kind? */
  use arg t
  if self~const==.nil then return .false; return self~const~datatype(t)
::method chars                             /* the operand for its characters, or .nil */
  if self~base==.nil then return .nil; if self~whole then return self~base; l=self~size; if self~span\=="" then l=self~span; return self~base"("self~at":"l")"

::class CobolTranslator public
::attribute dmax private                   /* inside a COMPUTE: the most decimal places of its receivers and operands, divisors apart; "" elsewhere */
::attribute divided private                /* did the expression of this COMPUTE divide? */
::constant module_version "0.1-dev96"
::constant module_lastChanged "2027-01-01"
::constant VERBS "ACCEPT ADD CALL CLOSE COMPUTE CONTINUE DELETE DISPLAY DIVIDE EVALUATE EXIT GO GOBACK IF INITIALIZE INSPECT MOVE MULTIPLY OPEN PERFORM READ REWRITE SET START STOP STRING SUBTRACT WRITE"
::constant OTHERS "ALTER CANCEL COMMIT GENERATE INITIATE MERGE RELEASE RETURN ROLLBACK SEARCH SORT SUPPRESS TERMINATE UNSTRING USE ACQUIRE DROP"
::constant FIGURES "ZERO ZEROS ZEROES SPACE SPACES HIGH-VALUE HIGH-VALUES LOW-VALUE LOW-VALUES QUOTE QUOTES ALL"
/* the items of a source: name -> .Array(C Z P or B, digits or bytes, decimal places), for whoever has to know how long a data area is.
   A name that stands twice is not in it */
::method layout class
  use arg lines,members=.nil
  return self~new~describe(lines,members)
::method describe
  expose names
  use arg lines,members
  self~begin(lines,1,members); signal on syntax name refused; self~checks=.false; self~divisions; out=.directory~new
  do n over names~allIndexes; if names[n]~items\=1 then iterate; i=names[n][1]; t="C"; k=i~size; if i~cat=="N" then do; t=word("Z P B",wordpos(i~usage,"D P B")); if t\=="B" then k=i~digits; end; out[n]=.array~of(t,k,i~dec); end
  return out
refused:
  self~refuse(condition("O"))
::method begin private
  expose toks at line first lines code decls lists here note names conds roots files label pnames ends numbered members sentence stores indexes subject operator using usesMessage usesDate checks temps
  use arg lines,first,members
  line=first; toks=.array~new; at=1; code=.array~new; decls=.array~new; lists=.array~new; here=""; note=""; names=.directory~new; conds=.directory~new; roots=.array~new; files=.directory~new; label=0
  decls~append("DCL DD .ZERO BIN(2) AUTO;"); pnames=.directory~new; ends=.set~new; numbered=.directory~new; sentence=""; stores=0; indexes=.directory~new; subject=.nil; operator=""; using=.array~new; usesMessage=.false; usesDate=.false; checks=.true; temps=0
  self~dmax=""; self~divided=.false
  self~scan(lines)
::method refuse private
  expose line first lines
  use arg co
  f=faultFrom(co); if f~line=0 then do; f~line=line; k=line-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  raise syntax 93.900 array(f)
::method translate
  expose toks at line code decls lists here note roots files label pnames ends using usesMessage sentence current section
  use arg lines,name,first=1,members=.nil
  self~begin(lines,first,members); signal on syntax name refused
  if toks~items=0 then call fault "NO_CODE","there is nothing in this program"
  self~divisions
  if \(self~peek=="PROCEDURE" & self~peek(1)=="DIVISION") then call fault "NO_CODE","there is no PROCEDURE DIVISION"
  self~take; self~take
  if self~opt("USING") then do while self~peek\=="."; t=self~take; i=self~find(t[1],.array~new); if i==.nil then call fault "UNDEFINED_LABEL","USING names" t[1]", which is not declared"
    if i~section\=="L" | i~parent\==.nil then call fault "BAD_OPERAND","USING names" t[1]", which is no level 01 or 77 of the LINKAGE SECTION"; i~given=.true; self~using~append(i)
    do x over self~roots; y=x; do while y~redef\==.nil; y=y~redef; end; if y==i then x~given=.true; end      /* a record that redefines it is another view of the same parameter (dev68) */
  end
  self~expect(".")
  if self~peek=="DECLARATIVES" then call fault "NOT_MODELLED","DECLARATIVES","A file error goes to INVALID KEY, AT END or the FILE STATUS item."
  current=0; section=0
  do while at<=toks~items
    w=self~peek
    if w=="." & self~kind=="P" then do; self~take; self~endSentence; iterate; end
    if self~kind=="W" & \self~isVerb(w) & (self~peek(1)=="." | self~peek(1)=="SECTION") then do; self~header; iterate; end
    if self~kind=="W" & self~isVerb(w) then do; self~statement; iterate; end
    self~take; if w=="END" & self~peek=="PROGRAM" then leave
    if wordpos(w,self~OTHERS)>0 then call fault "NOT_MODELLED","the statement" w; if w=="EXEC" then call fault "NOT_MODELLED","EXEC in a program that is translated here","EXEC CICS belongs to CICS/400: CRTCBLPGM of the AS/400 platform makes calls of it before this translator sees the program."
    if w=="COPY" then call fault "NOT_MODELLED","COPY in the PROCEDURE DIVISION","A source file has no library here; the AS/400 platform puts the member in before this translator sees the program."
    call fault "BAD_DIRECTIVE","'"w"' begins no statement","A paragraph name stands alone before its period."
  end
  self~endSentence; self~leaveRange; note=""; self~closeAll; self~place(".@END"); self~emit("RTX *;")
  do n over pnames~allIndexes; if \pnames[n][2] then do; line=pnames[n][3]; call fault "UNDEFINED_LABEL","there is no paragraph or section" n; end; end
  out=.array~new; out~append("/* QPRCRTPG:" name "*/"); self~declarations(out); out~appendAll(decls); out~appendAll(lists)
  out~append("DCL EXCM .SIZE EXCID(H'0C0A') BP(.@END) IGN;")
  parms=""; do i over using; parms=parms", .S."i~store; end
  if parms=="" then out~append("          ENTRY * EXT;"); else do; out~append("DCL OL .PARMS ("parms~substr(3)") PARM EXT;"); out~append("          ENTRY * (.PARMS) EXT;"); end
  do k over ends~allItems~sort; out~append("          CPYNV .X."k", 0;"); end
  do c over code
    if c~isA(.string) then do; out~append(c); iterate; end
    if c[1]=="CLOSEALL" then do; do n over files~allIndexes~sort; if files[n]~made then do; out~append('          CPYBLAP .OP, "CLOSE", " ";'); out~append("          CALLX .P.MIFILEIO, .IO."files[n]~database", *;"); end; end; iterate; end
    if \ends~hasIndex(c[2]) then iterate; out~append("          CMPNV(B) .X."c[2]", 0 / EQ( =+2);"); out~append("          B .R."c[2]";")
  end
  out~append("PEND;")
  return out
refused:
  self~refuse(condition("O"))
/* ---- the text as words ---- */
::method scan private
  expose toks first line
  use arg lines
  n=first-1; pic=.false
  do l over lines
    n=n+1; line=n; l=l~left(72); ind=l~subchar(7); if ind=="*" | ind=="/" | ind~upper=="D" then iterate
    if ind=="-" then call fault "NOT_MODELLED","a line that goes on from the one before (- in column 7)","Write the literal on one line, or join two with STRING."
    t=l~substr(8); i=1; len=t~length
    do while i<=len
      c=t~subchar(i)
      if c==" " then do; i=i+1; iterate; end
      if pic then do                       /* a picture is taken as it stands */
        j=t~pos(" ",i); if j=0 then j=len+1; w=t~substr(i,j-i)~upper; i=j; if w=="IS" then iterate
        dot=.false; do while w~length>1 & (w~right(1)=="." | w~right(1)=="," | w~right(1)==";"); if w~right(1)=="." then dot=.true; w=w~left(w~length-1); end
        toks~append(.array~of(w,"I",n)); if dot then toks~append(.array~of(".","P",n)); pic=.false; iterate
      end
      if c=="," | c==";" then do; i=i+1; iterate; end
      if c=="'" | c=='"' then do
        s=""; j=i+1
        do forever; k=t~pos(c,j); if k=0 then call fault "BAD_OPERAND","a literal does not end on its line"; s=s||t~substr(j,k-j); if t~subchar(k+1)==c then do; s=s||c; j=k+2; iterate; end; i=k+1; leave; end
        toks~append(.array~of(s,"S",n)); iterate
      end
      if c~upper=="X" & (t~subchar(i+1)=="'" | t~subchar(i+1)=='"') then do
        q=t~subchar(i+1); k=t~pos(q,i+2); if k=0 then call fault "BAD_OPERAND","a literal does not end on its line"; h=t~substr(i+2,k-i-2)~upper
        if h=="" | h~length//2=1 | \h~datatype("X") then call fault "BAD_OPERAND","X'"h"' is no hexadecimal literal"; toks~append(.array~of(h,"H",n)); i=k+1; iterate
      end
      if c=="." & \t~subchar(i+1)~datatype("W") then do; toks~append(.array~of(".","P",n)); i=i+1; iterate; end
      if c~datatype("A") | c=="." then do
        j=i; do while j<=len; d=t~subchar(j); if d~datatype("A") then j=j+1; else if d=="-" & j<len & t~subchar(j+1)~datatype("A") & j>i then j=j+1; else leave; end
        w=t~substr(i,j-i)
        if w~verify("0123456789")=0 then do; if t~subchar(j)=="." & t~subchar(j+1)~datatype("W") & t~subchar(j+1)\==" " then do; j=j+1; do while j<=len & t~subchar(j)~datatype("W") & t~subchar(j)\==" "; j=j+1; end; end; toks~append(.array~of(t~substr(i,j-i),"N",n)); i=j; iterate; end
        w=w~upper; toks~append(.array~of(w,"W",n)); i=j; if w=="PIC" | w=="PICTURE" then pic=.true; iterate
      end
      two=t~substr(i,2); if wordpos(two,"** <= >= <>")>0 then do; toks~append(.array~of(two,"O",n)); i=i+2; iterate; end
      if pos(c,"=<>+-*/")>0 then do; toks~append(.array~of(c,"O",n)); i=i+1; iterate; end
      if pos(c,"():")>0 then do; toks~append(.array~of(c,"P",n)); i=i+1; iterate; end
      call fault "BAD_OPERAND","the character '"c"' stands where no word is"
    end
  end
::method peek private
  expose toks at
  use arg k=0
  if at+k>toks~items then return ""; return toks[at+k][1]
::method kind private
  expose toks at
  use arg k=0
  if at+k>toks~items then return ""; return toks[at+k][2]
::method take private
  expose toks at line
  if at>toks~items then call fault "BAD_DIRECTIVE","the program ends in the middle of a statement"
  t=toks[at]; line=t[3]; at=at+1; return t
::method opt private                       /* a word that may stand here */
  use arg w
  if self~peek==w & pos(self~kind,"WOP")>0 then do; self~take; return .true; end; return .false
::method expect private
  use arg w
  if \self~opt(w) then do; if self~peek\=="" then self~take; call fault "BAD_DIRECTIVE","'"w"' is expected here, and not '"self~last"'"; end
::method last private
  expose toks at
  if at<2 then return ""; return toks[at-1][1]
::method toPeriod private
  do while self~peek\=="" & \(self~peek=="." & self~kind=="P"); self~take; end; if self~peek=="." then self~take
::method isVerb private
  use arg w
  return wordpos(w,self~VERBS)>0
/* ---- the divisions before the procedure ---- */
::method divisions private
  expose toks at roots files names line members
  section=""; fd=.nil; stack=.array~new
  do while at<=toks~items
    w=self~peek
    if w=="PROCEDURE" & self~peek(1)=="DIVISION" then leave
    select
      when w=="SELECT" then self~selectFile
      when w=="FD" then do; self~take; t=self~take; fd=files[t[1]]; if fd==.nil then call fault "UNDEFINED_LABEL","FD" t[1] "has no SELECT"; self~toPeriod; end
      when w=="PROGRAM-ID" then do           /* the name is taken here, so that a name which is a reserved word is called that (dev67) */
        self~take; if self~peek=="." then self~take; n=self~peek
        if wordpos(n,"SD RD FD SELECT COPY")>0 then call fault "BAD_DIRECTIVE","the program name" n "is a reserved word of COBOL","Give the program another name."
        self~toPeriod
      end
      when w=="SD" | w=="RD" then call fault "NOT_MODELLED",w": sorting and the report writer"
      when wordpos(w,"WORKING-STORAGE LINKAGE FILE")>0 & self~peek(1)=="SECTION" then do; section=w~left(1); self~toPeriod; end
      when w=="LOCAL-STORAGE" then call fault "NOT_MODELLED","the LOCAL-STORAGE SECTION, which COBOL/400 does not have either"
      when w=="COPY" then do
        self~take; t=self~take; if t[1]\=="DDS-ALL-FORMATS" & t[1]\=="DD-ALL-FORMATS" then call fault "NOT_MODELLED","COPY" t[1],"A source file has no library here; the AS/400 platform puts the member in before this translator sees the program. COPY DDS-ALL-FORMATS OF a file is read."
        if \self~opt("OF") then self~expect("IN"); t=self~take; self~expect("."); if stack~items=0 then call fault "BAD_DIRECTIVE","COPY DDS-ALL-FORMATS stands behind a level 01"
        d=.nil; if members\==.nil then d=members[t[1]]; if d==.nil then call fault "UNDEFINED_LABEL","the file" t[1] "of COPY DDS-ALL-FORMATS is not there"; if \d~isA(.DdsFile) then call fault "BAD_OPERAND",t[1] "is no database file"
        g=self~newItem(d~format,5,section,stack)
        do f over d~fields; if f~dt\=="" | f~varying | f~nul>0 | f~wide then call fault "NOT_MODELLED","the field" f~name "of" t[1] "in COBOL, which is a date, a time, of varying length, UCS-2 or null-capable"; i=self~newItem(f~name,6,section,stack); i~cat="N"; i~digits=f~digits; i~dec=f~decimals; if i~dec=="" then i~dec=0; i~signed=.true; i~usage=word("D P B",max(1,wordpos(f~type,"S P B"))); if f~type=="A" | f~type=="H" then do; i~cat="X"; i~size=f~bytes; end; i~picture="DDS"; end
      end
      when self~kind=="N" & section\=="" then self~entry(section,stack,fd)
      otherwise self~toPeriod
    end
  end
  do n over names~allIndexes; l=names[n]; if l~items>1 then do k=1 to l~items; l[k]~mi=n"."k; end; end
  n=0
  do r over roots
    self~measure(r); n=n+1; r~store=n
    if r~redef\==.nil then do               /* another view of the same bytes: FILE SECTION since dev46, the other sections since dev67 */
      r~store=r~redef~store
      if r~section\=="F" then do
        line=r~line
        first=r~redef; do while first~redef\==.nil; first=first~redef; end
        if r~size>first~size then do           /* IBM lets a level 01 be redefined by a larger one; the storage is that of the largest (dev68) */
          if r~section=="L" then call fault "NOT_MODELLED",r~name "redefines" r~redef~name "in the LINKAGE SECTION and is larger ("r~size "bytes over" first~size"): the bytes are the caller's","Make the first of the two the larger one, with a FILLER at its end."
          if r~size>first~wide then first~wide=r~size
        end
        if self~valued(r) then call fault "BAD_DIRECTIVE",r~name "redefines" r~redef~name "and has a VALUE: the bytes have the value of" r~redef~name
      end
    end
    self~lay(r,1,.array~new,r~store)
  end
  do f over files~allItems
    if \self~checks then leave
    if f~record==.nil then call fault "BAD_DIRECTIVE","the file" f~name "has no FD with a record"; d=.nil; if members\==.nil then d=members[f~database]
    if d==.nil then call fault "UNDEFINED_LABEL","the file" f~database "of SELECT" f~name "is not there","In a source file its DDS stands behind /* CRTPF:" f~database "*/; on the AS/400 platform the file is made before the program."
    if \d~isA(.DdsFile) then call fault "NOT_MODELLED","SELECT" f~name "for" f~database", which is no database file"; f~dds=d; do o over files~allItems; if o\==f & o~database==f~database then call fault "NOT_MODELLED","two SELECT for the one file" f~database; end
    if f~record~size\=d~length then do; line=f~record~line; call fault "BAD_OPERAND","the record" f~record~name "has" f~record~size "bytes, and the file" f~database "has records of" d~length,"COPY DDS-ALL-FORMATS OF" f~database "gives the fields of the file."; end
    if f~keyed & d~keys~items=0 then call fault "BAD_OPERAND","SELECT" f~name "says INDEXED, and the file" f~database "has no key"
    if \f~keyed & d~keys~items>0 then f~access="S"
    if f~keyed then do; k=0; do x over d~keys; k=k+x~bytes; end; f~keyLength=k
      if f~keyName\=="" then do; i=self~find(f~keyName,.array~new); if i==.nil then call fault "UNDEFINED_LABEL","RECORD KEY" f~keyName "is not declared"; if i~offset\=d~keys[1]~from then call fault "BAD_OPERAND","RECORD KEY" f~keyName "stands at byte" i~offset "of the record, and the key of" f~database "at" d~keys[1]~from; end
    end
  end
::method selectFile private
  expose files
  self~take; t=self~take; f=.CobolFile~new(t[1]); if files[t[1]]\==.nil then call fault "LABEL_TWICE","there are two SELECT" t[1]; files[t[1]]=f
  do while \(self~peek=="." & self~kind=="P")
    w=self~take[1]
    select
      when w=="ASSIGN" then do; self~opt("TO"); a=self~take[1]; parse var a dev "-" rest; if wordpos(dev,"DATABASE DISK")=0 then call fault "NOT_MODELLED","ASSIGN TO" a,"Modelled: DATABASE-name, a physical file."; f~database=rest~word(1); if rest=="" then call fault "BAD_OPERAND","ASSIGN TO" a "names no file"; end
      when w=="ORGANIZATION" | w=="ORGANISATION" then do; self~opt("IS"); o=self~take[1]; if o=="INDEXED" then f~keyed=.true; else if o\=="SEQUENTIAL" then call fault "NOT_MODELLED","ORGANIZATION" o; end
      when w=="INDEXED" then f~keyed=.true
      when w=="SEQUENTIAL" then nop
      when w=="ACCESS" then do; self~opt("MODE"); self~opt("IS"); o=self~take[1]; if wordpos(o,"SEQUENTIAL RANDOM DYNAMIC")=0 then call fault "BAD_OPERAND","ACCESS" o; f~access=o~left(1); end
      when w=="RECORD" then do; self~opt("KEY"); self~opt("IS"); k=self~take[1]; if k\=="EXTERNALLY-DESCRIBED-KEY" then f~keyName=k; end
      when w=="FILE" | w=="STATUS" then do; self~opt("STATUS"); self~opt("IS"); f~status=self~take[1]; end
      when w=="OPTIONAL" then nop
      otherwise call fault "NOT_MODELLED",w "in SELECT"
    end
  end
  self~take
::method newItem private
  expose names roots line
  use arg name,level,section,stack
  i=.CobolItem~new(name,level); i~section=section; i~line=line
  if level=1 | level=77 then do; stack~empty; roots~append(i); end
  else do
    if stack~items=0 then call fault "BAD_DIRECTIVE","level" level "stands before a level 01"
    do while stack~lastItem~level>=level; ignore=stack~remove(stack~items); if stack~items=0 then call fault "BAD_DIRECTIVE","level" level "has no item above it"; end
    p=stack~lastItem; if p~picture\=="" then call fault "BAD_DIRECTIVE",p~name "has a picture and items under it"; p~kids~append(i); i~parent=p; i~usage=p~usage
  end
  stack~append(i); if \i~filler then do; if names[name]==.nil then names[name]=.array~new; names[name]~append(i); end
  return i
::method entry private                     /* a level, a name, and its clauses */
  expose conds names indexes roots line
  use arg section,stack,fd
  lv=self~take[1]; if \lv~datatype("W") then call fault "BAD_OPERAND","'"lv"' is no level number"; lv=lv~strip("L","0"); if lv=="" then lv=0
  name="FILLER"; if self~kind=="W" & wordpos(self~peek,"PIC PICTURE VALUE VALUES USAGE OCCURS REDEFINES COMP COMP-3 COMP-4 BINARY PACKED-DECIMAL DISPLAY COMPUTATIONAL COMPUTATIONAL-3 COMPUTATIONAL-4 SIGN JUSTIFIED JUST BLANK SYNC SYNCHRONIZED INDEX")=0 then name=self~take[1]
  if lv=88 then do
    if stack~items=0 then call fault "BAD_DIRECTIVE","level 88 stands before any item"; if \self~opt("VALUE") then self~expect("VALUES"); if \self~opt("IS") then self~opt("ARE"); v=.array~new
    do while \(self~peek=="." & self~kind=="P"); a=self~literal; z=a; if self~opt("THRU") | self~opt("THROUGH") then z=self~literal; v~append(.array~of(a,z)); end
    self~take; if conds[name]\==.nil then call fault "LABEL_TWICE","there are two condition names" name; conds[name]=.array~of(stack~lastItem,v); return
  end
  if lv=66 then call fault "NOT_MODELLED","level 66, RENAMES"; if lv<1 | (lv>49 & lv\=77) then call fault "BAD_OPERAND","level" lv
  i=self~newItem(name,lv,section,stack)
  if section=="F" then do; if fd==.nil then call fault "BAD_DIRECTIVE","a record of the FILE SECTION stands before its FD"; if lv=1 then do; if fd~record==.nil then fd~record=i; else i~redef=fd~record; end; end
  do while \(self~peek=="." & self~kind=="P")
    w=self~take[1]
    select
      when w=="PIC" | w=="PICTURE" then do; if self~kind\=="I" then call fault "BAD_OPERAND","PICTURE without a picture"; self~picture(i,self~take[1]); end
      when w=="USAGE" then self~opt("IS")
      when w=="IS" then nop
      when wordpos(w,"COMP-3 COMPUTATIONAL-3 PACKED-DECIMAL")>0 then i~usage="P"
      when wordpos(w,"COMP COMP-4 COMPUTATIONAL COMPUTATIONAL-4 BINARY")>0 then i~usage="B"
      when w=="DISPLAY" then i~usage="D"
      when w=="INDEX" then do; i~usage="B"; i~cat="N"; i~digits=9; i~signed=.true; i~picture="INDEX"; end
      when wordpos(w,"COMP-1 COMP-2 COMPUTATIONAL-1 COMPUTATIONAL-2 POINTER")>0 then call fault "NOT_MODELLED","USAGE" w
      when w=="VALUE" then do; self~opt("IS"); i~value=self~literal; end
      when w=="REDEFINES" then do
        t=self~take[1]; r=.nil; if i~parent==.nil then do x over roots; if x~name==t & x\==i then r=x; end; else do x over i~parent~kids; if x~name==t & x\==i then r=x; end
        if r==.nil then call fault "UNDEFINED_LABEL",name "redefines" t", and no item of that name stands on its level"; if i~parent==.nil then do; if section=="F" then call fault "BAD_DIRECTIVE","REDEFINES on a record of the FILE SECTION","The records under one FD are views of the same record already."; if r~section\==section then call fault "BAD_DIRECTIVE",name "redefines" t", which stands in another section"; end; i~redef=r
      end
      when w=="OCCURS" then do
        n=self~take[1]; if \n~datatype("W") then call fault "BAD_OPERAND","OCCURS" n; if n<1 then call fault "BAD_OPERAND","OCCURS" n; if self~opt("TO") | self~peek=="DEPENDING" then call fault "NOT_MODELLED","OCCURS ... DEPENDING ON"
        if lv=1 | lv=77 then call fault "BAD_DIRECTIVE","OCCURS stands on level 01 or 77"; i~occurs=n%1; i~repeats=.true; self~opt("TIMES")
        if self~peek=="ASCENDING" | self~peek=="DESCENDING" then call fault "NOT_MODELLED","a key of a table, for SEARCH ALL"
        if self~opt("INDEXED") then do; self~opt("BY"); do while self~kind=="W" & wordpos(self~peek,"PIC PICTURE VALUE USAGE")=0 & \(self~peek=="."); x=self~take[1]; indexes[x]=1; end; end
      end
      when w=="SYNC" | w=="SYNCHRONIZED" then do; if \self~opt("LEFT") then self~opt("RIGHT"); end
      when w=="SIGN" then call fault "NOT_MODELLED","the SIGN clause","A zoned number has its sign in the zone of its last digit, as the machine has it."
      when w=="JUSTIFIED" | w=="JUST" then call fault "NOT_MODELLED","JUSTIFIED"
      when w=="BLANK" then call fault "NOT_MODELLED","BLANK WHEN ZERO","A picture of Z shows blanks for zeros before the last digit."
      otherwise call fault "BAD_DIRECTIVE","'"w"' is no clause of a data item"
    end
  end
  self~take
::method literal private                   /* of VALUE and of level 88 -> .Array(kind, text): N a number, C characters, H bytes in hexadecimal, F a figure */
  t=self~take
  select
    when t[2]=="S" then return .array~of("C",t[1])
    when t[2]=="H" then return .array~of("H",t[1])
    when t[2]=="N" then return .array~of("N",t[1])
    when t[2]=="O" & pos(t[1],"+-")>0 & self~kind=="N" then do; n=self~take[1]; if t[1]=="-" then n="-"n; return .array~of("N",n); end
    when t[1]=="ALL" then do; x=self~take; if x[2]\=="S" then call fault "BAD_OPERAND","ALL needs a literal in quotes"; return .array~of("F","ALL" x[1]); end
    when wordpos(t[1],self~FIGURES)>0 then return .array~of("F",t[1])
    otherwise call fault "BAD_OPERAND","'"t[1]"' is no literal"
  end
::method picture private
  use arg i,p
  i~picture=p; x=""; k=1
  do while k<=p~length                     /* 9(4) is 9999 */
    c=p~subchar(k); if p~subchar(k+1)=="(" then do; e=p~pos(")",k); if e=0 then call fault "BAD_OPERAND","the picture" p "has an open bracket"; n=p~substr(k+2,e-k-2); if \n~datatype("W") then call fault "BAD_OPERAND","the picture" p; x=x||copies(c,n); k=e+1; end; else do; x=x||c; k=k+1; end
  end
  if x=="" then call fault "BAD_OPERAND","an empty picture"
  if x~verify("XA9")=0 & x~verify("XA","M")>0 then do; i~cat="X"; i~size=x~length; return; end
  if x~verify("9SV")=0 then do
    i~cat="N"; i~signed=(x~left(1)=="S"); if x~lastPos("S")>1 then call fault "BAD_OPERAND","the picture" p": S stands first"; i~digits=x~countStr("9"); v=x~pos("V"); if v>0 then i~dec=x~substr(v)~countStr("9")
    if i~digits=0 | i~digits>31 then call fault "BAD_OPERAND","the picture" p "has" i~digits "digits; 1 to 31 are modelled"; return
  end
  if x~pos("P")>0 then call fault "NOT_MODELLED","P in a picture"; if x~verify("9Z*,.B0/+-CRD$V")>0 then call fault "BAD_OPERAND","the picture" p
  i~cat="E"; i~size=x~length-x~countStr("V"); i~picture=x
/* sizes, places, and what is in storage at the start */
::method measure private
  use arg i
  if i~kids~items=0 then do
    if i~cat=="G" then do; line=i~line; call fault "BAD_DIRECTIVE","the item" i~name "has no picture"; end
    if i~cat=="N" then do
      if i~usage=="D" then i~size=i~digits; else if i~usage=="P" then i~size=i~digits%2+1
      else do; if i~dec>0 then call fault "NOT_MODELLED","a binary number with decimal places:" i~name,"COMP-3 has them."; if i~digits>9 then call fault "NOT_MODELLED","a binary number of more than 9 digits:" i~name,"COMP-3 takes 31."; i~size=2; if i~digits>4 then i~size=4; end
    end
    return i~size
  end
  s=0; do k over i~kids; z=self~measure(k)*k~occurs; if k~redef==.nil then s=s+z; end
  i~size=s; i~cat="G"; return s
::method lay private
  use arg i,offset,dims,store
  i~offset=offset; i~store=store; d=dims; if i~repeats then do; d=dims~copy; d~append(.array~of(i~size,i~occurs)); end; i~dims=d
  o=offset; do k over i~kids; if k~redef\==.nil then self~lay(k,k~redef~offset,d,store); else do; self~lay(k,o,d,store); o=o+k~size*k~occurs; end; end
::method image private                     /* the bytes of one occurrence */
  use arg i
  v=i~value
  if i~kids~items>0 then do
    b=""; do k over i~kids; if k~redef==.nil then b=b||copies(self~image(k),k~occurs); end
    if v\==.nil then b=self~bytesOf(v,i~size)
    return b
  end
  if i~cat=="N" then do
    if v==.nil then return self~encode(i,0); if v[1]=="N" then return self~encode(i,v[2]); if v[1]=="F" & v[2]~left(4)=="ZERO" then return self~encode(i,0)
    if i~usage=="D" then return self~bytesOf(v,i~size); line=i~line; call fault "BAD_OPERAND","the VALUE of" i~name "is no number"
  end
  if v==.nil then return copies("40"x,i~size)
  if v[1]=="N" then do; if i~cat=="E" then return toEbcdic(v[2]~left(i~size)); line=i~line; call fault "BAD_OPERAND","the VALUE of" i~name "is a number, and its picture has characters"; end
  return self~bytesOf(v,i~size)
::method bytesOf private
  use arg v,size
  select case v[1]
    when "C" then return toEbcdic(v[2])~left(size,"40"x)
    when "H" then return v[2]~x2c~left(size,"40"x)
    when "N" then return toEbcdic(v[2])~left(size,"40"x)
    otherwise return copies(self~fillBytes(v[2]),size)~left(size)
  end
::method fillBytes private
  use arg f
  select
    when f~left(4)=="ZERO" then return "F0"x
    when f~left(5)=="SPACE" then return "40"x
    when f~left(4)=="HIGH" then return "FF"x
    when f~left(3)=="LOW" then return "00"x
    when f~left(5)=="QUOTE" then return "7F"x
    otherwise return toEbcdic(f~substr(5))
  end
::method encode private
  use arg i,number
  if \number~datatype("N") then call fault "BAD_OPERAND","'"number"' is no number"
  negative=(number<0); s=trunc(abs(number)*10**i~dec); if s~length>i~digits then do; line=i~line; call fault "BAD_OPERAND","the VALUE" number "does not fit into" i~name; end
  if negative & \i~signed then do; line=i~line; call fault "BAD_OPERAND","the VALUE of" i~name "is negative, and its picture has no S"; end
  s=s~right(i~digits,"0")
  if i~usage=="D" then do; h=""; do c over s~makearray(""); h=h||"F"||c; end; if negative then h=h~left(h~length-2)||"D"||s~right(1); return h~x2c; end
  if i~usage=="P" then return (s~right(i~size*2-1,"0")||word("F D",1+negative))~x2c
  if negative then s=0-s; return d2c(s,i~size)
::method valued private                    /* has this item, or one under it, a VALUE? */
  use arg i
  if i~value\==.nil then return .true
  do k over i~kids; if self~valued(k) then return .true; end
  return .false
::method declarations private
  expose roots using
  use arg out
  do r over roots
    if r~redef\==.nil then nop
    else if r~section=="L" then do; if r~given then out~append("DCL DD .S."r~store "CHAR("r~size") PARM;"); end
    else do                                  /* the bytes behind the first record, which only a larger view of it sees, are blanks */
      z=r~size; img=self~image(r); if r~wide>z then do; z=r~wide; img=img~left(z,"40"x); end
      out~append("DCL DD .S."r~store "CHAR("z") STAT INIT(X'"||img~c2x||"');")
    end
  end
  do r over roots; if r~section\=="L" | r~given then self~declare(r,out); end
::method declare private
  expose names
  use arg i,out
  if \i~filler then do
    if i~dims~items=0 then out~append("DCL DD" i~mi i~type "DEF(.S."i~store") POS("i~offset");")
    else do; out~append("DCL SPCPTR .Q."i~mi";"); out~append("DCL DD" i~mi i~type "BAS(.Q."i~mi");"); end
    i~made=.true
  end
  do k over i~kids; self~declare(k,out); end
::method find private                      /* an item by its name and the names above it, or .nil */
  expose names
  use arg name,quals
  l=names[name]; if l==.nil then return .nil; found=.array~new
  do i over l
    ok=.true; p=i~parent
    do q over quals; do while p\==.nil; if p~name==q then leave; p=p~parent; end; if p==.nil then do; ok=.false; leave; end; p=p~parent; end
    if ok then found~append(i)
  end
  if found~items=0 then return .nil; if found~items>1 then call fault "BAD_OPERAND","there are" found~items "items" name,"Say which: "name" OF the group it is in."
  return found[1]
/* ---- code ---- */
::method emit private
  expose code note here
  use arg t
  t=here~left(max(10,here~length+1))||t; here=""
  if note\=="" then do; t=t~left(max(64,t~length+1))"/*" note~changestr("*/","* /") "*/"; note=""; end
  code~append(t)
::method place private
  expose here
  use arg l
  here=here||l":"
::method fresh private                     /* @ a label, $N a number, $B a binary number, $C characters, $Z a zoned number with its characters $Z.C */
  expose label decls temps
  use arg kind,length=0
  if kind=="@" then do; label=label+1; return "@"label; end
  temps=temps+1; n=kind||temps
  select case kind
    when "$N" then decls~append("DCL DD" n "PKD(31,9) AUTO;")
    when "$B" then decls~append("DCL DD" n "BIN(4) AUTO;")
    when "$C" then decls~append("DCL DD" n "CHAR("length") AUTO;")
    when "$T" then decls~append("DCL DD" n "PKD(31,"length") AUTO;")
    otherwise do; decls~append("DCL DD" n "ZND("length",0) AUTO;"); decls~append("DCL DD" n".C CHAR("length") DEF("n");"); end
  end
  return n
::method capture private                   /* what is emitted from now on is kept apart; -> the keeper */
  expose code here
  k=.array~of(code,here); code=.array~new; here=""; return k
::method captured private                  /* -> what was kept apart, and the code is the old one again */
  expose code here
  use arg k
  c=code; if here\=="" then call fault "INTERNAL_ERROR","a label stands at the end of a captured piece"; code=k[1]; here=k[2]; return c
::method flush private                     /* a kept piece goes into the code */
  expose code here
  use arg lines
  if lines==.nil then return
  do l over lines; if here\=="" & l~isA(.string) then do; l=here~left(max(10,here~length+1))||l~strip("L"); here=""; end; code~append(l); end
::method quoted private
  use arg t
  if t=="" then t=" "
  if t~verify("'""","M")=0 & t~length<200 & t~verify(xrange("20"x,"7E"x))=0 then return '"'t'"'
  return "X'"c2x(toEbcdic(t))"'"
::method fillOf private                    /* a figure as a literal of one character */
  use arg f
  h=self~fillBytes(f)~c2x; return "X'"||h||"'"
/* ---- operands ---- */
::method isOperand private
  expose names indexes
  k=self~kind; w=self~peek
  if k=="S" | k=="H" | k=="N" then return .true; if k=="O" & (w=="-" | w=="+") & self~kind(1)=="N" then return .true
  if k\=="W" then return .false; if wordpos(w,self~FIGURES)>0 then return .true
  return names[w]\==.nil | indexes[w]\==.nil
::method number private                    /* a literal number as a value */
  use arg n
  v=.CobolValue~new("N","P'"n"'"); v~const=n; d=n~strip("L","-")~strip("L","+"); p=d~pos("."); if p>0 then v~dec=d~length-p; v~digits=d~length-(p>0); v~signed=(n<0); return v
::method operand private                   /* a literal, a figure or an item; read: it is a source */
  use arg read=.true
  k=self~kind; w=self~peek
  select
    when k=="S" then do; self~take; v=.CobolValue~new("C",self~quoted(w)); v~const=w; v~size=max(1,w~length); return v; end
    when k=="H" then do; self~take; v=.CobolValue~new("C","X'"w"'"); v~const=fromEbcdic(w~x2c); v~size=w~length%2; return v; end
    when k=="N" then do; self~take; return self~number(w); end
    when k=="O" & (w=="-" | w=="+") & self~kind(1)=="N" then do; self~take; n=self~take[1]; if w=="-" then n="-"n; return self~number(n); end
    when k=="W" & wordpos(w,self~FIGURES)>0 then do; self~take; v=.CobolValue~new("F"); v~fig=w; if w=="ALL" then do; t=self~take; if t[2]\=="S" | t[1]=="" then call fault "BAD_OPERAND","ALL needs a literal in quotes"; v~fig="ALL" t[1]; end; return v; end
    when k=="W" then return self~ref(read)
    otherwise do; if w\=="" then self~take; call fault "BAD_OPERAND","'"w"' stands where a literal or a data name is expected"; end
  end
::method ref private                       /* NAME [OF GROUP] [(subscripts)] [(from:length)] */
  expose names indexes roots
  use arg read=.true
  name=self~take[1]; quals=.array~new; do while self~peek=="OF" | self~peek=="IN"; self~take; quals~append(self~take[1]); end
  if names[name]==.nil & indexes[name]\==.nil then do; if indexes[name]==1 then do; self~decls~append("DCL DD .IX."name "BIN(4) STAT INIT(1);"); indexes[name]=2; end; v=.CobolValue~new("N",".IX."name); v~digits=9; v~signed=.true; return v; end
  i=self~find(name,quals); if i==.nil then call fault "UNDEFINED_LABEL","'"name"' is not declared"
  r=i; do while r~parent\==.nil; r=r~parent; end; if r~section=="L" & \r~given then call fault "BAD_OPERAND",name "is in the LINKAGE SECTION, and" r~name "is not in USING of the PROCEDURE DIVISION"
  keep=self~capture; fixed=i~offset-1; moving=""
  if i~dims~items>0 then do
    if \self~opt("(") then call fault "BAD_OPERAND",name "is in a table and has no subscript"
    do d over i~dims
      if self~peek==")" then call fault "BAD_OPERAND",name "needs" i~dims~items "subscripts"
      if self~kind=="N" then do; s=self~take[1]; if \s~datatype("W") then call fault "BAD_OPERAND","the subscript" s; if s<1 | s>d[2] then call fault "BAD_OPERAND","the subscript" s "of" name "is outside of 1 to" d[2]; fixed=fixed+(s-1)*d[1]; end
      else do
        x=self~ref(.true); if x~kind\=="N" then call fault "BAD_OPERAND","a subscript of" name "is no number"; delta=0; if self~kind=="O" & (self~peek=="+" | self~peek=="-") then do; o=self~take[1]; n=self~take[1]; if \n~datatype("W") then call fault "BAD_OPERAND","the subscript of" name; delta=n; if o=="-" then delta=0-n; end
        fixed=fixed+(delta-1)*d[1]; b=self~fresh("$B"); self~emit("MULT" b"," x~text"," d[1]";"); if moving=="" then moving=b; else self~emit("ADDN" moving"," moving"," b";")
      end
    end
    self~expect(")")
    if moving=="" then moving=fixed; else self~emit("ADDN" moving"," moving"," fixed";")
    self~emit("SETSPP .Q."i~mi", .S."i~store";"); if moving\==0 then self~emit("ADDSPP .Q."i~mi", .Q."i~mi"," moving";")
  end
  v=.CobolValue~new("C"); v~item=i; v~size=i~size
  if i~dims~items=0 then do; v~base=".S."i~store; v~at=i~offset; v~whole=.false; end
  else do; if \i~twin then do; self~decls~append("DCL DD" i~mi".C CHAR("i~size") BAS(.Q."i~mi");"); i~twin=.true; end; v~base=i~mi".C"; end
  if i~cat=="N" then do; v~kind="N"; v~text=i~mi; v~digits=i~digits; v~dec=i~dec; v~signed=i~signed; if i~usage\=="D" then v~base=.nil; end
  if i~dims~items>0 & read then do          /* its pointer may go elsewhere before it is used: a copy */
    if v~base\==.nil then do; c=self~fresh("$C",i~size); self~emit("CPYBLA" c"," v~base";"); v~base=c; end
    if v~kind=="N" then do; n=self~fresh("$N"); self~emit("CPYNV" n"," i~mi";"); v~text=n; end
  end
  if self~peek=="(" & self~kind=="P" then do  /* a part of it */
    self~take; if v~base==.nil then call fault "NOT_MODELLED","a part of" name", which is no number in characters"
    a=self~expr; self~expect(":"); n=.nil; if self~peek\==")" then n=self~expr; self~expect(")"); if a~kind\=="N" then call fault "BAD_OPERAND","the place of a part of" name
    if a~const\==.nil then do; if \a~const~datatype("W") then call fault "BAD_OPERAND","the place" a~const "of a part of" name; if a~const<1 | a~const>i~size then call fault "BAD_OPERAND","the place" a~const "is outside of" name", which has" i~size "characters"; from=a~const%1; end; else from=""
    if n==.nil then do; if from=="" then call fault "NOT_MODELLED","a part of" name "from a place in a variable and without a length"; size=i~size-from+1; end
    else if n~const\==.nil then do; size=n~const; if \size~datatype("W") then call fault "BAD_OPERAND","the length" size "of a part of" name; size=size%1; over=.false; if from\=="" then over=(from+size-1>i~size); if size<1 | over then call fault "BAD_OPERAND","the part ("a~const":"size") is outside of" name", which has" i~size "characters"; end
    else do; b=self~fresh("$B"); self~emit("CPYNV" b"," n~text";"); size=b; end
    if from=="" then do; b=self~fresh("$B"); self~emit("ADDN" b"," a~text"," v~at-1";"); v~at=b; end; else v~at=v~at+from-1
    v~whole=.false; v~kind="C"; v~size=size; if \size~datatype("W") then do; v~size=""; v~span=size; end; v~item=.nil
  end
  if v~kind=="C" then v~text=v~chars
  c=self~captured(keep); if read then self~flush(c); else v~pre=c
  return v
::method ready private                     /* a receiver is used now */
  use arg v
  self~flush(v~pre); v~pre=.nil
::method num private                       /* a value as a numeric operand */
  use arg v
  if v~kind=="N" then return v~text
  if v~kind=="F" then do; if v~fig~left(4)=="ZERO" then return "P'0'"; call fault "BAD_OPERAND",v~fig "stands where a number is expected"; end
  if v~const\==.nil then do; if v~const~datatype("W") then return "P'"v~const"'"; call fault "BAD_OPERAND","'"v~const"' stands where a number is expected"; end
  if v~size=="" | v~size>31 then call fault "BAD_OPERAND","characters of that length are no number"
  z=self~fresh("$Z",v~size); self~emit("CPYBLA" z".C," v~text";"); return z
::method chr private                       /* a value as characters -> .Array(operand, length) */
  use arg v
  if v~kind=="C" then return .array~of(v~text,v~size)
  if v~kind=="F" then call fault "BAD_OPERAND",v~fig "cannot stand here"
  if v~const\==.nil then do; d=v~const~strip("L","-"); if \d~datatype("W") then call fault "BAD_OPERAND","the number" v~const "has decimal places, and characters are wanted"; return .array~of(self~quoted(d),d~length); end
  if v~base\==.nil & v~dec=0 & \v~signed then return .array~of(v~chars,v~size)
  if v~dec>0 then call fault "BAD_OPERAND","a number with decimal places stands where characters are wanted","Move it to an edited item first."
  z=self~fresh("$Z",v~digits); self~emit("EXTRMAG" z"," v~text";"); return .array~of(z".C",v~digits)
/* ---- arithmetic ---- */
::method expr private
  v=self~term
  do while self~kind=="O" & (self~peek=="+" | self~peek=="-"); o=self~take[1]; v=self~calc(o,v,self~term); end
  return v
::method term private
  v=self~factor
  do while self~kind=="O" & (self~peek=="*" | self~peek=="/" | self~peek=="**"); o=self~take[1]; if o=="**" then call fault "NOT_MODELLED","** in an expression"; v=self~calc(o,v,self~factor); end
  return v
::method factor private
  if self~kind=="O" & (self~peek=="-" | self~peek=="+") & self~kind(1)\=="N" then do; o=self~take[1]; v=self~factor; if o=="-" then return self~calc("-",self~number(0),v); return v; end
  if self~peek=="(" & self~kind=="P" then do; self~take; v=self~expr; self~expect(")"); return v; end
  return self~operand
::method calc private
  use arg o,x,y
  a=self~num(x); b=self~num(y)
  if x~const\==.nil & y~const\==.nil & o\=="/" then do; if o=="+" then n=x~const+y~const; else if o=="-" then n=x~const-y~const; else n=x~const*y~const; return self~number(n); end
  r=""; sc=""
  if self~dmax\=="" then do                 /* in a COMPUTE.  IBM's table of intermediate results: + - the greater, * the sum, / (d2 - d1) or dmax, whichever is greater */
    dx=x~scale; if dx=="" then do; dx=x~dec; self~dmax=max(self~dmax,dx); end
    dy=y~scale; if dy=="" then do; dy=y~dec; if o\=="/" then self~dmax=max(self~dmax,dy); end
    select case o
      when "*" then sc=min(9,dx+dy)
      when "/" then do; sc=min(9,max(dx-dy,self~dmax)); self~divided=.true; r=self~fresh("$T",sc); end       /* the quotient is cut there, not rounded */
      otherwise sc=max(dx,dy)
    end
  end
  if r=="" then r=self~fresh("$N")
  self~emit(word("ADDN SUBN MULT DIV",wordpos(o,"+ - * /")) r"," a"," b";"); v=.CobolValue~new("N",r); v~digits=22; v~dec=9; v~signed=.true; v~scale=sc; return v
::method compute private                   /* the expression of COMPUTE.  dmax is only known when the whole expression was read: so an expression that divides is read twice */
  expose at
  use arg rs
  d=0; do r over rs; i=r[1]~item; if i\==.nil then if i~dec~datatype("W") then d=max(d,i~dec+r[2]); end      /* ROUNDED needs one place more */
  mark=at; self~dmax=d; self~divided=.false; keep=self~capture
  v=self~expr; c=self~captured(keep)
  if self~divided then do; at=mark; keep=self~capture; v=self~expr; c=self~captured(keep); end      /* now with dmax as the whole expression gives it; what the first reading wrote is dropped */
  self~flush(c); self~dmax=""
  return v
::method store private                     /* a number into a receiver */
  use arg r,text,rounded=.false
  i=r~item; if i==.nil then call fault "BAD_OPERAND","a part of an item cannot take the result of arithmetic"
  if i~cat=="E" then do; self~edit(r,text,rounded); return; end
  if i~cat\=="N" then call fault "BAD_OPERAND",i~name "is no number"
  if \i~signed then do; t=self~fresh("$N"); self~emit("EXTRMAG" t"," text";"); text=t; end
  self~emit("CPYNV"copies("(R)",rounded) r~text"," text";")
::method fits private                      /* does a number fit?  else to the label */
  use arg r,text,bad
  i=r~item; if i==.nil then return; n=i~digits-i~dec; if i~cat=="E" then do; x=i~picture; p=x~verify(".V","M"); if p>0 then x=x~left(p-1); n=x~countStr("9")+x~countStr("Z")+x~countStr("*"); do c over .array~of("+","-","$"); if x~countStr(c)>1 then n=n+x~countStr(c)-1; end; end
  t=self~fresh("$N"); self~emit("EXTRMAG" t"," text";"); self~emit("CMPNV(B)" t", P'1"copies("0",n)"' / NLO("bad");")
::method sizeAhead private
  w=self~peek; x=self~peek(1)
  return (w=="ON" & x=="SIZE") | (w=="SIZE" & x=="ERROR") | (w=="NOT" & (x=="ON" | x=="SIZE"))
/* list: .Array of .Array(how, receiver, operand, rounded, more).  how: = the operand; + - * / the receiver and the operand; R the remainder */
::method results private
  use arg list,endWord
  bad=""; if self~sizeAhead then bad=self~fresh("@")
  do e over list
    r=e[2]; self~ready(r); t=e[3]
    select case e[1]
      when "=" then nop
      when "D" then do; if bad\=="" then self~emit("CMPNV(B)" e[5][2]", P'0' / EQ("bad");"); self~emit("DIV" t"," e[5][1]"," e[5][2]";"); end
      when "R" then do; n=self~fresh("$N"); self~emit("MULT" n"," e[5][3]~text"," e[5][2]";"); m=self~fresh("$N"); self~emit("SUBN" m"," e[5][1]"," n";"); t=m; end
      otherwise do; if e[1]=="/" & bad\=="" then self~emit("CMPNV(B)" t", P'0' / EQ("bad");"); n=self~fresh("$N"); self~emit(word("ADDN SUBN MULT DIV",wordpos(e[1],"+ - * /")) n"," r~text"," t";"); t=n; end
    end
    if bad\=="" then self~fits(r,t,bad); self~store(r,t,e[4])
  end
  if bad\=="" then do
    ok=self~fresh("@"); done=self~fresh("@"); self~emit("B" ok";"); self~place(bad)
    if self~peek\=="NOT" then do; self~opt("ON"); self~expect("SIZE"); self~expect("ERROR"); self~statements; end
    self~emit("B" done";"); self~place(ok)
    if self~opt("NOT") then do; self~opt("ON"); self~expect("SIZE"); self~expect("ERROR"); self~statements; end
    self~place(done)
  end
  self~opt(endWord)
::method receivers private                 /* names, each with ROUNDED or without -> .Array of .Array(receiver, rounded) */
  out=.array~new
  do while self~kind=="W" & self~isOperand & wordpos(self~peek,self~FIGURES)=0; r=self~ref(.false); out~append(.array~of(r,self~opt("ROUNDED"))); end
  if out~items=0 then call fault "BAD_OPERAND","a receiver is missing behind" self~last; return out
::method sum private                       /* operands up to a word -> their sum */
  v=self~expr; do while self~isOperand; v=self~calc("+",v,self~operand); end; return v
/* ---- conditions: a tree first, then the branches ---- */
::method cond private
  expose subject operator
  subject=.nil; operator=""; return self~orCond
::method orCond private
  a=self~andCond; do while self~opt("OR"); a=.array~of("OR",a,self~andCond); end; return a
::method andCond private
  a=self~notCond; do while self~opt("AND"); a=.array~of("AND",a,self~notCond); end; return a
::method relAhead private                  /* does a relation begin here? */
  use arg k=0
  w=self~peek(k); return (self~kind(k)=="O" & wordpos(w,"= < > <= >= <>")>0) | (self~kind(k)=="W" & wordpos(w,"EQUAL GREATER LESS")>0)
::method notCond private
  if self~peek=="NOT" & \self~relAhead(1) then do; self~take; return .array~of("NOT",self~notCond); end
  return self~simple
::method groupAhead private                /* is the bracket here one of a condition? */
  expose toks at conds
  depth=0; k=at
  do while k<=toks~items
    t=toks[k]; if t[2]=="P" & t[1]=="(" then depth=depth+1; if t[2]=="P" & t[1]==")" then do; depth=depth-1; if depth=0 then return .false; end
    if t[2]=="P" & t[1]=="." then return .false
    if t[2]=="O" & wordpos(t[1],"= < > <= >= <>")>0 then return .true; if t[2]=="W" & (wordpos(t[1],"AND OR NOT EQUAL GREATER LESS NUMERIC ALPHABETIC POSITIVE NEGATIVE IS")>0 | conds[t[1]]\==.nil) then return .true
    k=k+1
  end
  return .false
::method simple private
  expose conds subject operator
  if self~peek=="(" & self~kind=="P" then if self~groupAhead then do; self~take; c=self~orCond; self~expect(")"); return c; end
  keep=self~capture
  if self~kind=="W" & conds[self~peek]\==.nil then do
    n=self~take[1]; c=conds[n]; i=c[1]; v=self~itemRef(i,.true); return .array~of("88",v,c[2],self~captured(keep))
  end
  negative=.false; x=subject; short=(self~relAhead | (self~peek=="NOT" & self~relAhead(1))) & subject\==.nil
  if \short then x=self~expr
  self~opt("IS"); if self~opt("NOT") then negative=.true
  w=self~peek; o=""
  select
    when self~kind=="O" & wordpos(w,"= < > <= >= <>")>0 then do; self~take; o=w; end
    when w=="EQUAL" then do; self~take; self~opt("TO"); o="="; end
    when w=="GREATER" | w=="LESS" then do; self~take; self~opt("THAN"); o=word("> <",1+(w=="LESS")); if self~peek=="OR" & self~peek(1)=="EQUAL" then do; self~take; self~take; self~opt("TO"); o=o"="; end; end
    when w=="NUMERIC" | w=="ALPHABETIC" then do; self~take; return self~negated(negative,.array~of("CLASS",x,w,self~captured(keep))); end
    when w=="ALPHABETIC-UPPER" | w=="ALPHABETIC-LOWER" then call fault "NOT_MODELLED","the class" w
    when w=="POSITIVE" | w=="NEGATIVE" | (wordpos(w,"ZERO ZEROS ZEROES")>0 & \short & x~kind=="N") then do; self~take; return self~negated(negative,.array~of("REL",word("> < =",wordpos(w~left(3),"POS NEG ZER")),x,self~number(0),self~captured(keep))); end
    otherwise nop
  end
  if o=="" then do                         /* A = 1 OR 2: the subject and the relation of before */
    if subject==.nil | operator=="" | negative then do; c=self~captured(keep); if self~peek\=="" then self~take; call fault "BAD_OPERAND","a condition needs a relation here, and '"self~last"' is none"; end
    return .array~of("REL",operator,subject,x,self~captured(keep))
  end
  if negative then o=word("<> >= <= < > =",wordpos(o,"= < > >= <= <>"))
  y=self~expr; subject=x; operator=o
  return .array~of("REL",o,x,y,self~captured(keep))
::method negated private
  use arg negative,node
  if negative then return .array~of("NOT",node); return node
::method itemRef private                   /* an item that a condition name or SET names, with its subscripts when it is in a table */
  expose toks at line
  use arg i,read
  toks~insert(.array~of(i~name,"W",line),at-1); q=i~parent; k=at+1                          /* as if its name stood here; the names above it make it the only one */
  do while q\==.nil; if \q~filler then do; toks~insert(.array~of("OF","W",line),k-1); toks~insert(.array~of(q~name,"W",line),k); k=k+2; end; q=q~parent; end
  return self~ref(read)
::method jump private                      /* to the label when the condition is as sense says */
  use arg c,l,sense
  select case c[1]
    when "NOT" then self~jump(c[2],l,\sense)
    when "OR", "AND" then do
      if (c[1]=="OR")==sense then do; self~jump(c[2],l,sense); self~jump(c[3],l,sense); end
      else do; skip=self~fresh("@"); self~jump(c[2],skip,\sense); self~jump(c[3],l,sense); self~place(skip); end
    end
    when "REL" then do; self~flush(c[5]); self~compare(c[2],c[3],c[4],l,sense); end
    when "CLASS" then do
      self~flush(c[4]); x=self~chr(c[2]); b=self~fresh("$B"); list='"0123456789"'; if c[3]=="ALPHABETIC" then list='" ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"'
      self~emit("VERIFY" b"," x[1]"," list";"); self~emit("CMPNV(B)" b", 0 /" word("NEQ EQ",1+sense)"("l");")
    end
    otherwise do                           /* a condition name: one of its values, or between two of them */
      self~flush(c[4]); v=c[2]; yes=l; if \sense then yes=self~fresh("@")
      do p over c[3]
        if p[1]==p[2] then self~compare("=",v,self~constant(p[1]),yes,.true)
        else do; next=self~fresh("@"); self~compare("<",v,self~constant(p[1]),next,.true); self~compare("<=",v,self~constant(p[2]),yes,.true); self~place(next); end
      end
      if \sense then do; self~emit("B" l";"); self~place(yes); end
    end
  end
::method constant private                  /* a literal of VALUE as a value */
  use arg p
  select case p[1]
    when "N" then return self~number(p[2])
    when "F" then do; v=.CobolValue~new("F"); v~fig=p[2]; return v; end
    when "H" then do; v=.CobolValue~new("C","X'"p[2]"'"); v~const=fromEbcdic(p[2]~x2c); v~size=p[2]~length%2; return v; end
    otherwise do; v=.CobolValue~new("C",self~quoted(p[2])); v~const=p[2]; v~size=max(1,p[2]~length); return v; end
  end
::method compare private
  use arg o,x,y,l,sense
  if \sense then o=word("<> >= <= < > =",wordpos(o,"= < > >= <= <>"))
  if x~kind=="F" then do; if y~kind=="F" then call fault "BAD_OPERAND","two figurative constants are compared"; t=x; x=y; y=t; o=word("= > < >= <= <>",wordpos(o,"= < > <= >= <>")); end
  how=word("EQ LO HI NHI NLO NEQ",wordpos(o,"= < > <= >= <>"))
  zero=(y~kind=="F" & y~fig~left(4)=="ZERO")
  if x~kind=="N" & (y~kind=="N" | zero | (y~kind=="C" & y~constIs("W"))) then do; self~emit("CMPNV(B)" x~text"," self~num(y) "/" how"("l");"); return; end
  if x~kind=="C" & y~kind=="N" & y~const\==.nil & x~const==.nil & x~item\==.nil then if x~item~cat=="E" then call fault "BAD_OPERAND","an edited item is compared with a number"
  a=self~chr(x)
  if y~kind=="F" then do; if y~fig~left(3)=="ALL" & y~fig~length>5 then call fault "NOT_MODELLED","a comparison with ALL and more than one character"; f=self~fillOf(y~fig); self~emit("CMPBLAP(B)" a[1]"," f"," f "/" how"("l");"); return; end
  b=self~chr(y); self~emit('CMPBLAP(B)' a[1]"," b[1]', " " /' how"("l");")
/* ---- MOVE, and numbers that are laid out ---- */
::method move private
  use arg s,r
  i=r~item; cat="X"; if i\==.nil then cat=i~cat; if r~kind=="C" & cat=="N" then cat="X"
  if cat=="N" then do
    if s~kind=="F" then do; if s~fig~left(4)=="ZERO" then do; self~emit("CPYNV" r~text", P'0';"); return; end; if r~base==.nil then call fault "BAD_OPERAND",s~fig "into" i~name", which is no number in characters"; self~emit("CPYBREP" r~chars"," self~fillOf(s~fig)";"); return; end
    if s~kind=="C" & s~const\==.nil & \s~constIs("N") then call fault "BAD_OPERAND","'"s~const"' is moved to the number" i~name
    self~store(r,self~num(s)); return
  end
  if cat=="E" then do
    if s~kind=="N" then do; self~edit(r,s~text,.false); return; end
    if s~kind=="F" & s~fig~left(4)=="ZERO" then do; self~edit(r,"P'0'",.false); return; end
  end
  if s~kind=="F" then do; self~emit("CPYBREP" r~chars"," self~fillOf(s~fig)";"); return; end
  a=self~chr(s); self~emit('CPYBLAP' r~chars"," a[1]', " ";')
::method edit private                      /* a number into an edited item, by its picture */
  use arg r,text,rounded
  i=r~item; x=i~picture; p=x~verify(".V","M"); whole=x; frac=""; if p>0 then do; whole=x~left(p-1); frac=x~substr(p+1); end
  float=""; do c over .array~of("+","-","$"); if whole~countStr(c)>1 then float=c; end
  di=whole~countStr("9")+whole~countStr("Z")+whole~countStr("*"); if float\=="" then di=di+whole~countStr(float)-1; df=frac~countStr("9")
  if frac~verify("9+-CRDB0/")>0 then call fault "NOT_MODELLED","the picture" x": zeros are suppressed before the decimal point only"
  if di+df=0 | di+df>31 then call fault "BAD_OPERAND","the picture" x
  z="$E"self~fresh("@")~substr(2); self~decls~append("DCL DD" z "ZND("di+df","df") AUTO;"); self~decls~append("DCL DD" z".C CHAR("di+df") DEF("z");")
  t=self~fresh("$N"); self~emit("EXTRMAG" t"," text";"); self~emit("CPYNV"copies("(R)",rounded) z"," t";")
  if r~whole then do; base=r~base; at=1; end; else do; base=r~base; at=r~at; if \at~datatype("W") then call fault "NOT_MODELLED","an edited item at a place that only the run knows"; end
  cells=""; was=""; signs=.array~new; start=0; last=0; j=1         /* cells: # a digit, else the character that stands there */
  do while j<=x~length
    c=x~subchar(j); j=j+1; if c=="V" then iterate
    select
      when c=="9" then do; cells=cells"#"; was=was"9"; end
      when c=="Z" | c=="*" then do; cells=cells"#"; was=was"Z"; if start=0 then start=cells~length; last=cells~length; end
      when c==float & p=0 | (c==float & j-1<p) then do; if start=0 then do; start=cells~length+1; cells=cells"0"; end; else cells=cells"#"; was=was"Z"; last=cells~length; end
      when c=="B" then do; cells=cells" "; was=was"I"; end
      when c=="C" | c=="D" then do; w=x~substr(j-1,2); if w\=="CR" & w\=="DB" then call fault "BAD_OPERAND","the picture" x; signs~append(.array~of(cells~length+1,w)); cells=cells"  "; was=was"SS"; j=j+1; end
      when c=="+" | c=="-" then do; signs~append(.array~of(cells~length+1,c)); cells=cells" "; was=was"S"; end
      when c=="," | c=="0" | c=="/" then do; cells=cells||c; was=was"I"; end
      otherwise do; cells=cells||c; was=was"."; end
    end
  end
  if start>0 then do while was~subchar(last+1)=="I"; last=last+1; end
  d=1; k=1
  do while k<=cells~length                 /* runs of digits, and runs of other characters */
    n=1; digit=(cells~subchar(k)=="#"); do while k+n<=cells~length & (cells~subchar(k+n)=="#")==digit; n=n+1; end
    if digit then do; self~emit("CPYBLA" base"("at+k-1":"n")," z".C("d":"n");"); d=d+n; end; else self~emit("CPYBLA" base"("at+k-1":"n")," self~quoted(cells~substr(k,n))";")
    k=k+n
  end
  if start>0 then do                       /* blanks for what stands before the first digit that counts */
    len=last-start+1; cnt=self~fresh("$B"); none=self~fresh("@"); some=self~fresh("@"); fill='" "'; if x~pos("*")>0 then fill='"*"'
    self~emit("VERIFY" cnt"," base"("at+start-1":"len'), "0, /";'); self~emit("CMPNV(B)" cnt", 0 / NEQ("some");"); self~emit("CPYNV" cnt"," len+1";"); self~place(some); self~emit("SUBN" cnt"," cnt", 1;")
    self~emit("CMPNV(B)" cnt", 0 / EQ("none");"); self~emit("CPYBREP" base"("at+start-1":"cnt")," fill";")
    if float\=="" then do
      w=self~fresh("$B"); self~emit("ADDN" w"," cnt"," at+start-2";")
      if float=="$" then self~emit("CPYBLA" base"("w':1), "$";')
      else do; plus=self~fresh("@"); if float=="+" then self~emit("CPYBLA" base"("w':1), "+";'); self~emit("CMPNV(B)" text", P'0' / NLO("plus");"); self~emit("CPYBLA" base"("w':1), "-";'); self~place(plus); end
    end
    self~place(none)
  end
  do s over signs
    plus=self~fresh("@"); if s[2]=="+" then self~emit("CPYBLA" base"("at+s[1]-1':1), "+";')
    self~emit("CMPNV(B)" text", P'0' / NLO("plus");"); self~emit("CPYBLA" base"("at+s[1]-1":"s[2]~length")," self~quoted(s[2])";"); self~place(plus)
  end
/* ---- statements ---- */
::method statements private
  do while self~kind=="W" & self~isVerb(self~peek); self~statement; end
::method header private                    /* a paragraph or a section begins */
  expose pnames current section line
  name=self~take[1]; isSection=self~opt("SECTION"); if isSection & self~kind=="N" then self~take; self~expect("."); self~endSentence; self~leaveRange(isSection)
  p=self~procedure(name); if p[2] then call fault "LABEL_TWICE","there are two paragraphs or sections" name; p[2]=.true
  if isSection then section=p[1]; else current=p[1]; if isSection then current=0
  self~place("@P"p[1])
::method leaveRange private                /* the end of a paragraph, and of a section: whoever performed it gets control back */
  expose current section code here
  use arg both=.true
  if current=0 & (section=0 | \both) then return
  if here\=="" then self~emit("CPYNV .ZERO, 0;")
  if current\=0 then code~append(.array~of("END",current)); if both & section\=0 then code~append(.array~of("END",section))
::method procedure private                 /* -> .Array(number, is it there?, the line that first named it) */
  expose pnames line decls
  use arg name
  p=pnames[name]; if p==.nil then do; p=.array~of(pnames~items+1,.false,line); pnames[name]=p; end; return p
::method pnamesHas private
  expose pnames names
  use arg w
  return pnames[w]\==.nil & names[w]==.nil
::method endSentence private
  expose sentence
  if sentence\=="" then do; self~place(sentence); sentence=""; end
::method body private                      /* statements, or NEXT SENTENCE */
  expose sentence
  if self~peek=="NEXT" & self~peek(1)=="SENTENCE" then do; self~take; self~take; if sentence=="" then sentence=self~fresh("@"); self~emit("B" sentence";"); return; end
  self~statements
::method statement private
  expose note line lines first
  t=self~take; v=t[1]; k=line-first+1; note=line; if k>0 & k<=lines~items then note=line lines[k]~substr(8,65)~strip
  select case v
    when "MOVE" then do
      if self~peek=="CORRESPONDING" | self~peek=="CORR" then call fault "NOT_MODELLED","MOVE CORRESPONDING"
      s=self~operand; self~expect("TO"); n=0; do while self~kind=="W" & wordpos(self~peek,self~FIGURES)=0 & (self~isOperand | n=0); r=self~ref(.false); self~ready(r); self~move(s,r); n=n+1; end; if n=0 then call fault "BAD_OPERAND","MOVE has no receiver"
    end
    when "ADD" then do
      if self~peek=="CORRESPONDING" | self~peek=="CORR" then call fault "NOT_MODELLED","ADD CORRESPONDING"
      s=self~sum; l=.array~new
      if self~opt("TO") then do
        if self~givingAhead then do; s=self~calc("+",s,self~sum); self~expect("GIVING"); do r over self~receivers; l~append(.array~of("=",r[1],self~num(s),r[2])); end; end
        else do r over self~receivers; l~append(.array~of("+",r[1],self~num(s),r[2])); end
      end
      else do; self~expect("GIVING"); do r over self~receivers; l~append(.array~of("=",r[1],self~num(s),r[2])); end; end
      self~results(l,"END-ADD")
    end
    when "SUBTRACT" then do
      s=self~sum; self~expect("FROM"); l=.array~new
      if self~givingAhead then do; m=self~operand; self~expect("GIVING"); d=self~calc("-",m,s); do r over self~receivers; l~append(.array~of("=",r[1],self~num(d),r[2])); end; end
      else do r over self~receivers; l~append(.array~of("-",r[1],self~num(s),r[2])); end
      self~results(l,"END-SUBTRACT")
    end
    when "MULTIPLY" then do
      a=self~operand; self~expect("BY"); l=.array~new
      if self~givingAhead then do; b=self~operand; self~expect("GIVING"); p=self~calc("*",a,b); do r over self~receivers; l~append(.array~of("=",r[1],self~num(p),r[2])); end; end
      else do r over self~receivers; l~append(.array~of("*",r[1],self~num(a),r[2])); end
      self~results(l,"END-MULTIPLY")
    end
    when "DIVIDE" then do
      a=self~operand; l=.array~new; into=self~opt("INTO"); if \into then self~expect("BY")
      if \self~givingAhead then do; if \into then call fault "BAD_DIRECTIVE","DIVIDE ... BY needs GIVING"; do r over self~receivers; l~append(.array~of("/",r[1],self~num(a),r[2])); end; end
      else do
        b=self~operand; self~expect("GIVING"); if into then do; t=a; a=b; b=t; end           /* a divided by b */
        ta=self~num(a); tb=self~num(b); rs=self~receivers; q=self~fresh("$N"); l~append(.array~of("D",rs[1][1],q,rs[1][2],.array~of(ta,tb))); do k=2 to rs~items; l~append(.array~of("=",rs[k][1],q,rs[k][2])); end
        if self~opt("REMAINDER") then do; rr=self~ref(.false); l~append(.array~of("R",rr,"",.false,.array~of(ta,tb,rs[1][1]))); end
      end
      self~results(l,"END-DIVIDE")
    end
    when "COMPUTE" then do
      rs=self~receivers; if \self~opt("=") then self~expect("EQUAL"); v=self~compute(rs); l=.array~new; do r over rs; l~append(.array~of("=",r[1],self~num(v),r[2])); end; self~results(l,"END-COMPUTE")
    end
    when "IF" then do
      c=self~cond; self~opt("THEN"); no=self~fresh("@"); self~jump(c,no,.false); self~body
      if self~opt("ELSE") then do; done=self~fresh("@"); self~emit("B" done";"); self~place(no); self~body; self~place(done); end; else self~place(no)
      self~opt("END-IF")
    end
    when "EVALUATE" then self~evaluate
    when "PERFORM" then self~perform
    when "GO" then do
      self~opt("TO"); if self~kind\=="W" then call fault "NOT_MODELLED","GO TO without a name, for ALTER"; p=self~procedure(self~take[1]); if self~peek=="DEPENDING" | (self~kind=="W" & self~pnamesHas(self~peek)) then call fault "NOT_MODELLED","GO TO ... DEPENDING ON","EVALUATE does it."
      self~emit("B @P"p[1]";")
    end
    when "CONTINUE" then nop
    when "EXIT" then do; if self~opt("PROGRAM") then self~emit("RTX *;"); else if self~peek=="PERFORM" | self~peek=="PARAGRAPH" | self~peek=="SECTION" then call fault "NOT_MODELLED","EXIT" self~peek; end
    when "GOBACK" then self~emit("RTX *;")
    when "STOP" then do; if \self~opt("RUN") then call fault "NOT_MODELLED","STOP with a literal"; self~closeAll; self~emit("RTX *;"); end
    when "DISPLAY" then self~display
    when "ACCEPT" then self~accept
    when "CALL" then self~doCall
    when "INITIALIZE" then self~initialize
    when "SET" then self~doSet
    when "STRING" then self~string
    when "INSPECT" then self~inspect
    when "OPEN" then self~open
    when "CLOSE" then do; n=0; do while self~kind=="W" & self~files[self~peek]\==.nil; f=self~files[self~take[1]]; self~io(f,"CLOSE"); n=n+1; if self~opt("WITH") then self~expect("LOCK"); end; if n=0 then call fault "BAD_OPERAND","CLOSE names no file"; end
    when "READ" then self~read
    when "WRITE" then self~write(.false)
    when "REWRITE" then self~write(.true)
    when "DELETE" then self~delete
    when "START" then self~start
    otherwise call fault "NOT_MODELLED","the statement" v
  end
::method givingAhead private               /* does GIVING stand before the end of this statement? */
  expose toks at
  k=at
  do while k<=toks~items
    t=toks[k]; if t[2]=="P" & t[1]=="." then return .false
    if t[2]=="W" then do; if t[1]=="GIVING" then return .true; if self~isVerb(t[1]) | wordpos(t[1],"ON SIZE NOT ELSE END-IF END-ADD END-SUBTRACT END-MULTIPLY END-DIVIDE WHEN")>0 then return .false; end
    k=k+1
  end
  return .false
::method evaluate private
  truth=""; x=.nil
  if self~peek=="TRUE" | self~peek=="FALSE" then truth=self~take[1]; else x=self~expr
  if self~peek=="ALSO" then call fault "NOT_MODELLED","EVALUATE with ALSO"; done=self~fresh("@"); if self~peek\=="WHEN" then call fault "BAD_DIRECTIVE","EVALUATE has no WHEN"
  do while self~peek=="WHEN"
    inside=self~fresh("@"); next=self~fresh("@"); other=.false
    do while self~opt("WHEN")
      if self~opt("OTHER") then do; other=.true; iterate; end
      if truth\=="" then do; c=self~cond; self~jump(c,inside,truth=="TRUE"); iterate; end
      if self~peek=="ANY" then do; self~take; other=.true; iterate; end
      negative=self~opt("NOT"); v=self~expr
      if self~opt("THRU") | self~opt("THROUGH") then do; w=self~expr; if negative then do; self~compare("<",x,v,inside,.true); self~compare(">",x,w,inside,.true); end; else do; skip=self~fresh("@"); self~compare("<",x,v,skip,.true); self~compare("<=",x,w,inside,.true); self~place(skip); end; end
      else self~compare("=",x,v,inside,\negative)
    end
    if \other then self~emit("B" next";"); self~place(inside); self~statements; self~emit("B" done";"); self~place(next)
  end
  self~opt("END-EVALUATE"); self~place(done)
::method perform private
  expose ends
  p=.nil; q=.nil
  if self~kind=="W" & wordpos(self~peek,"UNTIL VARYING WITH TEST")=0 & \self~isVerb(self~peek) & \(self~isOperand & self~peek(1)=="TIMES") & self~peek\=="." then do
    p=self~procedure(self~take[1]); q=p; if self~opt("THRU") | self~opt("THROUGH") then q=self~procedure(self~take[1])
  end
  after=.false; times=.nil; until=.nil; vary=.nil
  if self~isOperand & self~peek(1)=="TIMES" then do; times=self~operand; self~take; end
  else do
    if self~opt("WITH") then nop; if self~opt("TEST") then do; w=self~take[1]; if w=="AFTER" then after=.true; else if w\=="BEFORE" then call fault "BAD_OPERAND","TEST" w; end
    if self~opt("VARYING") then do; vary=.array~new; vary[1]=self~ref(.false); self~expect("FROM"); vary[2]=self~operand; self~expect("BY"); vary[3]=self~operand; self~expect("UNTIL"); until=self~cond; if self~peek=="AFTER" then call fault "NOT_MODELLED","PERFORM VARYING with AFTER","A PERFORM inside the first does it."; end
    else if self~opt("UNTIL") then until=self~cond
  end
  top=self~fresh("@"); out=self~fresh("@")
  if vary\==.nil then do; self~ready(vary[1]); self~move(vary[2],vary[1]); end
  if times\==.nil then do; n=self~fresh("$B"); self~emit("CPYNV" n"," self~num(times)";"); self~place(top); self~emit("CMPNV(B)" n", 0 / NHI("out");"); self~emit("SUBN" n"," n", 1;"); end
  else do; self~place(top); if until\==.nil & \after then self~jump(until,out,.true); end
  if p\==.nil then do; ends~put(q[1]); back=self~fresh("@"); self~emit("SETIP .R."q[1]"," back";"); self~emit("CPYNV .X."q[1]", 1;"); self~emit("B @P"p[1]";"); self~place(back); self~emit("CPYNV .X."q[1]", 0;"); self~slot(q[1]); end
  else do; self~statements; self~expect("END-PERFORM"); end
  if vary\==.nil then do; r=vary[1]; s=.CobolValue~new("N",r~text); s~item=r~item; v=self~calc("+",s,vary[3]); self~store(r,v~text); end
  if times\==.nil then self~emit("B" top";"); else if until\==.nil then do; if after then self~jump(until,top,.false); else self~emit("B" top";"); end
  self~place(out)
::method slot private
  expose numbered decls
  use arg k
  if numbered["X"k]==.nil then do; numbered["X"k]=1; decls~append("DCL DD .X."k "BIN(2) AUTO;"); decls~append("DCL INSPTR .R."k";"); end
/* ---- DISPLAY, ACCEPT, CALL, INITIALIZE, SET, STRING, INSPECT ---- */
::method messageAreas private
  expose usesMessage decls lists
  if usesMessage then return; usesMessage=.true
  decls~append('DCL SYSPTR .P.QMHSNDPM INIT("QMHSNDPM", TYPE(PGM));'); decls~append("DCL DD .M.ID CHAR(7) AUTO;"); decls~append("DCL DD .M.FILE CHAR(20) AUTO;"); decls~append("DCL DD .M.TEXT CHAR(256) AUTO;"); decls~append("DCL DD .M.SIZE BIN(4) AUTO;"); decls~append("DCL DD .M.TYPE CHAR(10) AUTO;")
  decls~append("DCL DD .M.TO CHAR(10) AUTO;"); decls~append("DCL DD .M.UP BIN(4) AUTO;"); decls~append("DCL DD .M.KEY CHAR(4) AUTO;"); decls~append("DCL DD .M.ERR BIN(4) AUTO INIT(0);"); lists~append("DCL OL .MESSAGE (.M.ID, .M.FILE, .M.TEXT, .M.SIZE, .M.TYPE, .M.TO, .M.UP, .M.KEY, .M.ERR) ARG;")
::method send private                      /* what stands in .M.TEXT, so many characters */
  use arg size,type,to,up,id=""
  if id=="" then self~emit('CPYBREP .M.ID, " ";'); else self~emit('CPYBLA .M.ID, "'id'";'); if id=="" then self~emit('CPYBREP .M.FILE, " ";'); else self~emit('CPYBLAP .M.FILE, "QCPFMSG   *LIBL", " ";')
  self~emit("CPYNV .M.SIZE," size";"); self~emit('CPYBLAP .M.TYPE, "'type'", " ";'); self~emit('CPYBLAP .M.TO, "'to'", " ";'); self~emit("CPYNV .M.UP," up";"); self~emit("CALLX .P.QMHSNDPM, .MESSAGE, *;")
::method display private
  self~messageAreas; at=1; self~emit('CPYBREP .M.TEXT, " ";')
  do while self~isOperand
    v=self~operand
    if v~kind=="F" then do; f=self~fillOf(v~fig); x=.array~of(f,1); end
    else if v~kind=="N" & v~const==.nil & (v~base==.nil | v~item==.nil) then do   /* a packed or binary number, or one that was worked out: its digits, a point, a minus before it */
      n=max(1,v~digits-v~dec); z="$E"self~fresh("@")~substr(2); self~decls~append("DCL DD" z "ZND("n+v~dec","v~dec") AUTO;"); self~decls~append("DCL DD" z".C CHAR("n+v~dec") DEF("z");"); t=self~fresh("$N"); self~emit("EXTRMAG" t"," v~text";"); self~emit("CPYNV" z"," t";")
      plus=self~fresh("@"); self~emit("CMPNV(B)" v~text", P'0' / NLO("plus");"); self~emit('CPYBLA .M.TEXT('at':1), "-";'); self~place(plus); self~emit("CPYBLA .M.TEXT("at+1":"n")," z".C(1:"n");"); at=at+1+n
      if v~dec>0 then do; self~emit('CPYBLA .M.TEXT('at':1), ".";'); self~emit("CPYBLA .M.TEXT("at+1":"v~dec")," z".C("n+1":"v~dec");"); at=at+1+v~dec; end
      iterate
    end
    else if v~kind=="N" & v~const\==.nil then x=.array~of(self~quoted(v~const),v~const~length)
    else if v~kind=="N" then x=.array~of(v~chars,v~size)
    else x=self~chr(v)
    if x[2]=="" then call fault "NOT_MODELLED","DISPLAY of a part whose length only the run knows"; if at+x[2]>257 then call fault "NOT_MODELLED","DISPLAY of more than 256 characters"
    self~emit("CPYBLA .M.TEXT("at":"||x[2]")," x[1]";"); at=at+x[2]
  end
  if self~opt("UPON") then self~take; if self~opt("WITH") then call fault "NOT_MODELLED","DISPLAY WITH NO ADVANCING"
  self~send(max(1,at-1),"*INFO","*EXT",0)
::method accept private
  expose usesDate decls lists
  r=self~ref(.false); if \self~opt("FROM") then call fault "NOT_MODELLED","ACCEPT from a person","A program on this machine talks to a person through a display file or through CICS."
  w=self~take[1]; if w\=="DATE" then call fault "NOT_MODELLED","ACCEPT ... FROM" w,"Modelled: DATE, six digits, and DATE YYYYMMDD."
  if \usesDate then do; usesDate=.true; self~program("MIFILEIO"); decls~append("DCL DD .D.OP CHAR(10) AUTO;"); decls~append("DCL DD .D.CB CHAR(64) AUTO;"); decls~append("DCL DD .D.R CHAR(6) AUTO;"); decls~append("DCL DD .D.K CHAR(4) AUTO;"); decls~append("DCL DD .D.S BIN(4) AUTO;"); decls~append("DCL DD .D.Y CHAR(8) AUTO;"); lists~append("DCL OL .DATE (.D.OP, .D.CB, .D.R, .D.K, .D.S) ARG;"); end
  self~emit('CPYBLAP .D.OP, "DATE", " ";'); self~emit("CALLX .P.MIFILEIO, .DATE, *;")
  long=self~opt("YYYYMMDD"); self~emit("CPYBLA .D.Y(3:2), .D.R(5:2);"); self~emit("CPYBLA .D.Y(5:4), .D.R(1:4);"); self~emit('CPYBLA .D.Y(1:2), "19";'); old=self~fresh("@"); self~emit('CMPBLA(B) .D.Y(3:2), "40" / NLO('old');'); self~emit('CPYBLA .D.Y(1:2), "20";'); self~place(old)
  v=.CobolValue~new("C",".D.Y"copies("(3:6)",\long)); v~size=6+2*long; v~base=".D.Y"; v~whole=long; v~at=3; self~ready(r); self~move(v,r)
::method program private
  expose numbered decls
  use arg name
  if numbered["P"name]==.nil then do; numbered["P"name]=1; decls~append('DCL SYSPTR .P.'name 'INIT("'name'", TYPE(PGM));'); end
::method doCall private
  expose lists stores
  t=self~take; if t[2]\=="S" then call fault "NOT_MODELLED","CALL of a program whose name stands in an item","The name stands in quotes: the machine puts the programs of a run together before it begins."
  name=t[1]~strip~upper; if name=="" | name~length>10 then call fault "BAD_OPERAND","CALL '"t[1]"' names no program"; self~program(name); args=""; n=0
  if self~opt("USING") then do while self~isOperand | self~peek=="BY"
    if self~opt("BY") then do; w=self~take[1]; if w\=="REFERENCE" then call fault "NOT_MODELLED","CALL ... BY" w,"Move the value to an item, and pass that."; end
    v=self~operand(.false); self~ready(v)
    if v~item==.nil | v~kind=="F" then do                                                  /* a literal: a place of its own */
      if v~kind=="F" then call fault "BAD_OPERAND","a figurative constant is no argument"; if v~const==.nil then call fault "NOT_MODELLED","a part of an item as an argument"
      if v~kind=="N" then do; c=self~fresh("$N"); self~emit("CPYNV" c"," v~text";"); end; else do; c=self~fresh("$C",v~size); self~emit("CPYBLA" c"," v~text";"); end; args=args"," c
    end
    else args=args"," v~item~mi
    n=n+1
  end
  if self~peek=="ON" | self~peek=="EXCEPTION" | self~peek=="OVERFLOW" then call fault "NOT_MODELLED","CALL with ON EXCEPTION","A program that is not there is found when the run is put together."
  if n=0 then self~emit("CALLX .P."name", *, *;"); else do; stores=stores+1; lists~append("DCL OL .ARGS"stores "("args~substr(3)") ARG;"); self~emit("CALLX .P."name", .ARGS"stores", *;"); end
  self~opt("END-CALL")
::method leaves private                    /* the elementary items under one, with their places: .Array of .Array(item, offset) */
  use arg i,offset,out
  if i~kids~items=0 then do; if \i~filler then out~append(.array~of(i,offset)); return; end
  do k over i~kids; if k~redef\==.nil then iterate; do n=0 to k~occurs-1; self~leaves(k,offset+k~offset-i~offset+n*k~size,out); if out~items>4000 then call fault "NOT_MODELLED","INITIALIZE of more than 4000 items"; end; end
::method initialize private
  do while self~kind=="W" & self~isOperand
    r=self~ref(.false); i=r~item; if i==.nil then call fault "BAD_OPERAND","INITIALIZE takes a whole item"
    if i~dims~items>0 then do; self~ready(r); if i~kids~items>0 then call fault "NOT_MODELLED","INITIALIZE of a group in a table","Move SPACES and ZERO to its items."; if i~cat=="N" then self~emit("CPYNV" r~text", P'0';"); else self~emit('CPYBREP' r~chars', " ";'); iterate; end
    l=.array~new; self~leaves(i,i~offset,l); runs=.array~new
    do x over l
      k=x[1]; f="40"; if k~cat=="N" then f=word("F0 00 00",wordpos(k~usage,"D P B")); size=k~size; if k~cat=="N" & k~usage=="P" then size=size-1
      if size>0 then do; z=runs~lastItem; if z\==.nil then if z[3]==f & z[1]+z[2]=x[2] then do; z[2]=z[2]+size; size=0; end; if size>0 then runs~append(.array~of(x[2],size,f)); end
      if k~cat=="N" & k~usage=="P" then runs~append(.array~of(x[2]+k~size-1,1,"0F"))
    end
    do z over runs; self~emit("CPYBREP .S."i~store"("z[1]":"z[2]"), X'"z[3]"';"); end
  end
  if self~peek=="REPLACING" then call fault "NOT_MODELLED","INITIALIZE with REPLACING"
::method doSet private
  expose conds
  if conds[self~peek]\==.nil then do
    l=.array~new; do while self~kind=="W" & conds[self~peek]\==.nil; c=conds[self~take[1]]; l~append(.array~of(self~itemRef(c[1],.false),c[2][1][1])); end
    self~expect("TO"); self~expect("TRUE"); do x over l; self~ready(x[1]); self~move(self~constant(x[2]),x[1]); end; return
  end
  l=.array~new; do while self~kind=="W" & self~isOperand; l~append(self~ref(.false)); end
  if self~opt("TO") then do; v=self~operand; do r over l; self~ready(r); self~setNumber(r,self~num(v)); end; return; end
  up=self~opt("UP"); if \up then self~expect("DOWN"); self~expect("BY"); v=self~operand
  do r over l; self~ready(r); n=self~fresh("$N"); self~emit(word("SUBN ADDN",1+up) n"," r~text"," self~num(v)";"); self~setNumber(r,n); end
::method setNumber private
  use arg r,text
  if r~item==.nil then self~emit("CPYNV" r~text"," text";"); else self~store(r,text)
::method string private
  parts=.array~new; pending=.array~new
  do while self~isOperand
    v=self~operand; pending~append(v)
    if self~opt("DELIMITED") then do; self~opt("BY"); d=.nil; if \self~opt("SIZE") then d=self~operand; do x over pending; parts~append(.array~of(x,d)); end; pending=.array~new; end
  end
  if pending~items>0 | parts~items=0 then call fault "BAD_DIRECTIVE","STRING: DELIMITED BY is missing"
  self~expect("INTO"); r=self~ref(.false); self~ready(r); if r~kind\=="C" | r~size=="" then call fault "BAD_OPERAND","STRING goes into an item of characters"
  p=self~fresh("$B"); pointer=.nil; if self~opt("WITH") then nop; if self~opt("POINTER") then do; pointer=self~ref(.false); self~ready(pointer); self~emit("CPYNV" p"," pointer~text";"); end; else self~emit("CPYNV" p", 1;")
  if self~peek=="ON" | self~peek=="OVERFLOW" then call fault "NOT_MODELLED","STRING with ON OVERFLOW","What does not fit is left out, and the pointer says how far it came."
  base=r~base; shift=0; if \r~whole then do; if \r~at~datatype("W") then call fault "NOT_MODELLED","STRING into a part whose place only the run knows"; shift=r~at-1; end
  do x over parts
    s=self~chr(x[1]); if s[2]=="" then call fault "NOT_MODELLED","STRING of a part whose length only the run knows"; len=self~fresh("$B")
    if x[2]==.nil then self~emit("CPYNV" len"," s[2]";")
    else do; if x[2]~kind=="F" then d=.array~of(self~fillOf(x[2]~fig),1); else d=self~chr(x[2]); found=self~fresh("@"); self~emit("SCAN" len"," s[1]"," d[1]";"); self~emit("CMPNV(B)" len", 0 / NEQ("found");"); self~emit("CPYNV" len"," s[2]+1";"); self~place(found); self~emit("SUBN" len"," len", 1;"); end
    room=self~fresh("$B"); fitsIn=self~fresh("@"); none=self~fresh("@"); self~emit("SUBN" room"," r~size+1"," p";"); self~emit("CMPNV(B)" len"," room "/ NHI("fitsIn");"); self~emit("CPYNV" len"," room";"); self~place(fitsIn); self~emit("CMPNV(B)" len", 0 / NHI("none");")
    w=p; if shift>0 then do; w=self~fresh("$B"); self~emit("ADDN" w"," p"," shift";"); end
    self~emit("CPYBLA" base"("w":"len")," s[1]";"); self~emit("ADDN" p"," p"," len";"); self~place(none)
  end
  if pointer\==.nil then self~emit("CPYNV" pointer~text"," p";"); else self~emit("CPYNV" p"," p";")
  self~opt("END-STRING")
::method one private                       /* a literal of one character, for INSPECT */
  v=self~operand; if v~kind=="F" then return self~fillOf(v~fig); if v~const==.nil | v~size\=1 then call fault "NOT_MODELLED","INSPECT with more than one character, or with an item, as what is looked for"; return v~text
::method inspect private
  r=self~ref(.false); self~ready(r); if r~base==.nil | r~size=="" then call fault "BAD_OPERAND","INSPECT takes an item of characters"; base=r~base; from=1; if \r~whole then do; from=r~at; if \from~datatype("W") then call fault "NOT_MODELLED","INSPECT of a part whose place only the run knows"; end
  if self~opt("CONVERTING") then do; a=self~operand; self~expect("TO"); b=self~operand; if a~const==.nil | b~const==.nil | a~size\=b~size then call fault "BAD_OPERAND","CONVERTING takes two literals of the same length"; self~emit("XLATE" r~chars"," r~chars"," a~text"," b~text";"); return; end
  if self~opt("TALLYING") then do
    c=self~ref(.false); self~ready(c); self~expect("FOR")
    if self~opt("CHARACTERS") then do; n=self~fresh("$N"); self~emit("ADDN" n"," c~text"," r~size";"); self~store(c,n); end
    else do
      w=self~take[1]; if w\=="ALL" & w\=="LEADING" then call fault "BAD_OPERAND","TALLYING FOR" w; ch=self~one; i=self~fresh("$B"); top=self~fresh("@"); out=self~fresh("@"); next=self~fresh("@"); n=self~fresh("$N")
      self~emit("CPYNV" n"," c~text";"); self~emit("CPYNV" i"," from";"); self~place(top); self~emit("CMPNV(B)" i"," from+r~size-1 "/ HI("out");"); self~emit("CMPBLA(B)" base"("i":1)," ch "/ NEQ("word(next out,1+(w=="LEADING"))");"); self~emit("ADDN" n"," n", 1;"); self~place(next); self~emit("ADDN" i"," i", 1;"); self~emit("B" top";"); self~place(out); self~store(c,n)
    end
    if self~peek=="BEFORE" | self~peek=="AFTER" then call fault "NOT_MODELLED","INSPECT with" self~peek
  end
  if self~opt("REPLACING") then do
    if self~opt("CHARACTERS") then do; self~expect("BY"); self~emit("CPYBREP" r~chars"," self~one";"); end
    else do
      w=self~take[1]; if wordpos(w,"ALL LEADING FIRST")=0 then call fault "BAD_OPERAND","REPLACING" w
      do until \(self~kind=="S" | (self~kind=="W" & wordpos(self~peek,self~FIGURES)>0))
        a=self~one; self~expect("BY"); b=self~one
        if w=="ALL" then self~emit("XLATE" r~chars"," r~chars"," a"," b";")
        else do; i=self~fresh("$B"); top=self~fresh("@"); out=self~fresh("@"); next=self~fresh("@")
          self~emit("CPYNV" i"," from";"); self~place(top); self~emit("CMPNV(B)" i"," from+r~size-1 "/ HI("out");"); self~emit("CMPBLA(B)" base"("i":1)," a "/ NEQ("word(out next,1+(w=="FIRST"))");"); self~emit("CPYBLA" base"("i":1)," b";"); if w=="FIRST" then self~emit("B" out";"); self~place(next); self~emit("ADDN" i"," i", 1;"); self~emit("B" top";"); self~place(out)
        end
      end
    end
    if self~peek=="BEFORE" | self~peek=="AFTER" then call fault "NOT_MODELLED","INSPECT with" self~peek
  end
/* ---- files ---- */
::attribute files private
::attribute checks private
::attribute decls private
::attribute using private
::method fileAreas private
  expose decls lists
  use arg f
  if f~made then return; f~made=.true; self~program("MIFILEIO"); n=f~database; self~zeroOp
  b=toEbcdic(f~database~left(10)||"*LIBL"~left(10))~c2x||"00000000E2F0000000000000"||d2c(f~record~size,2)~c2x||d2c(f~keyLength,2)~c2x||toEbcdic("I")~c2x||"0000000000000000"||word("40 D2",1+f~keyed)"0001003C0042F000000000F00001"
  decls~append("DCL DD .F."n "CHAR(64) STAT INIT(X'"||b~left(128,"0")"');"); decls~append("DCL DD .K."n "CHAR("f~keyLength") STAT;"); decls~append("DCL DD .ST."n "BIN(4) STAT;"); decls~append("DCL DD .W."n "CHAR("f~record~size") AUTO;")
  lists~append("DCL OL .IO."n "(.OP, .F."n", .S."f~record~store", .K."n", .ST."n") ARG;")
::method zeroOp private
  expose numbered decls
  if numbered["OP"]==.nil then do; numbered["OP"]=1; decls~append("DCL DD .OP CHAR(10) AUTO;"); end
::method io private
  use arg f,op
  self~fileAreas(f); self~emit('CPYBLAP .OP, "'op'", " ";'); self~emit("CALLX .P.MIFILEIO, .IO."f~database", *;")
::method key private                       /* the key of the record area into the key of the call */
  use arg f
  p=1; do k over f~dds~keys; self~emit("CPYBLA .K."f~database"("p":"k~bytes"), .S."f~record~store"("k~from":"k~bytes");"); p=p+k~bytes; end
::method closeAll private                   /* every file that the program uses, also one that it names further down */
  expose code here
  if here\=="" then self~emit("CPYNV .ZERO, 0;"); code~append(.array~of("CLOSEALL"))
::method fileOf private                    /* the file that a name is, or the one whose record it is */
  expose files
  use arg name,byRecord
  if \byRecord then do; f=files[name]; if f==.nil then call fault "UNDEFINED_LABEL","'"name"' is no file of a SELECT"; return f; end
  do f over files~allItems; r=f~record; do x over self~roots; if x~name==name & (x==r | x~redef==r) then return f; end; end
  call fault "UNDEFINED_LABEL","'"name"' is no record of a file"
::attribute roots private
/* what a call of the data management left: the status item, the phrases, and an escape message for what nobody looks at.
   codes: the results that INVALID KEY or AT END take, each with the status of COBOL; words: AT END, or INVALID */
::method after private
  use arg f,op,codes,words,endWord
  n=f~database; st=""; if f~status\=="" then do; i=self~find(f~status,.array~new); if i==.nil then call fault "UNDEFINED_LABEL","FILE STATUS" f~status "is not declared"; if i~size\=2 | i~dims~items>0 then call fault "BAD_OPERAND","FILE STATUS" f~status "has two characters"; st=".S."i~store"("i~offset":2)"; end
  all=codes "12" word("47 48 49",1+(wordpos(op,"WRITE")>0)+2*(wordpos(op,"REWRITE DELETE")>0)) "13 43 15 39"
  held=(wordpos(op,"READ REWRITE DELETE")>0); if held then all=all "16 9D"      /* another job holds the record: COBOL/400 gives the status 9D, and the program goes on */
  if st\=="" then do; self~emit('CPYBLA' st', "00";'); do k=1 to all~words by 2; next=self~fresh("@"); self~emit("CMPNV(B) .ST."n"," all~word(k) "/ NEQ("next");"); self~emit('CPYBLA' st', "'all~word(k+1)'";'); self~place(next); end; end
  has=.false; w=self~peek; x=self~peek(1)
  if words=="AT END" then has=(w=="AT" & x=="END") | (w=="END" & self~kind=="W" & self~isVerb(x))
  else if words\=="" then has=(w=="INVALID")
  hasNot=(words\=="") & (w=="NOT" & (x=="AT" | x=="END" | x=="INVALID"))
  ok=self~fresh("@"); bad=self~fresh("@"); done=self~fresh("@"); self~emit("CMPNV(B) .ST."n", 0 / EQ("ok");")
  if has | hasNot | st\=="" then do k=1 to codes~words by 2; self~emit("CMPNV(B) .ST."n"," codes~word(k) "/ EQ("bad");"); end
  if st=="" then do                        /* nobody looks: the program ends, and its caller hears why */
    self~messageAreas
    if held then do; other=self~fresh("@"); self~emit("CMPNV(B) .ST."n", 16 / NEQ("other");"); t="Record in use by another job:" op "of the file" f~name "("f~database")."; self~emit('CPYBLAP .M.TEXT,' self~quoted(t)', " ";'); self~send(t~length,"*ESCAPE","*",1,"CPF5027"); self~place(other); end
    t="COBOL:" op "of the file" f~name "("f~database") did not work; the result of the data management is"; z=self~fresh("$Z",2); self~emit("CPYNV" z", .ST."n";"); self~emit('CPYBLAP .M.TEXT,' self~quoted(t)', " ";'); self~emit("CPYBLA .M.TEXT("t~length+2":2)," z".C;"); self~send(t~length+3,"*ESCAPE","*",1,"CPF9898")
  end
  else self~emit("B" done";")
  self~place(bad)
  if has then do; self~take; if words=="AT END" then self~opt("END"); else self~opt("KEY"); self~statements; end
  self~emit("B" done";"); self~place(ok)
  if hasNot | (words\=="" & self~peek=="NOT" & (self~peek(1)=="AT" | self~peek(1)=="END" | self~peek(1)=="INVALID")) then do; self~take; self~take; if \self~opt("END") then self~opt("KEY"); self~statements; end
  self~place(done); self~opt(endWord)
::method open private
  expose files
  mode=""; n=0
  do while self~kind=="W" & (wordpos(self~peek,"INPUT OUTPUT I-O EXTEND")>0 | files[self~peek]\==.nil)
    w=self~take[1]; if files[w]==.nil then do; mode=w; iterate; end; if mode=="" then call fault "BAD_DIRECTIVE","OPEN says INPUT, OUTPUT, I-O or EXTEND before a file"
    f=files[w]; self~fileAreas(f); n=n+1; w=f~database
    if mode=="OUTPUT" then do              /* a file that is opened for output is empty */
      top=self~fresh("@"); out=self~fresh("@"); self~emit('CPYBLA .F.'w'(37:1), "U";'); self~io(f,"OPEN"); self~emit("CMPNV(B) .ST."w", 0 / NEQ("out");"); self~io(f,"START"); self~place(top); self~io(f,"READ"); self~emit("CMPNV(B) .ST."w", 0 / NEQ("out");"); self~io(f,"DELETE"); self~emit("B" top";"); self~place(out); self~io(f,"CLOSE")
    end
    self~emit('CPYBLA .F.'w'(37:1), "'word("I U O O",wordpos(mode,"INPUT I-O OUTPUT EXTEND"))'";'); self~io(f,"OPEN"); self~after(f,"OPEN","","","")
  end
  if n=0 then call fault "BAD_OPERAND","OPEN names no file"
::method read private
  f=self~fileOf(self~take[1],.false); next=self~opt("NEXT"); if self~peek=="PREVIOUS" then call fault "NOT_MODELLED","READ PREVIOUS"; self~opt("RECORD"); into=.nil; if self~opt("INTO") then into=self~ref(.false)
  if self~opt("KEY") then do; self~opt("IS"); self~take; end
  random=f~keyed & (f~access=="R" | (f~access=="D" & \next))
  if random then do; self~key(f); self~io(f,"CHAIN"); end; else self~io(f,"READ")
  if into\==.nil then do; skip=self~fresh("@"); self~emit("CMPNV(B) .ST."f~database", 0 / NEQ("skip");"); self~ready(into); v=.CobolValue~new("C",".S."f~record~store); v~size=f~record~size; self~move(v,into); self~place(skip); end
  if random then self~after(f,"READ","1 23","INVALID","END-READ"); else self~after(f,"READ","1 10","AT END","END-READ")
::method write private
  use arg again
  f=self~fileOf(self~take[1],.true); if self~opt("FROM") then do; s=self~operand; self~emit('CPYBLAP .S.'f~record~store',' self~chr(s)[1]', " ";'); end
  if self~peek=="AFTER" | self~peek=="BEFORE" then call fault "NOT_MODELLED","WRITE with ADVANCING: printer files"
  if \again then do; self~fileAreas(f); self~io(f,"WRITE"); self~after(f,"WRITE","11 22","INVALID","END-WRITE"); return; end
  self~fileAreas(f); if f~keyed & f~access\=="S" then self~byKey(f,"UPDATE"); else self~io(f,"UPDATE")
  self~after(f,"REWRITE","1 23 11 22","INVALID","END-REWRITE")
::method byKey private                     /* by the key in the record: it is read for that, and then the record is the program's again */
  use arg f,op
  n=f~database; gone=self~fresh("@"); self~emit("CPYBLA .W."n", .S."f~record~store";"); self~key(f); self~io(f,"CHAIN"); self~emit("CPYBLA .S."f~record~store", .W."n";"); self~emit("CMPNV(B) .ST."n", 0 / NEQ("gone");"); self~io(f,op); self~place(gone)
::method delete private
  f=self~fileOf(self~take[1],.false); self~opt("RECORD"); self~fileAreas(f); if f~keyed & f~access\=="S" then self~byKey(f,"DELETE"); else self~io(f,"DELETE")
  self~after(f,"DELETE","1 23","INVALID","END-DELETE")
::method start private
  f=self~fileOf(self~take[1],.false); if \f~keyed then call fault "BAD_OPERAND","START on" f~name", which has no key"; o=">="; self~fileAreas(f)
  if self~opt("KEY") then do
    self~opt("IS"); negative=self~opt("NOT"); w=self~take[1]
    select
      when w=="=" | w=="EQUAL" then do; self~opt("TO"); o="="; end
      when w==">" | w=="GREATER" then do; self~opt("THAN"); o=">"; if self~peek=="OR" then do; self~take; self~expect("EQUAL"); self~opt("TO"); o=">="; end; end
      when w==">=" then o=">="
      when (w=="<" | w=="LESS") & negative then do; self~opt("THAN"); o=">="; negative=.false; end
      otherwise call fault "NOT_MODELLED","START with KEY" w
    end
    if negative then call fault "NOT_MODELLED","START with KEY NOT" w; self~take
  end
  n=f~database; self~key(f); self~io(f,word("SETLL SETGT",1+(o==">"))); a=self~fresh("@"); b=self~fresh("@")
  if o=="=" then do; self~emit("CMPNV(B) .ST."n", 2 / EQ("a");"); self~emit("CPYNV .ST."n", 1;"); self~emit("B" b";"); self~place(a); self~emit("CPYNV .ST."n", 0;"); self~place(b); end
  else do; self~emit("CMPNV(B) .ST."n", 2 / NEQ("a");"); self~emit("CPYNV .ST."n", 0;"); self~place(a); end
  self~after(f,"START","1 23","INVALID","END-START")
