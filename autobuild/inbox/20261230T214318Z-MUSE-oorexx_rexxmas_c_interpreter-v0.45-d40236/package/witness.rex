/* Stable TSV protocol for independent compiler comparison.
   Invocation: rexx witness.rex source.c [stdin.bin]
   Paths here are whitespace-free; source/input are read as bytes. */
parse arg filename inputFile
if filename="" then do
  say "ERROR"||"09"x||"source path required"
  exit 2
end
source=readFile(filename)
input=""
if strip(inputFile)\="" then input=readFile(strip(inputFile))
e=.CEngine~new
/* v0.36: C_FLAVOUR=gnu in the environment asks for the GNU flavour. Without it nothing changes. */
flavour=value("C_FLAVOUR",,"ENVIRONMENT")
if flavour=="gnu" then e~dialect=.CDialectGnu~new
else if flavour\=="" then do
  say "ERROR"||"09"x||"unknown C_FLAVOUR"
  exit 2
end
e~input=input
signal on syntax name refused
value=e~run(source)
say "RETURN"||"09"x||value||"09"x||c2x(e~output)
exit 0
refused:
msg=condition("O")~message
line=e~lastLine
parse var msg category ":" .
if pos(":",msg)=0 then category="HOST_ERROR"
else if wordpos(left(category,3),"LEX PP")>0 then category=word(category,1)
if word(msg,1)=="PARSE" | word(msg,1)=="LEX" then do
  category=word(msg,1)
  if word(msg,2)=="line" then do
    line=word(msg,3)
    if \datatype(line,"W") then line=0
  end
end
if pos(":",category)>0 then category="HOST_ERROR"
if words(category)\=1 then category="HOST_ERROR"
say "REFUSE"||"09"x||strip(category)||"09"x||line||"09"x||c2x(e~output)||"09"x||c2x(msg)
exit 1
::routine readFile
  use strict arg name
  f=.stream~new(name)
  if f~open("READ")\="READY:" then do
    say "ERROR"||"09"x||"cannot open input"
    exit 2
  end
  n=f~chars
  data=""
  if n>0 then data=f~charin(1,n)
  f~close
  return data
::requires "src/CInterpreter.cls"
::requires "src/CDialectGnu.cls"
