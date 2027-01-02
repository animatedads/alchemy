/* test_json.rex - System.Text.Json (dev37).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * csharp140 to csharp144, csharp146 to csharp153 (dev38): .net8 is what .NET 8.0.34 printed; .net9, .net10 and .net11 stand beside it where 9.0.23, 10.0.16 and 11.0.1 say another thing.
 * csharp142 makes texts by chance, most of them wrong; all four say the same.  Here the scanner answers all 800 without the chip, and the whole serializer 8 on it.
 */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
.local~dir=here"assemblies/"
do one over .array~of("140 8 what Serialize writes","141 8 what Deserialize reads, and its faults","141 10 the same","143 11 JsonDocument and JsonElement",,
  "144 8 every type of number, enums, keys, cycles, constructors",,
  "146 8 converters of the program, Utf8JsonReader, Utf8JsonWriter","147 10 JsonNode, JsonObject, JsonArray, JsonValue","148 11 derived types, and the reader given to JsonSerializer",,
  "149 8 all of it together","150 8 types with types","150 11 the same","151 8 faults of the values for a constructor","151 11 the same",,
  "152 8 converters of structs, texts that are out of range","153 10 how a writer indents")      /* the other runtimes were run before the release: README */
  parse var one n as what
  r=.DotNetMachines~runProgram(fileText(.dir"csharp"n".dll"),.array~new,"",900000000,"",as)
  call ok "csharp"n".dll on .NET" as":" what, r["status"]=="RETURNED" & r["output"]==expected(n,as)
end
text=fileText(.dir"csharp142.net8")
r=.DotNetMachines~runProgram(fileText(.dir"csharp142.dll"),.array~of("8","5"),"",900000000,"",8)
call ok "csharp142.dll: 8 texts made by chance, on the chip", r["status"]=="RETURNED" & r["output"]~length>1000 & text~left(r["output"]~length)==r["output"]
call chance text
call letters 8; call letters 10
call case "6","",0
call case '{"X":1}',"",1
call case "","ReferenceHandler.Preserve",2
call case "1","",3
call case "1","",4
call case '{"$type":"c","Q":0}',"",5
call case "","a dictionary whose keys are Point in JSON",6
call case "","an address that is not absolute read from JSON",7
call case "","[JsonObjectCreationHandling] on L",8
call case "","JsonCommentHandling.Allow for Utf8JsonReader",12
call case 'a.b{"L":[{"X":1,"Y":2}]}',"",9
call case "abCD|ab_cd aBcDE|a_bc_de abCD|ab_cd a B|a_b ab C|ab_c iDs2GO|i_ds2_go àÉa|à_éa a1BC|a1_bc ","",10
do as over .array~of(8,11)
  late="- -"; if as=11 then late="2027-01-03T00:00:00.0000000+00:00 2027-01-03T00:00:00.0000000Unspecified"      /* 24:00 */
  call case "2027-01-02T03:04:05.0000000-03:30 2027-01-02T06:34:05.0000000+00:00Local;2027-01-02T03:04:00.0000000-03:00 2027-01-02T06:04:00.0000000+00:00Local;- -;- -;"late";2027-01-02T03:04:05.1234567+00:00 2027-01-02T03:04:05.1234567+00:00Local;"copies("- -;",9),"",11,as
end
say .passed "passed," .failed "failed"
exit .failed>0
::routine expected
  use arg n,as
  do v=as to 8 by -1
    t=fileText(.dir"csharp"n".net"v); if t\=="" then return t
  end
  return ""
::routine chance                              /* T flags text, D what JsonDocument says, S what JsonSerializer says */
  use arg text
  n=0; bad=0; last=""; lines=text~makeArray; k=1
  do while k<=lines~items
    l=lines[k]; k=k+1
    if l~left(1)\=="T" then iterate
    parse var l 2 commas 3 comments 4 . 5 t; d=lines[k]; k=k+1
    do while k<=lines~items; if lines[k]~left(3)==" S " then leave; d=d"0A"x||lines[k]; k=k+1; end
    t=t~changeStr("¬","0D"x)~changeStr("¶","0A"x); j=.CilJson~read(t,commas+comments,64); n=n+1
    if j~fault=="" then do
      kind=word("Object . Array . . String Number True False Null",j~tokens[1]); c=0
      if kind=="Object" then do; i=1; do while i<j~tokens[4]-1; c=c+1; i=j~tokens[4*i+8]; end; end
      good=(("D" kind c)==d~subword(1,3)) | d~pos("could not be serialized")>0      /* the second part: half of a pair, which the scanner lets through as .NET does */
    end
    else do
      p=.CilJson~lineOf(t,j~at); got=" D JsonReaderException|"j~fault "LineNumber:" p[1] "| BytePositionInLine:" p[2]".||"p[1]"|"p[2]
      good=(got~changeStr("0D"x,"")==d~changeStr("0D"x,""))
    end
    if \good then do; bad=bad+1; last=t; end
  end
  call ok "the scanner alone:" n "texts made by chance," bad "wrong, the last" last, n=800 & bad=0
::routine letters                             /* json_letters.netN: for each encoder the code units that stay as they are */
  use arg as
  bad=0; n=0
  do l over fileText(.dir"json_letters.net"as)~makeArray
    parse var l name ranges; mode=wordpos(name,"default relaxed all")-1; free=.set~new
    do r over ranges~makeArray(" "); if r=="" then iterate; parse var r a "-" b; do u=a~x2d to b~x2d; free~put(u); end; end
    do u=1 to 65535
      if u>=55296 & u<57344 then iterate
      if u>1023 then if u//7\=3 & .CilUnicode~category(u,as)\=15 then iterate      /* every seventh, and all of the category Format */
      c=.CilLetters~narrow(u~d2c(2)); n=n+1
      if (.CilJson~quote(c,mode,as)=='"'c'"')\=free~hasIndex(u) then bad=bad+1
    end
  end
  call ok "JavaScriptEncoder on .NET" as":" n "characters," bad "wrong", n>20000 & bad=0
::routine case
  use arg output,why,n,as=8
  r=.DotNetMachines~runProgram(fileText(.dir"csharp145.dll"),.array~of(n),"",200000000,"",as)
  text=""; if r["fault"]\==.nil then text=r["fault"]~message
  got=r["output"]~changeStr("0A"x,"")
  call ok "csharp145 case" n":" got "|" text, got=="begin,"output & text==why
::routine ok
  use arg what,right
  if right then do; .local~passed=.passed+1; return; end
  .local~failed=.failed+1; say "FAILED" what
::routine fileText
  use arg name
  s=.stream~new(name); if s~open("read")\="READY:" then return ""
  t=s~charin(1,s~chars); s~close
  return t
::requires "DotNetMachines.cls"
::requires "CilJson.cls"
::requires "CilUnicode.cls"
::requires "CilLetters.cls"
