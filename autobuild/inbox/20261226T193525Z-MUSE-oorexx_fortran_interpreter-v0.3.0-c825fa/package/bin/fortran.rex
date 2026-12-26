parse arg args
if args = "" then do
  say "usage: rexx fortran.rex FILE.f [input=TEXT]"
  exit 2
end
file = args~word(1)
inputFile = ""
do i = 2 to args~words
  w = args~word(i)
  if w~abbrev("input=") then inputFile = w~substr(7)
end
source = charin(file, 1, chars(file))
e = .FtEngine~new
if inputFile \= "" then e~input = charin(inputFile, 1, chars(inputFile))
r = e~run(source)
call charout , r["output"]
if r["outcome"] = "RETURN" then exit 0
say "REFUSE:" r["what"]
exit 1
::requires "FtEngine.cls"
