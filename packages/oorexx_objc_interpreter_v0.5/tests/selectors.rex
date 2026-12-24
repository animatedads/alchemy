/* selectors.rex -- every selector and function that is promised is there.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-24. */
e = .OcEngine~new; n = 0; bad = 0
do c over .OcParse~foundation~makeArray(" ")
  do k over .array~of("I", "C")
    if \e~hasMethod(k"_"c) then do; say "no list" k"_"c; bad = bad + 1; iterate; end
    do s over e~nativeList(c, k == "C")
      n = n + 1
      if \e~hasMethod("X"k"_"c"_"s~changeStr(":", "_")) then do; bad = bad + 1; say "promised and missing:" c k s; end
    end
  end
end
do f over .OcMore~moreNames~makeArray(" ")
  n = n + 1; if \.OcMore~new~hasMethod("f_"f) then do; bad = bad + 1; say "promised and missing:" f; end
end
say (n - bad) "of" n "selectors and functions are there"
exit bad > 0
::requires "OcEngine.cls"
