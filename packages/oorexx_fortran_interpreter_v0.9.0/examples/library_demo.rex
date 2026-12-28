/* Register the STATS external library and run examples/stats.f.
   Run from the package root:
     rexx examples/library_demo.rex
   Architecture: Tom Dyer. Muse (Muse Spark 1.3). */
parse source . . me
root = me~left(me~lastPos("/examples/"))
source = charin(root"/examples/stats.f", 1, chars(root"/examples/stats.f"))
e = .FtEngine~new
.FtStatsLib~register(e)
r = e~run(source)
call charout , r["output"]
if r["outcome"] \= "RETURN" then do
  say "REFUSE:" r["what"]
  exit 1
end
exit 0
::requires "FtEngine.cls"
::requires "libraries/FtStatsLib.cls"
