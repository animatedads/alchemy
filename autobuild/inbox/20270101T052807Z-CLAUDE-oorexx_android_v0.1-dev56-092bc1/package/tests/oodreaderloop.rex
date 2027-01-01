/* oodreaderloop.rex: a dialog from a resource file is opened many times over, each in a new
   program: whether its reader is there must not depend on time (it did in 0.1-dev55).
   usage: rexx oodreaderloop.rex HOSTTEST LIBS FILES [TIMES]
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
parse arg host libs files times .
if times == "" then times = 40
good = 0
do i = 1 to times
  lines = .array~new
  address system "cd" files "&& OOD_RENDERER=native ANDROIDFAKE=1 LD_LIBRARY_PATH="libs "timeout 40" host files "oodrescheck.rex 2>&1" with output using (lines)
  do line over lines
    if line~pos("OODRESCHECK 5 passed, 0 failed") > 0 then good = good + 1
  end
end
say "OODREADERLOOP" good "of" times
return (good \== times)
