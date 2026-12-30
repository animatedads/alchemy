/* AosPl1.cls - runs PL/I sources through the PL/I (F) compiler that TK5 has, procedure PL1LFCLG: compile, link, go. One job for each source.
   It is a witness: what this compiler of the 1960s answers, a PL/I interpreter can be compared with.
   A file name.dd beside name.pl1 holds DD statements for the GO step (//GO.WORK DD ..).
   For each FILE there comes into the folder OUT:   name.out  what the program printed;  name.msg  the messages of the compiler;  name.prt  the whole printout
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 28 December 2026. */
::class AosPl1 public
::method init; expose build; use arg build
::method run                                               /* 0 when every job ran to its end; codes above 0 are answers, not faults */
  expose build
  use arg out,files; if SysFileExists(out) \= 1 then call SysMkDir out; bad=0
  do f over files
    if f~left(1)\=="/" then do; h=value("AOS_HERE",,"ENVIRONMENT"); if h\=="" then f=h"/"f; end
    s=.stream~new(f); if s~query("exists")=="" then do; build~note("no such file:" f); bad=bad+1; iterate; end
    source=s~arrayin; s~close; name=filespec("name",f); if name~pos(".")>1 then name=name~left(name~lastPos(".")-1)
    wide=0; do l over source; if l~length>72 then wide=wide+1; end
    if wide>0 then do; build~note(name":" wide "line(s) go past column 72 and are not run. The compiler reads columns 2 to 72"); bad=bad+1; iterate; end
    cards=.array~of("//P EXEC PL1LFCLG","//PL1L.SYSIN DD *"); cards~appendAll(source); cards~append("/*")
    d=.stream~new(f~left(f~lastPos(".")-1)".dd"); if f~lastPos(".")>1 & d~query("exists")\=="" then do; cards~appendAll(d~arrayin); d~close; end   /* name.dd: DD statements for the GO step */
    text=build~submit("AOSPL1",cards,6000,"ANY")
    self~keep(out"/"name".prt",text); self~keep(out"/"name".msg",self~messages(text)); self~keep(out"/"name".out",self~printed(text)); build~note(name":" self~codes(text))
  end
  return bad>0
::method keep private; use arg path,text; o=.stream~new(path); o~open("write replace"); o~charout(text); o~close
::method codes                                             /* PL1L=0000 LKED=0000 GO=0000 */
  use arg text; r=""; k=text~pos("IEF236I"); if k>0 then text=self~abends(text~left(k-1),text~substr(k))     /* the log of the job names an abend before the steps */
  do l over text~makearray("0a"x)
    parse var l "IEF142I" . step . "COND CODE" code .; if code\="" then r=r step"="code
    parse var l "IEF450I" . step . "- ABEND" code .; if code\="" then r=r step"=ABEND" code
    parse var l "IEF272I" . step . "- STEP WAS NOT" rest; if rest\="" then r=r step"=not-run"
  end
  return self~once(r)
::method abends private                                    /* the abend of a step goes where the step ends */
  use arg log,text
  do l over log~makearray("0a"x); parse var l "IEF450I" job step . "- ABEND"; if step=="" | l~pos("- ABEND")=0 then iterate; n="0a"x||l~strip("T","0d"x)||"0a"x; k=text~pos("STEP /"step~left(8)"/ STOP"); if k=0 then text=text||n; else text=text~left(k-1)||n||text~substr(k); end
  return text
::method once private; use arg r; o=""; do w over r~makearray(" "); if o~wordpos(w)=0 then o=o w; end; return o~strip
::method messages; use arg text; r=""; on=.false                                                             /* between the heading and the end of the diagnostics */
  do l over text~makearray("0a"x); if l~pos("COMPILER DIAGNOSTICS")>0 then on=.true; if on & l\="" then r=r||l~strip("T","0d"x)~strip("T")"0a"x; if l~pos("END OF DIAGNOSTICS")>0 then on=.false; end; return r
::method printed                                           /* the pages between the linkage editor and the last page of the job */
  use arg text; k=text~lastPos("AUTHORIZATION CODE IS"); if k=0 then return ""
  a=text~pos("0c"x,k); z=text~pos("****",k); if a=0 | z=0 then return ""; z=text~lastPos("0c"x,z); if z<=a then return ""
  r=""; do l over text~substr(a,z-a)~makearray("0a"x); r=r||l~strip("T","0d"x)~strip("T")"0a"x; end; return r~strip("L","0c"x)~strip("L","0a"x)
