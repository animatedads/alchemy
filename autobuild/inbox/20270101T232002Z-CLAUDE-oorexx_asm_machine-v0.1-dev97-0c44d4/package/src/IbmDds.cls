/* IbmDds.cls - data description specifications of a physical file, as CRTPF reads them, and of a display file, as CRTDSPF reads them.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * The columns are IBM's: A in 6, R or K in 17, the name from 19, the length to 34, the type in 35, decimals in 36 and 37, keywords from 45.
 * The physical file goes by IBM i 7.2, Programming: DDS for physical and logical files (positional entries, pages 4 to 30). */
::requires "AsmMachineCore.cls"

::class DdsFile public
::constant module_version "0.1-dev96"
::constant module_lastChanged "2027-01-01"
::attribute name
::attribute format
::attribute fields
::attribute keys
::attribute down                           /* for each key field: does it go down (DESCEND)? */
::attribute unique
::attribute length
::attribute nulls                          /* how many fields can be null (ALWNULL): that many bytes, 0 or 1, stand behind each record */
::method init
  expose name format fields keys unique length down nulls
  use arg name,lines,first=1
  nulls=0; down=.array~new; format=""; fields=.array~new; keys=.array~new; unique=.false; length=0; n=first-1; signal on syntax name refused
  if name~length>10 then call fault "BAD_OPERAND","'"name"' is no name of a file: 10 characters are the most"
  /* First the lines become entries.  A line with nothing in columns 19 to 44 holds keywords only: they belong to what stands before it,
   * or to the file when nothing does.  A + or a - at the end of the keywords says that they go on in the next line. */
  entries=.array~new; more=""
  do l over lines
    n=n+1; if l~substr(7,1)=="*" | l~substr(7)="" then iterate            /* a comment; a line with nothing behind column 6 is one too */
    if l~pos("09"x)>0 then call fault "BAD_DIRECTIVE","there is a tabulator in this line","DDS goes by columns; only blanks fill them."
    if l~length>80 then call fault "BAD_DIRECTIVE","this line has" l~length "characters; a record of the source has 80"
    if pos(l~substr(6,1)~upper,"A ")=0 then call fault "BAD_DIRECTIVE","'"l~substr(6,1)"' in column 6; a line of DDS has A there, or nothing"
    if l~substr(7,1)\==" " then call fault "BAD_DIRECTIVE","'"l~substr(7,1)"' in column 7; only * stands there, for a comment"
    kw=l~substr(45,36)~strip; bare=(l~substr(17,1)==" " & l~substr(19,26)="")
    if more\=="" then do
      if \bare then call fault "BAD_DIRECTIVE","the keywords of the line before go on, and this line begins something new","A + or a - at the end of the keywords says that they go on."
      e=entries[entries~items]; if more=="-" then e["KW"]=e["KW"]||l~substr(45,36)~strip("T"); else e["KW"]=e["KW"]||kw
    end
    else if bare then do
      if kw=="" then iterate                                                  /* columns 8 to 16 and 18 can hold a comment */
      if entries~items=0 then do; e=.directory~new; e["LINE"]=n; e["TEXT"]=l; e["KW"]=""; e["T"]="F"; entries~append(e); end
      e=entries[entries~items]; e["KW"]=(e["KW"] kw)~strip
    end
    else do; e=.directory~new; e["LINE"]=n; e["TEXT"]=l; e["KW"]=kw; e["T"]=l~substr(17,1)~upper; entries~append(e); end
    more=""; if pos(e["KW"]~right(1),"+-")>0 & e["KW"]\=="" then do; more=e["KW"]~right(1); e["KW"]=e["KW"]~left(e["KW"]~length-1); end
  end
  if more\=="" then call fault "BAD_DIRECTIVE","the keywords of the last line go on, and nothing follows"
  do e over entries
    n=e["LINE"]; l=e["TEXT"]; t=e["T"]; kws=self~keywordList(e["KW"]); nm=l~substr(19,10)~strip~upper
    if t\=="F" then do
      if nm\=="" & l~substr(19,1)==" " then call fault "BAD_OPERAND","the name" nm "does not begin in column 19","IBM: names must begin in position 19."
      if nm\=="*NONE" then if nm~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789@#$_")>0 | pos(nm~left(1),"0123456789_")>0 then call fault "BAD_OPERAND","'"nm"' is no name"
    end
    select
      when t=="F" then do w over kws
        if w[1]\=="UNIQUE" then call fault "NOT_MODELLED","the keyword" w[1] "of the file","Modelled: UNIQUE. REF, the order of equal keys (FIFO, LIFO, FCFO) and ALTSEQ are not."
        if w[2]\=="" then call fault "BAD_OPERAND","UNIQUE("w[2]")","IBM: this keyword has no parameters."
        unique=.true
      end
      when t=="R" then do
        if format\=="" then call fault "NOT_MODELLED","a second record format; a physical file has one"; if nm=="" then call fault "BAD_OPERAND","the record format has no name"
        if l~substr(29,9)\="" then call fault "BAD_OPERAND","the record format" nm "has an entry in columns 29 to 37; those are for fields"
        do w over kws
          if w[1]=="UNIQUE" then call fault "BAD_DIRECTIVE","UNIQUE is a keyword of the file; it stands before the record format"
          if w[1]\=="TEXT" then call fault "NOT_MODELLED","the keyword" w[1] "of a record format","Modelled: TEXT. FORMAT is not, and a logical file (PFILE, JFILE) is not."
        end
        format=nm
      end
      when t=="K" then do
        if format=="" then call fault "BAD_DIRECTIVE","the key field" nm "stands before the record format"
        if nm=="*NONE" then call fault "NOT_MODELLED","*NONE as a key field","IBM uses it in logical files with more than one record format."
        f=.nil; do x over fields; if x~name==nm then f=x; end; if f==.nil then call fault "UNDEFINED_LABEL","the key field" nm "is no field of the record"
        if f~nul>0 | f~varying | f~wide then call fault "NOT_MODELLED","the key field" nm "with" word("VARLEN UCS-2 ALWNULL",1+f~wide+2*(f~nul>0)),"Where a null value stands in the order of the keys is not modelled, nor is a key of varying length."
        goesDown=.false
        do w over kws
          select
            when w[1]=="DESCEND" then do; if w[2]\=="" then call fault "BAD_OPERAND","DESCEND("w[2]")","IBM: this keyword has no parameters."; goesDown=.true; end
            when w[1]=="SIGNED" & f~type\=="A" then nop          /* what this file does with a number anyway: IBM's default too */
            when w[1]=="SIGNED" then call fault "BAD_OPERAND","SIGNED for the key field" nm", which is no number","IBM: SIGNED is for a numeric key field."
            when w[1]=="UNSIGNED" & f~type=="A" then nop         /* characters and hexadecimal: bytes as they are */
            when wordpos(w[1],"UNSIGNED ABSVAL DIGIT ZONE")>0 then call fault "NOT_MODELLED","the keyword" w[1] "of the key field" nm,"Modelled: DESCEND; numbers by their value with the sign (SIGNED), characters by their bytes (UNSIGNED)."
            otherwise call fault "BAD_OPERAND","the keyword" w[1] "of the key field" nm,"IBM's keywords of a key field: ABSVAL DESCEND DIGIT SIGNED UNSIGNED ZONE."
          end
        end
        keys~append(f); down~append(goesDown)
      end
      when t==" " then do
        if format=="" then call fault "BAD_DIRECTIVE","the field" nm "stands before the record format","A line with R in column 17 names it."
        if keys~items>0 then call fault "BAD_DIRECTIVE","the field" nm "stands behind a key field","The fields of the record come first, then the key fields."
        if nm=="" then call fault "BAD_OPERAND","a field without a name; the name begins in column 19"
        c=l~substr(29,1)~upper; if c=="R" then call fault "NOT_MODELLED","a field that refers to another one (R in column 29)","REF and REFFLD are not modelled."; if c\==" " then call fault "BAD_OPERAND","'"c"' in column 29; R stands there, or nothing","A name has 10 characters at the most, from column 19."
        do w over kws
          if w[1]=="UNIQUE" then call fault "BAD_DIRECTIVE","UNIQUE is a keyword of the file; it stands before the record format"
          if wordpos(w[1],"TEXT COLHDG ALIAS EDTCDE EDTWRD CHECK CHKMSGID CMP COMP RANGE VALUES REFSHIFT ALWNULL VARLEN DATFMT TIMFMT CCSID")=0 then call fault "NOT_MODELLED","the keyword" w[1] "of a field","Modelled, and without effect on the record: TEXT COLHDG ALIAS EDTCDE EDTWRD CHECK CHKMSGID CMP COMP RANGE VALUES REFSHIFT."
        end
        do x over fields; if x~name==nm then call fault "LABEL_TWICE","there are two fields" nm; end
        d=l~substr(30,5); q=l~substr(36,2)~strip; y=l~substr(35,1)~upper; u=l~substr(38,1)~upper
        if y==" " then y=word("A P",1+(q\==""))
        if pos(y,"F5JEO")>0 then call fault "NOT_MODELLED","the data type" y "of" nm,"Modelled: A, H, S, P, B, L, T, Z, and G for UCS-2."; if pos(y,"AHSPBLTZG")=0 then call fault "BAD_OPERAND","'"y"' in column 35 is no data type","IBM: P S B F A H L T Z 5, and J E O G."
        words=.directory~new; do w over kws; words[w[1]]=w[2]; end; dt=""; varying=(words["VARLEN"]\==.nil)
        if pos(y,"LTZ")>0 then do                   /* a date, a time, a timestamp: characters in the form *ISO.  IBM: no length is given for them */
          if d\="" | q\=="" then call fault "BAD_OPERAND",nm "has a length, and a date, a time or a timestamp takes none"; k=pos(y,"LTZ"); dt=word("D T S",k); d=word("   10    8   26",k)~right(5); y="A"
          do w over .array~of("DATFMT","TIMFMT"); if words[w]\==.nil then do; if w\==word("DATFMT TIMFMT -",k) then call fault "BAD_OPERAND",w "for" nm; if words[w]~strip~upper\=="*ISO" then call fault "NOT_MODELLED",w"("words[w]") of" nm "in a file","Modelled: *ISO, which IBM takes when nothing is given."; end; end
        end
        else if words["DATFMT"]\==.nil | words["TIMFMT"]\==.nil then call fault "BAD_OPERAND","DATFMT or TIMFMT for" nm", which is no date and no time"
        wide=(y=="G"); code=""; if words["CCSID"]\==.nil then code=words["CCSID"]~strip~word(1); if wide then do; if wordpos(code,"13488 1200")=0 then call fault "NOT_MODELLED","the graphic field" nm "with CCSID("code")","Modelled: G with CCSID(13488) or CCSID(1200), which is UCS-2."; y="A"; end; else if code\=="" then if code\==37 | y\=="A" then call fault "NOT_MODELLED","the keyword CCSID("code") of the field" nm
        if varying then do; if y\=="A" | dt\=="" then call fault "BAD_OPERAND","VARLEN for" nm", which is no characters"; end
        if words["ALWNULL"]\==.nil then if words["ALWNULL"]\=="" then call fault "BAD_OPERAND","ALWNULL("words["ALWNULL"]")","IBM: this keyword has no parameters."
        if d="" then call fault "BAD_OPERAND","the field" nm "has no length","Columns 30 to 34."
        if d~right(1)==" " then call fault "BAD_OPERAND","the length of" nm "does not end in column 34","IBM: the length must be right-aligned; leading zeros are optional."
        d=d~strip; if pos(d~left(1),"+-")>0 then call fault "BAD_OPERAND","the length" d "of" nm "is a change, and" nm "refers to no other field","+n and -n are for a field with R in column 29."
        if d~verify("0123456789")>0 then call fault "BAD_OPERAND","the length of" nm "is '"d"'"; if q\=="" & q~verify("0123456789")>0 then call fault "BAD_OPERAND","the decimal positions of" nm "are '"q"'"
        if u\==" " & u\=="B" then call fault "BAD_OPERAND","'"u"' in column 38 for" nm,"IBM: in a physical file B stands there, or nothing; a field is for input and output."
        hex=(y=="H"); if hex then y="A"
        if y=="A" then do; if q\=="" then call fault "BAD_OPERAND",nm "is" word("characters hexadecimal",1+hex) "and has decimal positions"; if wide & d~datatype("W") then d=2*d; if d<1 | d>32766 then call fault "BAD_OPERAND","the length of" nm "is" d,"IBM: 1 through 32 766."; q=0; end
        else do
          if q=="" then q=0; top=word("63 63 18",pos(y,"SPB")); here=word("31 31 9",pos(y,"SPB"))
          if d<1 | d>top then call fault "BAD_OPERAND",nm "has" d~trunc "digits","IBM:" word("zoned packed binary",pos(y,"SPB")) "has 1 through" top "digits."
          if q>d then call fault "BAD_OPERAND",nm "has" d~trunc "digits and" q~trunc "decimal positions"
          if y=="B" & q>0 & d>9 then call fault "BAD_OPERAND","the binary field" nm "has" d~trunc "digits and decimal positions","IBM: with more than 9 digits the decimal positions of a binary field must be 0."
          if d>here then call fault "NOT_MODELLED",nm "with" d~trunc "digits","Modelled:" here "digits for this type. IBM allows" top"."
          if y=="B" & q>0 then call fault "NOT_MODELLED","the binary field" nm "with decimal positions"
        end
        f=.DdsField~new; f~name=nm; f~type=y; f~hex=hex; f~digits=d~trunc; f~decimals=q~trunc; f~from=length+1; f~dt=dt; f~varying=varying; f~wide=wide; if words["ALWNULL"]\==.nil then do; nulls=nulls+1; f~nul=nulls; end; fields~append(f); length=length+f~bytes
        if length>32766 then call fault "BAD_OPERAND","the record is" length "bytes long with" nm,"IBM: 32 766 bytes are the most."
      end
      when pos(t,"JSO")>0 then call fault "NOT_MODELLED","'"t"' in column 17: a logical file","Modelled: the physical file. R for the record format, K for a key field, nothing for a field."
      otherwise call fault "BAD_DIRECTIVE","'"t"' in column 17 of DDS","In a physical file: R for the record format, K for a key field, nothing for a field."
    end
  end
  n=first; if format=="" | fields~items=0 then call fault "NO_CODE","the DDS of" name "describes no record"
  if unique & keys~items=0 then call fault "BAD_DIRECTIVE","the file" name "is UNIQUE and has no key"
  return
refused:
  f=faultFrom(condition("O")); if f~line=0 then do; f~line=n; k=n-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  /* the columns of the line, as IBM's editor heads them for a physical file, and the line under them */
  k=f~line-first+1; if k>0 & k<=lines~items & f~hint~pos("T.Name+")=0 then f~hint=(f~hint "The columns of this line:")~strip||"0A"x"     A..........T.Name++++++RLen++TDpB......Functions++++++++++++++++++++++++++++"||"0A"x||lines[k]~strip("T")
  raise syntax 93.900 array(f)
::method keywordList private               /* KEYWORD KEYWORD(parameters) ... -> pairs of the name and what stands in its brackets */
  use arg t
  a=.array~new; t=t~strip
  do while t\==""
    p=t~verify(" (","M"); if p=0 then do; a~append(.array~of(t~upper,"")); leave; end
    w=t~left(p-1)~upper; if w=="" then call fault "BAD_OPERAND","a keyword is missing before" t~left(12)
    if t~substr(p,1)==" " then do; a~append(.array~of(w,"")); t=t~substr(p)~strip; iterate; end
    depth=0; quote=.false; q=0
    do k=p to t~length
      c=t~substr(k,1); if c=="'" then quote=\quote; if quote then iterate
      if c=="(" then depth=depth+1; if c==")" then do; depth=depth-1; if depth=0 then do; q=k; leave; end; end
    end
    if q=0 then call fault "BAD_OPERAND","the keyword" w "has a bracket or a quote that nothing closes"
    a~append(.array~of(w,t~substr(p+1,q-p-1))); t=t~substr(q+1)
    if t\=="" & t~left(1)\==" " then call fault "BAD_OPERAND","'"t~left(12)~strip"' stands directly behind the keyword" w,"A blank separates two keywords."
    t=t~strip
  end
  return a
::method marker                            /* the line that tells the machine of the file: library/name, record length, keys as place.bytes.type, unique or not */
  expose name fields keys unique length down nulls
  t=""; j=0; do k over keys; j=j+1; t=t","k~from"."k~bytes"."k~type||copies("D",down[j]); end; if t=="" then t=",-"
  return "/* MIFILE: QGPL/"name length+nulls t~substr(2) word("N U",1+unique) "*/"

::class DdsField public
::constant module_version "0.1-dev96"
::constant module_lastChanged "2027-01-01"
::attribute name
::attribute type                           /* A characters, S zoned, P packed, B binary */
::attribute digits                         /* or characters */
::attribute decimals
::attribute from
::attribute hex                            /* type H: bytes that the system does not read as characters; it is laid out and compared like A */
::attribute dt                             /* D a date, T a time, S a timestamp (characters, *ISO), else "" */
::attribute varying                        /* VARLEN: 2 bytes with the length stand before the characters */
::attribute wide                           /* UCS-2: two bytes for a character; digits counts the bytes */
::attribute nul                            /* ALWNULL: which of the bytes behind the record says that it is null, or 0 */
::attribute level
::attribute record                         /* the number of its record type in an RPG program */
::attribute plus                           /* field indicators of RPG */
::attribute minus
::attribute zero
::attribute usage                          /* in a display file: I input, O output, B both, H hidden */
::attribute row                            /* in a display file: the line and the position; the program does nothing with them */
::attribute column
::method init
  expose level record plus minus zero usage row column hex dt varying nul wide
  wide=.false; dt=""; varying=.false; nul=0; hex=.false; level=0; record=1; plus=""; minus=""; zero=""; usage=""; row=0; column=0
::method bytes
  expose type digits varying
  if varying then return digits+2; if type=="P" then return digits%2+1; if type=="B" then return 2+2*(digits>4)
  return digits
::method declared
  expose type digits decimals
  select case type; when "A" then return "CHAR("digits")"; when "S" then return "ZND("digits","decimals")"; when "P" then return "PKD("digits","decimals")"; otherwise return "BIN("2+2*(digits>4)")"; end

/* A display file.  The program needs of it: the record formats, their named fields with type, length and usage, and the command keys
 * (CAnn and CFnn) with the indicators they set.  Where a field stands, and every keyword that only changes how the screen looks,
 * is read past; the line and the position of a field are kept for whoever shows the screen.
 * Columns: A in 6, conditions in 7 to 16, R in 17, the name from 19, the length to 34, the type in 35, decimals in 36 and 37,
 * the usage in 38, the line in 39 to 41, the position in 42 to 44, keywords from 45. */
::class DdsDisplay public
::constant module_version "0.1-dev97"
::constant module_lastChanged "2027-01-01"
::attribute name
::attribute formats                        /* in the order of the source */
::attribute keys                           /* of the whole file: an array of key and indicator, as CA03 03 */
::attribute length                         /* of the longest record */
::method init
  expose name formats keys length
  use arg name,lines,first=1
  formats=.array~new; keys=.array~new; length=0; n=first-1; cur=.nil; signal on syntax name refused
  if name~length>10 then call fault "BAD_OPERAND","'"name"' is no name of a file: 10 characters are the most"
  do l over lines
    n=n+1; if l="" | l~substr(7,1)=="*" then iterate
    if l~pos("09"x)>0 then call fault "BAD_DIRECTIVE","there is a tabulator in this line","DDS goes by columns; only blanks fill them."
    if l~length>80 then call fault "BAD_DIRECTIVE","this line has" l~length "characters; a record of the source has 80"
    if l~substr(6,1)~upper\=="A" then call fault "BAD_DIRECTIVE","'"l~substr(6,1)"' in column 6; a line of DDS has A there"
    t=l~substr(17,1)~upper; nm=l~substr(19,10)~strip~upper; kw=l~substr(45,36)~strip; conditioned=(l~substr(7,10)\="")
    if conditioned & cur\==.nil & t\=="R" & l~substr(19,26)\="" then do i over l~substr(7,10)~translate("   ","NAO")~makearray(" "); if i~datatype("W") & i~length=2 then if \cur~conditions~hasItem(i) then cur~conditions~append(i); end      /* of a field or of a constant */
    if t=="R" then do
      if nm=="" then call fault "BAD_OPERAND","the record format has no name"
      do x over formats; if x~name==nm then call fault "LABEL_TWICE","there are two record formats" nm; end
      cur=.DdsFormat~new(nm); formats~append(cur)
    end
    do k over self~keysOf(kw)                     /* command keys: of the file before the first format, else of the format */
      if conditioned then call fault "NOT_MODELLED","the key" k[1] "with a condition in columns 7 to 16"
      if cur==.nil then keys~append(k); else cur~keys~append(k)
    end
    do w over self~keywordsOf(kw)                 /* subfiles: the records are the job's, the pages are the workstation's */
      u=w[1]
      if wordpos(u,"SFLDROP SFLFOLD SFLLIN SFLMSG SFLMSGID SFLMSGRCD SFLMSGKEY SFLPGMQ SFLROLVAL SFLSCROLL SFLENTER SFLCSRRRN SFLMODE SFLRNA SFLDLT SFLSNGCHC SFLMLTCHC SFLRTNSEL SFLCHCCTL SFLCSRPRG SFLFIL")>0 then call fault "NOT_MODELLED","the keyword" u "of a subfile","Modelled: SFL, SFLCTL, SFLSIZ, SFLPAG, SFLDSP, SFLDSPCTL, SFLCLR, SFLINZ, SFLEND, SFLRCDNBR, SFLNXTCHG, and the keys PAGEUP, PAGEDOWN, ROLLUP, ROLLDOWN."
      if wordpos(u,"SFL SFLCTL SFLSIZ SFLPAG SFLDSP SFLDSPCTL SFLCLR SFLINZ SFLEND SFLNXTCHG")=0 then iterate
      if cur==.nil then call fault "BAD_DIRECTIVE","the keyword" u "stands before a record format"
      if u\=="SFLRCDNBR" & nm\=="" & t\=="R" then call fault "BAD_DIRECTIVE","the keyword" u "stands at the field" nm", and belongs to the record format"
      select
        when u=="SFL" then cur~kind="SFL"
        when u=="SFLCTL" then do
          r=w[2]~strip~upper; y=self~format(r); if y==.nil then call fault "UNDEFINED_LABEL","SFLCTL("r"): there is no record format" r "before this one"
          if y~kind\=="SFL" then call fault "BAD_OPERAND","SFLCTL("r"):" r "has no keyword SFL"; cur~kind="SFLCTL"; cur~subfile=r
        end
        when u=="SFLSIZ" | u=="SFLPAG" then do
          v=w[2]~strip; if \v~datatype("W") then call fault "NOT_MODELLED",u"("v")","A number, as SFLSIZ(0050). A program-to-system field for the size is not modelled."
          if v<1 | v>9999 then call fault "BAD_OPERAND",u"("v"): 1 to 9999"; if u=="SFLSIZ" then cur~size=v~trunc; else cur~page=v~trunc
        end
        otherwise cur~options[u]=self~conditionOf(l)
      end
    end
    u=kw~upper~translate(" ","(")~word(1)
    if wordpos(u,"INDARA USRDFN MNUBAR PULLDOWN WINDOW")>0 then call fault "NOT_MODELLED","the keyword" u "of a display file","Modelled: record formats with fields, command keys and subfiles. Windows and a separate indicator area are not."
    select
      when t=="R" then nop
      when t\==" " then call fault "NOT_MODELLED","'"t"' in column 17 of the DDS of a display file","Modelled: R for a record format, blank for a field."
      when nm=="" then nop                        /* a constant, or a keyword alone: how the screen looks */
      otherwise do
        if cur==.nil then call fault "BAD_DIRECTIVE","the field" nm "stands before a record format","A line with R in column 17 names it."
        if l~substr(29,1)\==" " then call fault "NOT_MODELLED","a field that refers to another one (R in column 29)"
        do x over cur~fields; if x~name==nm then call fault "LABEL_TWICE","there are two fields" nm "in the format" cur~name; end
        d=l~substr(30,5)~strip; q=l~substr(36,2)~strip; y=l~substr(35,1)~upper; g=l~substr(38,1)~upper; if g==" " then g="O"
        if \d~datatype("W") then call fault "BAD_OPERAND","the length of" nm "is '"d"'"; if q\=="" & \q~datatype("W") then call fault "BAD_OPERAND","the decimal positions of" nm "are '"q"'"
        if y==" " then y=word("A S",1+(q\=="")); if y=="Y" then y="S"; if "AS"~pos(y)=0 then call fault "NOT_MODELLED","the data type" y "of" nm "in a display file","Modelled: A, S and Y."
        if "IOBH"~pos(g)=0 then call fault "NOT_MODELLED","the usage" g "of" nm,"Modelled: I input, O output, B both, H hidden."
        if y=="A" then do; if q\=="" then call fault "BAD_OPERAND",nm "is characters and has decimal positions"; if d<1 | d>1920 then call fault "BAD_OPERAND","the length of" nm "is" d; q=0; end
        else do; if q=="" then q=0; if d<1 | d>31 | q>d then call fault "BAD_OPERAND",nm "has" d "digits and" q "decimal positions"; end
        f=.DdsField~new; f~name=nm; f~type=y; f~digits=d~trunc; f~decimals=q~trunc; f~usage=g; f~from=cur~length+1
        r=l~substr(39,3)~strip; c=l~substr(42,3)~strip; if r~datatype("W") then f~row=r~trunc; if c~datatype("W") then f~column=c~trunc
        cur~fields~append(f); cur~length=cur~length+f~bytes; length=max(length,cur~length)
      end
    end
  end
  n=first; if formats~items=0 then call fault "NO_CODE","the DDS of" name "describes no record format"
  do x over formats
    if x~kind=="SFLCTL" then do
      if x~page=0 then call fault "BAD_DIRECTIVE","the subfile control format" x~name "has no SFLPAG"; if x~size=0 then call fault "BAD_DIRECTIVE","the subfile control format" x~name "has no SFLSIZ"
      if x~size<x~page then call fault "BAD_OPERAND","SFLSIZ("||x~size") of" x~name "is less than SFLPAG("||x~page")"
      do y over formats; if y\==x & y~kind=="SFLCTL" & y~subfile==x~subfile then call fault "LABEL_TWICE","the subfile" x~subfile "has two control formats"; end
    end
    else if x~size+x~page>0 then call fault "BAD_DIRECTIVE","SFLSIZ and SFLPAG belong to a format with SFLCTL, and" x~name "has none"
  end
  do x over formats; if x~kind=="SFL" then do; own=.false; do y over formats; if y~subfile==x~name then own=.true; end; if \own then call fault "BAD_DIRECTIVE","the subfile record" x~name "has no control format","A format behind it names it: SFLCTL("||x~name")."; end; end
  return
refused:
  f=faultFrom(condition("O")); if f~line=0 then do; f~line=n; k=n-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  /* the columns of the line, as IBM's editor heads them for a display file, and the line under them */
  k=f~line-first+1; if k>0 & k<=lines~items & f~hint~pos("T.Name+")=0 then f~hint=(f~hint "The columns of this line:")~strip||"0A"x"     AAN01N02N03T.Name++++++RLen++TDpBLinPosFunctions++++++++++++++++++++++++++++"||"0A"x||lines[k]~strip("T")
  raise syntax 93.900 array(f)
::method keywordsOf private                /* the keywords of a line -> name and what stands in its brackets */
  use arg kw
  a=.array~new; x=""; depth=0; quote=.false
  do c over (kw" ")~makearray("")
    if c=="'" then quote=\quote; if \quote then do; if c=="(" then depth=depth+1; if c==")" then depth=depth-1; end
    if c==" " & depth<=0 & \quote then do
      if x\=="" then do; parse var x w "(" r; if r~right(1)==")" then r=r~left(r~length-1); a~append(.array~of(w~upper,r)); end
      x=""; depth=0; iterate
    end
    x=x||c
  end
  return a
::method conditionOf private               /* columns 7 to 16: up to three indicators, each with N or without -> "40 N41", or "" for always */
  use arg l
  if l~substr(7,1)\==" " then call fault "NOT_MODELLED","'"l~substr(7,1)"' in column 7 of DDS: a condition over more than one line"
  t=""
  do p=8 to 14 by 3
    w=l~substr(p,3)~upper; if w="" then iterate
    i=w~substr(2,2); if \i~datatype("W") | i~pos(" ")>0 | i<1 | "N "~pos(w~left(1))=0 then call fault "BAD_OPERAND","'"w"' in columns" p "to" p+2 "is no indicator","An indicator is 01 to 99, with N before it for off."
    t=t w~strip
  end
  return t~strip
::method keysOf private                    /* CA03(03 'Exit') CF05(05) in the keywords of a line -> key and indicator; PAGEDOWN(26) and its sisters -> PGDN and indicator */
  use arg kw
  a=.array~new; u=kw~upper; p=1
  do w over self~keywordsOf(kw)
    at=wordpos(w[1],"PAGEUP PAGEDOWN ROLLDOWN ROLLUP"); if at=0 then iterate
    i=w[2]~word(1); if i==.nil then i=""; if \i~datatype("W") | i~length\=2 | i<1 then call fault "NOT_MODELLED","the key" w[1] "without a response indicator from 01 to 99"
    a~append(.array~of(word("PGUP PGDN PGUP PGDN",at),i))
  end
  do forever
    p1=u~pos("CA",p); p2=u~pos("CF",p); if p1=0 then p1=p2; else if p2>0 then p1=min(p1,p2); if p1=0 then leave
    w=u~substr(p1,4); p=p1+2
    if \w~substr(3,2)~datatype("W") | pos(u~substr(p1+4,1),"( ")=0 then iterate; if p1>1 then if u~substr(p1-1,1)\==" " then iterate
    if w~right(2)<1 | w~right(2)>24 then call fault "BAD_OPERAND",w "is no command key: 01 to 24"
    /* IBM: CAnn[(response-indicator ['text'])].  Without an indicator the key is valid all the same; control comes back to the program and no
     * indicator says which key it was.  Such a key has the indicator 00 here. */
    i="00"
    if u~substr(p1+4,1)=="(" then do
      i=u~substr(p1+5)~translate(" ",")")~word(1); if i~left(1)=="'" | i=="" then i="00"
      else if \i~datatype("W") | i~length\=2 | i<1 then call fault "BAD_OPERAND","the command key" w "with '"i"' in its brackets","IBM:" w", or" w"(nn), or" w"(nn 'text'), with a response indicator from 01 to 99."
    end
    a~append(.array~of(w,i))
  end
  return a
::method when private                      /* the condition of a keyword of a format for the marker: - not there, * always, or 40+N41 */
  use arg x,k
  c=x~options[k]; if c==.nil then return "-"; if c=="" then return "*"
  return c~translate("+"," ")
::method format                            /* by its name, or .nil */
  expose formats
  use arg n
  do x over formats; if x~name==n then return x; end
  return .nil
::method marker                            /* the line that tells the machine of the file: for each format its name, length, fields and keys */
  expose name formats keys
  t="/* MIDSPF: QGPL/"name
  do x over formats
    fl=""; do f over x~fields; fl=fl","f~name"."f~type"."f~digits"."f~decimals"."f~usage"."f~from; end; if fl=="" then fl=",-"
    kl=""; do k over keys; kl=kl","k[1]"."k[2]; end; do k over x~keys; kl=kl","k[1]"."k[2]; end; if kl=="" then kl=",-"
    sf="-"                                        /* a subfile record: S and when SFLNXTCHG holds; its control format: C, the record, size, page, when SFLCLR and SFLINZ hold */
    if x~kind=="SFL" then sf="S,"self~when(x,"SFLNXTCHG")
    if x~kind=="SFLCTL" then sf="C,"||x~subfile","||x~size","||x~page","self~when(x,"SFLCLR")","self~when(x,"SFLINZ")
    t=t x~name":"||x~length":"fl~substr(2)":"kl~substr(2)":"sf
  end
  return t "*/"

::class DdsFormat public                   /* a record format of a display file */
::constant module_version "0.1-dev97"
::constant module_lastChanged "2027-01-01"
::attribute name
::attribute fields
::attribute keys
::attribute length
::attribute kind                           /* "", SFL for a subfile record, SFLCTL for its control format */
::attribute subfile                        /* of a control format: the name of its subfile record */
::attribute size                           /* SFLSIZ */
::attribute page                           /* SFLPAG */
::attribute conditions                     /* the indicators in columns 7 to 16 of its fields and constants */
::attribute options                        /* SFLDSP SFLDSPCTL SFLCLR SFLINZ SFLEND SFLNXTCHG -> the condition, "" for always */
::method init
  expose name fields keys length kind subfile size page options
  use arg name
  fields=.array~new; keys=.array~new; length=0; kind=""; subfile=""; size=0; page=0; options=.directory~new; self~conditions=.array~new
