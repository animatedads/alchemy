/* selectors.rex -- every selector and function that is promised is there.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
e = .OcEngine~new; n = 0; bad = 0
do c over .OcParse~foundation~makeArray(" ")
  do k over .array~of("I", "C")
    do s over e~nativeList(c, k == "C")
      n = n + 1; if k == "C" then if e~hasMethod("UNITS_"c) then iterate; if k == "I" then if e~hasMethod("SLOTS_"c) then if e~sendWith("SLOTS_"c, .array~new)~pos(slot(s)"=") > 0 then iterate   /* these need no method of their own */
      if \e~hasMethod("X"k"_"c"_"s~changeStr(":", "_")) then do; bad = bad + 1; say "promised and missing:" c k s; end
    end
  end
end
do f over .OcMore~moreNames~makeArray(" ")
  n = n + 1; if \.OcMore~new~hasMethod("f_"f) then do; bad = bad + 1; say "promised and missing:" f; end
end
do f over .OcEvery~everyNames~makeArray(" ")
  n = n + 1; if \e~hasMethod("e_"f) then do; bad = bad + 1; say "promised and missing:" f; end
end
do f over .OcMirror~mirrorNames~makeArray(" ")
  n = n + 1; if \e~hasMethod("m_"f) then do; bad = bad + 1; say "promised and missing:" f; end
end
do f over .OcLib~libMore~makeArray(" ")
  n = n + 1; if \e~hasMethod("l_"f) then do; bad = bad + 1; say "promised and missing:" f; end
end
do f over (.OcLib~libNames .OcReal~builtins)~makeArray(" ")
  n = n + 1; if \e~cFunction(f) then do; bad = bad + 1; say "not known as a function:" f; end
end
say (n - bad) "of" n "selectors and functions are there"
exit bad > 0
slot: procedure                 /* setGivenName: is of givenName */
  parse arg s; if s~left(3) == "set" & s~right(1) == ":" then return s~substr(4, 1)~lower || s~substr(5)~strip("T", ":"); return s
::requires "OcEngine.cls"
