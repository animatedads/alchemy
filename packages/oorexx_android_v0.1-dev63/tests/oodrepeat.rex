/* oodrepeat.rex: one check run many times over, each time in a new program: for what depends
   on threads.  Once is no proof (0.1-dev55 was published on five good runs; it failed one in six).
   usage: rexx oodrepeat.rex HOSTTEST LIBS FILES CHECK [TIMES]       (CHECK without .rex)
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
parse arg host libs files check times .
if times == "" then times = 40
good = 0
do i = 1 to times
  lines = .array~new
  address system "cd" files "&& OOD_RENDERER=native ANDROIDFAKE=1 LD_LIBRARY_PATH="libs "timeout 40" host files check".rex 2>&1" with output using (lines)
  ok = .false
  do line over lines
    if line~pos("OUT|"check~upper" ") > 0 & line~pos(", 0 failed") > 0 then ok = .true
  end
  if ok then good = good + 1
end
say "OODREPEAT" check good "of" times
return (good \== times)
