/* test_math.rex [file] - CilMath.cls against tests/math.txt.
 * math.txt was not made by this package: mpmath 1.3.0 (arbitrary precision; tests/witness/math_reference.py) worked out
 * each function with 700 bits, and the result was rounded once to the nearest float.  So this compares two
 * implementations that share no code.
 * math_laid.net8 and math_laid.net10 are the special cases (a NaN, an infinity or a zero in or out, and the others of
 * the list in tests/witness/real_dotnet.rex) as the .NET runtimes gave them: 8.0.34 and 9.0.23 the first,
 * 10.0.16 and 11.0.1 the second.
 * test_math.rex file [runtime [slack]]: slack makes the error look 10**slack times larger, so more digits are needed often.
 * Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
 */
parse arg file runtime slack .
here=.context~package~name; here=here~left(here~lastPos("/"))
if file="" then file=here"math.txt"
if runtime="" then runtime=8
if slack="" then slack=0
s=.stream~new(file~strip)
if s~open("read")\="READY:" then do; say "BROKEN: cannot read" file; exit 2; end
n=0; bad=0; per=.directory~new; t0=time("E")
do l over s~arrayin
  if l="" | l~left(1)=="#" then iterate
  parse var l name "|" bytes "|" a "|" b "|" want
  if b=="-" then b=.nil; else b=b~x2d
  got=.CilMath~evaluate(name,a~x2d,b,bytes,runtime,slack)
  n=n+1
  if \per~hasIndex(name) then per[name]=0
  per[name]=per[name]+1
  if got\==want~x2d then do
    bad=bad+1
    if bad<=25 then say "FAILED:" l "gives" got~d2x(2*bytes)
  end
end
s~close
t=""
do name over per~allIndexes~sort; t=t name per[name]; end
say "math" file~substr(file~lastPos("/")+1)~strip "as .NET" runtime":" n-bad "pass," bad "fail;" .CilMath~retries "time(s) more digits were needed;" format(time("E")-t0,,1) "s;"t
exit bad>0
::requires "CilMath.cls"
::options digits 45
