/* test_library.rex - classes of the base library that programs of C# 14 use (dev33): immutable and frozen collections, channels, PeriodicTimer,
 * Version, ObservableCollection, Uri, arrays and lists as IList, halves of surrogate pairs, hash codes, the text of every exception.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * The .expected files are what .NET 10.0.16 printed; csharp122.net11 and csharp126.net11 what 11.0.1 printed where it differs.
 */
.local~passed=0; .local~failed=0
here=.context~package~name; here=here~left(here~lastPos("/"))
.local~dir=here"assemblies/"
do one over .array~of("121 immutable and frozen collections, ObservableCollection, BitArray","122 channels, PeriodicTimer, Version, INotifyPropertyChanged, Random.Shared","123 Uri of http and https",,
  "124 surrogates, hash codes, IList, GetInvocationList","126 the texts of 73 classes of exceptions")
  parse var one n what
  do as=10 to 11
    want=fileText(.dir"csharp"n".expected"); if as=11 then if fileText(.dir"csharp"n".net11")\=="" then want=fileText(.dir"csharp"n".net11")
    r=.DotNetMachines~runProgram(fileText(.dir"csharp"n".dll"),.array~new,"",20000000,"",as)
    call ok "csharp"n".dll on .NET" as":" what, r["status"]=="RETURNED" & r["output"]==want
  end
end
do as=8 to 9                                    /* the same as csharp126 for the older ones (dev34): null for a text is another matter on .NET 8 */
  ext=word(".expected .net9",as-7)
  r=.DotNetMachines~runProgram(fileText(.dir"csharp132.dll"),.array~new,"",20000000,"",as)
  call ok "csharp132.dll on .NET" as": the texts of 73 classes of exceptions", r["status"]=="RETURNED" & r["output"]==fileText(.dir"csharp132"ext)
end
/* csharp125: what is refused, and what the host says.  The output before the end, and the text of the refusal. */
call case "30TrueFalse,","the order of a frozen set with 30 elements","0"
call case "9,","the order of a frozen dictionary with 30 elements","1"
call case "","a channel with the capacity 0","2"
call case "http://x.org/a","","3","http://X.org:80/a"
call case "",'the address "http://x.org/%20": a character that .NET writes in another way',"3","http://x.org/%20"
call case "",'the address "http://x.org/a/../b": a dot segment in its path',"3","http://x.org/a/../b"
call case "",'the address "mailto:a@b": a scheme that is not http or https',"3","mailto:a@b"
call case "",'the address "http://u@x.org": a user name, IPv6 or a percent sign before the path',"3","http://u@x.org"
call case "",'the address "http://127.1/": its host, a number',"3","http://127.1/"
call case "",'the address "/a": one that begins with a slash, which .NET on Linux takes for a file',"3","/a"
call case "","UriKind.Relative","4"
call case "","the method System.Collections.IList::set_Item(int32,object) of another assembly","6"
call case "","string.GetHashCode(StringComparison.CurrentCulture)","7"
call case "10.0.16,10,True,True","","8"
variables=.directory~new; variables["A"]="1"; variables["Path"]="/bin"
call case "null,null","","5","A"                                /* the host names none: none is set */
call case "1,null","","5","A",variables,"linux"
call case "null,null","","5","path",variables,"linux"
call case "/bin,1","","5","path",variables,"windows"
say .passed "passed," .failed "failed"
exit .failed>0
::routine case
  use arg output,why,n,given="",variables=.nil,system="linux"
  r=.DotNetMachines~runProgram(fileText(.dir"csharp125.dll"),.array~of(n,given),"",20000000,"",10,.nil,.nil,.nil,system,.nil,variables)
  text=""; if r["fault"]\==.nil then text=r["fault"]~message
  got=r["output"]~changeStr("0D"x,"")~changeStr("0A"x,"")
  call ok "csharp125 case" n given "("system"):" got "|" text, got=="begin,"output & text==why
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
::options digits 30
