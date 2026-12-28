parse arg args
if args = "" then do
  say "usage: rexx fortran.rex FILE.f [input=TEXT] [library=stats]"
  exit 2
end
file = args~word(1)
inputFile = ""
library = ""
do i = 2 to args~words
  w = args~word(i)
  if w~abbrev("input=") then inputFile = w~substr(7)
  if w~abbrev("library=") then library = w~substr(9)~translate
end
source = charin(file, 1, chars(file))
e = .FtEngine~new
/* external libraries are the host's act: named here, never
   reachable from the Fortran program alone */
if library = "STATS" then .FtStatsLib~register(e)
else if library \= "" then do
  say "unknown library:" library
  exit 2
end
if inputFile \= "" then e~input = charin(inputFile, 1, chars(inputFile))
r = e~run(source)
call charout , r["output"]
if r["outcome"] = "RETURN" then exit 0
say "REFUSE:" r["what"]
exit 1
::requires "FtEngine.cls"
::requires "libraries/FtStatsLib.cls"
