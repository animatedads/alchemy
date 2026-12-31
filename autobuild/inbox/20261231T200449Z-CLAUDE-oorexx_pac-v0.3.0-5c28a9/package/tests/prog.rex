/* prog.rex - random programs, compared with Node: what they alert, and that  */
/* a second call gives the same, so nothing is left from the first            */
parse source . . me
s = .stream~new(me~left(me~lastPos("/"))"data/progs.dat"); s~open("read"); all = s~charIn(1, s~chars); s~close
same = 0; wrong = 0; refused = 0; other = 0
do one over all~makeArray("02"x)
  parse var one source "01"x want "01"x threw
  r = .PacTry~run(source, "u", "h")
  if r[1] then do
    first = r[3]~alerts~toString("L", "03"x)
    r[3]~findProxy("u", "h")
    ok = (threw == "")
    if ok then ok = (first == want)
    if ok then ok = (r[3]~alerts~toString("L", "03"x) == want)
    if ok then same += 1
    else do
      wrong += 1
      if wrong <= 2 then do
        say "  WRONG PROGRAM:"; say source
        say "  Node:   " want~translate(" ", "03"x) threw; say "  pac.cls:" first~translate(" ", "03"x)
      end
    end
  end
  else if \r[2]~abbrev("PAC-") then do
    other += 1; say "  OTHER" r[2]
  end
  else if r[2]~abbrev("PAC-RUN") then if threw == "" then do
    wrong += 1; say "  THREW, Node did not:" r[2]
  end
  else same += 1                                     -- both threw
  else refused += 1
end
say "PROG same" same "refused" refused "wrong" wrong "other errors" other
exit wrong + other > 0
::requires "lib.cls"
