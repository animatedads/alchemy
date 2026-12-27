/* IbmDds.cls - data description specifications of a physical file, as CRTPF reads them.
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
::method init
  expose level record plus minus zero
  level=0; record=1; plus=""; minus=""; zero=""
::method bytes
  expose type digits
  if type=="P" then return digits%2+1; if type=="B" then return 2+2*(digits>4)
  return digits
::method declared
  expose type digits decimals
  select case type; when "A" then return "CHAR("digits")"; when "S" then return "ZND("digits","decimals")"; when "P" then return "PKD("digits","decimals")"; otherwise return "BIN("2+2*(digits>4)")"; end
