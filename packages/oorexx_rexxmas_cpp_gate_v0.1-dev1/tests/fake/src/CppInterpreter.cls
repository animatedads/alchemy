/* a stand-in for the tests: prints 7, and refuses a program with a 9 in it */
::class CppEngine public
::attribute output
::attribute stepLimit
::method run
  use arg p
  if p~pos("<<9")>0 then raise syntax 93.900 additional("C++ parse error line 1: expected ;")
  self~output="7"
  return 0
::method recordSession
  use arg p
  r=.directory~new; r["status"]="finished"; r["output"]="7"; r["sentence"]=""
  if p~pos("<<9")>0 then do; r["status"]="refused"; r["sentence"]="C++ parse error line 1: expected ;"; r["output"]=""; end
  return r
