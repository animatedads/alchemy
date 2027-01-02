/* test_regex.rex - regular expressions, and letters beyond ASCII (dev36).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * csharp136.expected and csharp137.expected are what .NET 8.0.34, 9.0.23, 10.0.16 and 11.0.1 printed.  csharp138 makes patterns by chance:
 * .net8 is what 8, 9 and 10 printed, .net11 what 11 printed; the matcher answers all 250 of each here without the chip, and 10 on it.
 * balance.net11: patterns of balancing groups, made by chance with balance.cs, from .NET 11.0.1.
 */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
.local~dir=here"assemblies/"
do one over .array~of("136 8 Regex, Match, Group, Capture, Replace, Split, Escape, the texts of wrong patterns","136 11 the same","137 10 letters, digits, categories, IgnoreCase, ToUpper and ToLower beyond ASCII")
  parse var one n as what
  r=.DotNetMachines~runProgram(fileText(.dir"csharp"n".dll"),.array~new,"",200000000,"",as)
  call ok "csharp"n".dll on .NET" as":" what, r["status"]=="RETURNED" & r["output"]==fileText(.dir"csharp"n".expected")
end
do as over .array~of(8,11)
  text=fileText(.dir"csharp138.net"as); lines=text~makeArray
  r=.DotNetMachines~runProgram(fileText(.dir"csharp138.dll"),.array~of("10","3"),"",200000000,"",as)
  call ok "csharp138.dll on .NET" as": 10 patterns made by chance", r["status"]=="RETURNED" & r["output"]==lines~section(1,10)~toString("L","0A"x)"0A"x
  call chance lines,as
end
call chance fileText(.dir"balance.net11")~makeArray,11      /* balance.cs 3000 1: the first 248 and two that end with a loop; groups that take each other back */
call alike
call case "","RegexOptions.NonBacktracking","0"
call case "","the property IsCherokee of a regular expression","1"
call case "","small and capital letters of the character U+10428","2"
call case "a1b3","","3"
call case "RegexMatchTimeoutException|^(a+)+$x?b|40|00:00:00.3000000|The Regex engine has timed out while trying to match a pattern to an input string. This can occur for many reasons, including very large inputs or excessive backtracking caused by nested quantifiers, back-references and other factors.","","4"
call case "ÉРé3-1-3","","5"
call case "2027","","6"
call case "2:1False;2:1False;0:2False;0:1False;2:2False;0:3False;","","8"
call case "4:2,5:0,,False;0:3,0:0,,False;7:4,0:0,,False;0:3,2:0,,False;3:0,0:0,,False;","","9"
call case "4:2,5:0,,False;0:3,2:0,,False;7:4,10:0,,False;0:3,2:0,,False;3:0,2:0,,False;","","9",11
call case "1 OtherNotAssigned","","10"
call case "5 UppercaseLetter","","10",10
call case "a\.b\*c\ d\#a.bA","","7"
say .passed "passed," .failed "failed"
exit .failed>0
::routine chance                              /* each line: pattern, options, the text, and what .NET found */
  use arg lines,as
  n=0; bad=0; wrong=""
  do line over lines
    parse var line pat opt " '" rest; n=n+1
    q=rest~pos("' RegexParseException "); if q=0 then q=rest~lastPos("' ")
    text=rest~left(q-1); want=rest~substr(q+2); got=""
    r=.CilRegex~made(pat,opt,as)
    if r~fault\=="" then do; parse value r~fault with o "09"x t; good=(want=="RegexParseException Invalid pattern '"pat"' at offset" o"." t); end
    else do
      w=.CilLetters~wide(text~changeStr("¶","0A"x)); p=0; if r~backwards then p=w~length%2; l=-1
      do forever
        m=r~match(w,p,l); if m==.nil then leave
        if got\=="" then got=got" "
        got=got||m[1][1][1]":"m[1][1][2]"["
        do i=2 to m~items; if i>2 then got=got"|"; do k=1 to m[i]~items; if k>1 then got=got","; got=got||m[i][k][1]":"m[i][k][2]; end; end
        got=got"]"; l=m[1][1][2]; p=m[1][1][1]; if \r~backwards then p=p+l
      end
      good=(want~left(got~length+1)==got" ")
    end
    if \good then do; bad=bad+1; wrong=pat; end
  end
  call ok "the matcher alone, .NET" as":" n "patterns made by chance," bad "wrong, the last" wrong, n=250 & bad=0
::routine alike                               /* regex_alike.txt: with IgnoreCase, each code unit that matches another than itself, and which, as .NET 8 says */
  want=.stem~new; want[]=""; near=.stem~new; near[]=""; n=0; bad=0
  do l over fileText(.dir"regex_alike.txt")~makeArray; parse var l c rest; want[c]=rest; end
  do u=1 to 65535                              /* all that the table of letters brings together, from both sides */
    small=.CilUnicode~lower(u); big=.CilUnicode~upper(u); if small=u & big=u then iterate
    do c over .array~of(small,big,.CilUnicode~upper(small),.CilUnicode~lower(big)); near[c]=near[c] u; near[u]=near[u] c; end
  end
  do u=1 to 65535
    if want[u]=="" & near[u]=="" then iterate
    w=want[u]; if w=="" then w=u
    one=.CilRegex~made("\u"u~d2x(4),1,8); do c over w~makeArray(" "); if one~match(d2c(c,2),0,-1)==.nil then bad=bad+1; end      /* the letter alone as a pattern */
    n=n+1; s=.CilRegexSet~new(.true,8); s~range(u,u)
    do c over (w near[u] u)~makeArray(" "); if s~has(c)\=(wordpos(c,w)>0) then do; bad=bad+1; leave; end; end
  end
  call ok "IgnoreCase:" n "letters," bad "wrong", n=2358 & bad=0
::routine case
  use arg output,why,n,as=8
  r=.DotNetMachines~runProgram(fileText(.dir"csharp139.dll"),.array~of(n),"",200000000,"",as)
  text=""; if r["fault"]\==.nil then text=r["fault"]~message
  got=r["output"]~changeStr("0A"x,"")
  call ok "csharp139 case" n "on .NET" as":" got "|" text, got=="begin,"output & text==why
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
::requires "CilRegex.cls"
::requires "CilUnicode.cls"
::requires "CilLetters.cls"
::options digits 30
