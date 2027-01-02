/* test_formats.rex FILE... - the formats of numbers against what .NET wrote (tests/witness/formats.cs) (dev26).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
 * A line: kind and bytes, the number (a float as its bits), the format and the text in hexadecimal. */
parse arg files
if files="" then do; here=.context~package~name; here=here~left(here~lastPos("/")); files=here"formats.net8" here"formats.net11"; end
n=0; bad=0
do file over files~makeArray(" ")
  eleven=(file~pos("11")>0)
  s=.stream~new(file); if s~open("read")\="READY:" then do; say "BROKEN: cannot read" file; exit 2; end
  do line over s~arrayin
    parse var line kind +1 bytes value format want .
    format=format~x2c; n=n+1; bits=""; plain=value
    if kind=="F" then do; bits=value; plain=cilFloatText(value,bytes); end
    t=.CilFormat~text(kind,plain,bytes,bits,format,"",8+3*eleven)
    if t=="HEXFLOAT" then if eleven then t=.CilFormat~hexadecimal(bits,bytes,format); else t="INVALID"
    if t~c2x==want then iterate
    bad=bad+1; if bad<=40 then say "FAILED" kind||bytes plain "["format"] .NET ["want~x2c"] here ["t"]"
  end
  s~close
end
say n "numbers in random formats," bad "differ"
exit bad>0
::requires "CilFormat.cls"
