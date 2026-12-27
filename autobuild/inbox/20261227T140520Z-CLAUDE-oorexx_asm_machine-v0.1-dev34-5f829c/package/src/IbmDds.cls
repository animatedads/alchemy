/* IbmDds.cls - data description specifications of a physical file, as CRTPF reads them, and of a display file, as CRTDSPF reads them.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 * The columns are IBM's: A in 6, R or K in 17, the name from 19, the length to 34, the type in 35, decimals in 36 and 37, keywords from 45. */
::requires "AsmMachineCore.cls"

::class DdsFile public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-26"
::attribute name
::attribute format
::attribute fields
::attribute keys
::attribute unique
::attribute length
::method init
  expose name format fields keys unique length
  use arg name,lines,first=1
  format=""; fields=.array~new; keys=.array~new; unique=.false; length=0; n=first-1; signal on syntax name refused
  if name~length>10 then call fault "BAD_OPERAND","'"name"' is no name of a file: 10 characters are the most"
  do l over lines
    n=n+1; if l="" | l~substr(7,1)=="*" then iterate
    if l~pos("09"x)>0 then call fault "BAD_DIRECTIVE","there is a tabulator in this line","DDS goes by columns; only blanks fill them."
    if l~length>80 then call fault "BAD_DIRECTIVE","this line has" l~length "characters; a record of the source has 80"
    if l~substr(6,1)~upper\=="A" then call fault "BAD_DIRECTIVE","'"l~substr(6,1)"' in column 6; a line of DDS has A there"
    if l~substr(7,10)\="" | l~substr(18,1)\==" " then call fault "NOT_MODELLED","entries in columns 7 to 16 and 18 of DDS"
    t=l~substr(17,1)~upper; nm=l~substr(19,10)~strip~upper; kw=l~substr(45,36)~strip
    select
      when t=="R" then do
        if format\=="" then call fault "NOT_MODELLED","a second record format; a physical file has one"; if nm=="" then call fault "BAD_OPERAND","the record format has no name"
        if kw\=="" & kw~upper~left(5)\=="TEXT(" then call fault "NOT_MODELLED","the keyword" kw "of a record format","Modelled: TEXT. A logical file (PFILE) is not."
        format=nm
      end
      when t=="K" then do
        if kw\=="" then call fault "NOT_MODELLED","the keyword" kw "of a key field"
        f=.nil; do x over fields; if x~name==nm then f=x; end; if f==.nil then call fault "UNDEFINED_LABEL","the key field" nm "is no field of the record"
        keys~append(f)
      end
      when t==" " & nm=="" then do; if kw~upper\=="UNIQUE" | fields~items>0 | format\=="" then call fault "NOT_MODELLED","the keyword" kw "of the file","Modelled: UNIQUE, before the record format."; unique=.true; end
      when t==" " then do
        if format=="" then call fault "BAD_DIRECTIVE","the field" nm "stands before the record format","A line with R in column 17 names it."
        if l~substr(29,1)\==" " then call fault "NOT_MODELLED","a field that refers to another one (R in column 29)"
        if kw\=="" & wordpos(kw~upper~left(kw~pos("(")),"TEXT( COLHDG(")=0 then call fault "NOT_MODELLED","the keyword" kw "of a field","Modelled: TEXT and COLHDG, which change nothing."
        do x over fields; if x~name==nm then call fault "LABEL_TWICE","there are two fields" nm; end
        d=l~substr(30,5)~strip; q=l~substr(36,2)~strip; y=l~substr(35,1)~upper
        if \d~datatype("W") then call fault "BAD_OPERAND","the length of" nm "is '"d"'"; if q\=="" & \q~datatype("W") then call fault "BAD_OPERAND","the decimal positions of" nm "are '"q"'"
        if y==" " then y=word("A P",1+(q\=="")); if "ASPB"~pos(y)=0 then call fault "NOT_MODELLED","the data type" y "of" nm,"Modelled: A, S, P and B."
        if y=="A" then do; if q\=="" then call fault "BAD_OPERAND",nm "is characters and has decimal positions"; if d<1 | d>32766 then call fault "BAD_OPERAND","the length of" nm "is" d; q=0; end
        else do; if q=="" then q=0; top=word("31 31 9",pos(y,"SPB")); if d<1 | d>top | q>d then call fault "BAD_OPERAND",nm "has" d "digits and" q "decimal positions"; if y=="B" & q>0 then call fault "NOT_MODELLED","the binary field" nm "with decimal positions"; end
        f=.DdsField~new; f~name=nm; f~type=y; f~digits=d+0; f~decimals=q+0; f~from=length+1; fields~append(f); length=length+f~bytes
      end
      otherwise call fault "NOT_MODELLED","'"t"' in column 17 of DDS","Modelled: R for the record format, K for a key field, blank for a field."
    end
  end
  n=first; if format=="" | fields~items=0 then call fault "NO_CODE","the DDS of" name "describes no record"
  if unique & keys~items=0 then call fault "BAD_DIRECTIVE","the file" name "is UNIQUE and has no key"
  return
refused:
  f=faultFrom(condition("O")); if f~line=0 then do; f~line=n; k=n-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  raise syntax 93.900 array(f)
::method marker                            /* the line that tells the machine of the file: library/name, record length, keys as place.bytes.type, unique or not */
  expose name fields keys unique length
  t=""; do k over keys; t=t","k~from"."k~bytes"."k~type; end; if t=="" then t=",-"
  return "/* MIFILE: QGPL/"name length t~substr(2) word("N U",1+unique) "*/"

::class DdsField public
::constant module_version "0.1-dev20"
::constant module_lastChanged "2026-12-26"
::attribute name
::attribute type                           /* A characters, S zoned, P packed, B binary */
::attribute digits                         /* or characters */
::attribute decimals
::attribute from
::attribute level
::attribute record                         /* the number of its record type in an RPG program */
::attribute plus                           /* field indicators of RPG */
::attribute minus
::attribute zero
::attribute usage                          /* in a display file: I input, O output, B both, H hidden */
::attribute row                            /* in a display file: the line and the position; the program does nothing with them */
::attribute column
::method init
  expose level record plus minus zero usage row column
  level=0; record=1; plus=""; minus=""; zero=""; usage=""; row=0; column=0
::method bytes
  expose type digits
  if type=="P" then return digits%2+1; if type=="B" then return 2+2*(digits>4)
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
::constant module_version "0.1-dev32"
::constant module_lastChanged "2026-12-27"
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
    do k over self~keysOf(kw)                     /* command keys: of the file before the first format, else of the format */
      if conditioned then call fault "NOT_MODELLED","the command key" k[1] "with a condition in columns 7 to 16"
      if cur==.nil then keys~append(k); else cur~keys~append(k)
    end
    u=kw~upper~translate(" ","(")~word(1)
    if wordpos(u,"SFL SFLCTL INDARA USRDFN MNUBAR PULLDOWN WINDOW")>0 then call fault "NOT_MODELLED","the keyword" u "of a display file","Modelled: record formats with fields and command keys. Subfiles, windows and a separate indicator area are not."
    select
      when t=="R" then do
        if nm=="" then call fault "BAD_OPERAND","the record format has no name"
        do x over formats; if x~name==nm then call fault "LABEL_TWICE","there are two record formats" nm; end
        cur=.DdsFormat~new(nm); formats~append(cur)
      end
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
        f=.DdsField~new; f~name=nm; f~type=y; f~digits=d+0; f~decimals=q+0; f~usage=g; f~from=cur~length+1
        r=l~substr(39,3)~strip; c=l~substr(42,3)~strip; if r~datatype("W") then f~row=r+0; if c~datatype("W") then f~column=c+0
        cur~fields~append(f); cur~length=cur~length+f~bytes; length=max(length,cur~length)
      end
    end
  end
  n=first; if formats~items=0 then call fault "NO_CODE","the DDS of" name "describes no record format"
  return
refused:
  f=faultFrom(condition("O")); if f~line=0 then do; f~line=n; k=n-first+1; if k>0 & k<=lines~items then f~source=lines[k]~strip; end
  raise syntax 93.900 array(f)
::method keysOf private                    /* CA03(03 'Exit') CF05(05) in the keywords of a line -> key and indicator */
  use arg kw
  a=.array~new; u=kw~upper; p=1
  do forever
    p1=u~pos("CA",p); p2=u~pos("CF",p); if p1=0 then p1=p2; else if p2>0 then p1=min(p1,p2); if p1=0 then leave
    w=u~substr(p1,4); p=p1+2
    if \w~substr(3,2)~datatype("W") | u~substr(p1+4,1)\=="(" then iterate; if p1>1 then if u~substr(p1-1,1)\==" " then iterate
    if w~right(2)<1 | w~right(2)>24 then call fault "BAD_OPERAND",w "is no command key: 01 to 24"
    i=u~substr(p1+5)~translate(" ",")")~word(1); if \i~datatype("W") | i~length\=2 | i<1 then call fault "NOT_MODELLED","the command key" w "without a response indicator from 01 to 99"
    a~append(.array~of(w,i))
  end
  return a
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
    t=t x~name":"||x~length":"fl~substr(2)":"kl~substr(2)
  end
  return t "*/"

::class DdsFormat public                   /* a record format of a display file */
::constant module_version "0.1-dev32"
::constant module_lastChanged "2026-12-27"
::attribute name
::attribute fields
::attribute keys
::attribute length
::method init
  expose name fields keys length
  use arg name
  fields=.array~new; keys=.array~new; length=0
