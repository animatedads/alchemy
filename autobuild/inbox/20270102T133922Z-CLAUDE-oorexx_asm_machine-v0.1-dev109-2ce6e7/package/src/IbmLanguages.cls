/* IbmLanguages.cls - a source file with programs in several languages of the AS/400 -> one source of the Machine Interface.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A program begins with a comment that has the name of its compiler and its own:   /* CRTCLPGM: PAYROLL */   /* QPRCRTPG: TAX */
 * A physical file begins the same way, with its DDS behind:   /* CRTPF: ORDERS */   It is there, in QGPL and empty, when the run begins.
 * So does a copy member of ILE RPG, which /COPY or /INCLUDE names as it is written there:   /* RPGCOPY: QRPGLESRC,CUSTDS */
 * A logical file over it, behind it:   /* CRTLF: ORDERSL1 */
 * A module of ILE RPG with procedures for the programs of the file:   /* CRTRPGMOD: UTILS */   (IbmRpgBind.cls)
 * So does a display file:   /* CRTDSPF: CUSTSCR */   and a printer file:   /* CRTPRTF: REPORT */
 * The first program needs none: its language is that of the file, and its name MAIN. */
::requires "AsmMachineCore.cls"
::requires "IbmMi.cls"
::requires "IbmCl.cls"
::requires "IbmRpg.cls"
::requires "IbmRpgBind.cls"
::requires "IbmCobol.cls"
::requires "IbmDds.cls"
::options digits 70

::class IbmLanguages public
::constant module_version "0.1-dev101"
::constant module_lastChanged "2027-01-02"
::method languages class                   /* a name for --chip, the comment that begins a program, the translator */
  return .array~of(.array~of("ibm-cl","CRTCLPGM:",.ClTranslator),.array~of("ibm-rpg","CRTRPGPGM:",.RpgTranslator),.array~of("ibm-rpgle","CRTBNDRPG:",.RpgIvTranslator),.array~of("sqlrpgle","CRTSQLRPGI:",.nil),.array~of("rpgmod","CRTRPGMOD:",.nil),.array~of("ibm-cobol","CRTCBLPGM:",.CobolTranslator),.array~of("ibm-mi","QPRCRTPG:",.nil),.array~of("rpgcopy","RPGCOPY:",.nil),.array~of("dds","CRTPF:",.nil),.array~of("dds","CRTLF:",.nil),.array~of("dspf","CRTDSPF:",.nil),.array~of("prtf","CRTPRTF:",.nil))
::method isLanguage class
  use arg name
  do l over self~languages; if name~lower==l[1] & l[3]\==.nil then return .true; end
  return .false
/* -> the source itself, when all of it is Machine Interface; otherwise an array of lines of Machine Interface */
::method translate class
  use arg text,language="ibm-mi"
  if text~isA(.array) then lines=text
  else lines=text~changestr("0D"x,"")~makearray
  now=language~lower; name="MAIN"; parts=.array~new; from=1; n=0; other=(now\=="ibm-mi")
  do l over lines
    n=n+1; m=self~mark(l); if m==.nil then iterate
    if m[1]\=="ibm-mi" then other=.true
    if m[1]=="ibm-mi" & now=="ibm-mi" then iterate        /* Machine Interface has several programs in one source by itself */
    if self~hasText(lines,from,n-1) then parts~append(.array~of(now,name,from,n-1)); else if parts~items=0 then nop
    now=m[1]; if now=="sqlrpgle" then now="ibm-rpgle"; name=m[2];      /* CRTSQLRPGI: the same language, EXEC SQL goes in every ILE RPG source here */
    from=n+(now\=="ibm-mi")
  end
  if \other then return text
  if self~hasText(lines,from,n) | parts~items=0 then parts~append(.array~of(now,name,from,n))
  out=.array~new; members=.directory~new
  do p over parts
    if p[1]=="rpgcopy" then do                   /* a copy member of ILE RPG, for /COPY and /INCLUDE: its lines are kept under its name */
      if members["COPY:"p[2]]\==.nil then do; f=.AsmFault~new("LABEL_TWICE","there are two copy members" p[2],""); f~line=p[3]; raise syntax 93.900 array(f); end
      copy=.array~new; do k=p[3] to p[4]; copy~append(lines[k]~string); end; members["COPY:"p[2]]=copy; iterate
    end
    if wordpos(p[1],"dds dspf prtf")=0 then iterate
    if p[1]=="prtf" then do                      /* a printer file: what is printed goes to the output of the machine, so the machine itself needs no line for it */
      if members[p[2]]\==.nil then do; f=.AsmFault~new("LABEL_TWICE","there are two files" p[2],""); f~line=p[3]; raise syntax 93.900 array(f); end
      members[p[2]]=.DdsPrinter~new(p[2],lines~section(p[3],p[4]-p[3]+1),p[3],members); iterate
    end
    if p[1]=="dspf" then do
      if members[p[2]]\==.nil then do; f=.AsmFault~new("LABEL_TWICE","there are two files" p[2],""); f~line=p[3]; raise syntax 93.900 array(f); end
      members[p[2]]=.DdsDisplay~new(p[2],lines~section(p[3],p[4]-p[3]+1),p[3],members); out~append(members[p[2]]~marker); iterate
    end
    if members[p[2]]\==.nil then do; f=.AsmFault~new("LABEL_TWICE","there are two files" p[2],""); f~line=p[3]; raise syntax 93.900 array(f); end
    members[p[2]]=.DdsFile~new(p[2],lines~section(p[3],p[4]-p[3]+1),p[3],members); out~append(members[p[2]]~marker)
  end
  binder=.nil
  do p over parts                            /* modules of ILE RPG: one with NOMAIN is there for the others, and one without is a program */
    if p[1]\=="rpgmod" then iterate; p[1]="ibm-rpgle"; if binder==.nil then binder=.RpgBinder~new; binder~collect(lines~section(p[3],p[4]-p[3]+1),p[2],p[3])
  end
  if binder\==.nil then if binder~exports~items>0 then members["*BINDER"]=binder
  do l over lines; if l~upper~space(0)~pos("/*HOSTCMD*/")>0 then members["*HOSTCMD"]=1; end      /* commands that CL does not know go to the host */
  do p over parts
    if wordpos(p[1],"dds dspf prtf rpgcopy")>0 then iterate
    a=lines~section(p[3],p[4]-p[3]+1)
    if p[1]=="ibm-mi" then do; if self~mark(a[1]~string)==.nil then out~append("/* QPRCRTPG:" p[2] "*/"); out~appendAll(a); iterate; end
    do l over self~languages; if l[1]==p[1] then out~appendAll(l[3]~new~translate(a,p[2],p[3],members)); end
  end
  return out
::method mark class private                /* the line that begins a program -> language and name, or .nil */
  use arg line
  u=line~upper
  do l over self~languages
    p=u~pos(l[2]); if p=0 then iterate
    if u~left(p-1)~strip~verify("/* ")>0 then iterate
    w=u~substr(p+l[2]~length)~translate(" ","*/")~word(1); if l[1]=="rpgcopy" then do; w=u~substr(p+l[2]~length)~word(1); if w=="*" then w=""; end; if l[1]=="ibm-mi" then do; w=u~substr(p+l[2]~length)~word(1); if w~left(1)=="*" then w=""; end
    if w=="" then do; if l[1]=="ibm-mi" then return .nil; call fault "BAD_DIRECTIVE",l[2] "names no program","/*" l[2] "NAME */"; end
    return .array~of(l[1],w)
  end
  return .nil
::method hasText class private
  use arg lines,from,last
  do j=from to last; if lines[j]~strip\=="" then return .true; end
  return .false
