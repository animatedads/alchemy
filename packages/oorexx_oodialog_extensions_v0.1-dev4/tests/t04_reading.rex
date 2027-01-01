/* t04_reading.rex: what an instrument shows: a number, more or less than it measures, a word.  No dialog.
   Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027. */
.local~bad = 0; .local~n = 0
r = .OodReading~new; r~places = 2; r~min = 0; r~max = 1000; r~unit = "MOhm"; r~words = .array~of("N/A", "LIM", "Not tested")
call num r, "1.5", 1.5; call num r, ">200", ">200"; call num r, " > 200 mohm", ">200"; call num r, "<0.010", "<0.01"; call num r, ">1,000", ">1000"
call num r, "n/a", "N/A"; call num r, "NA", "N/A"; call num r, "n.a.", "N/A"; call num r, "lim", "LIM"; call num r, "NOT  TESTED", "Not tested"; call num r, "", "nil"
call no r, "over", "is not a reading: a number, or N/A, LIM, Not tested."; call no r, ">", "is not a number"; call no r, ">>5", "is not a number"; call no r, ">=5", "is not a number"
call no r, ">1,5", "write 1.5 if that is meant"; call no r, ">1001", "has to be 1000.00 MOhm or less"; call no r, "> N/A", "is not a number"
call is "readings written", r~show(">200") "|" r~show("N/A") "|" r~show(.5) "|" r~show("<0.01"), ">200 MOhm | N/A | 0.50 MOhm | <0.01 MOhm"
call is "their parts", r~number(">200") r~mark(">200") r~number(7) "["r~mark(7)"]" (r~number("N/A") == .nil) "["r~mark("N/A")"]", "200 > 7 [] 1 []"
call is "turned", r~turn(">200", 1) r~turn("N/A", -1) r~turn(.nil, 1) r~turn(5, 1), ">200 N/A 0 6"
call is "a program's", r~settle(">200.0") r~settle("LIM") r~settle("2.50"), ">200 LIM 2.5"
call refuse "no reading", r, "lots"; call refuse "nor this", r, ">>5"; call refuse "nor that", r, "5>"
call meet 5, 1, .nil, 1;       call meet 5, 6, .nil, 0;      call meet 5, .nil, 5, 1;      call meet 5, 1, 4, 0
call meet ">200", 1, .nil, 1;  call meet ">200", 200, .nil, 1; call meet ">200", 300, .nil, "nil"; call meet ">200", .nil, 200, 0; call meet ">200", .nil, 500, "nil"; call meet ">200", 1, 100, 0
call meet "<0.01", .nil, .05, 1; call meet "<0.01", .nil, .005, "nil"; call meet "<0.01", .01, .nil, 0; call meet "<0.01", .005, .nil, "nil"; call meet "<0.01", 1, .05, 0
call meet "N/A", 1, .nil, "nil"; call meet .nil, 1, .nil, "nil"
r~beyond = ">"; call no r, "<5", "has to be a number without < before it"; call num r, ">5", ">5"
r~words = .array~new; call no r, "N/A", "is not a number"
say .n "checks," .bad "failed"
exit .bad > 0
::routine num                             -- read, and there and back
  use arg m, text, want
  got = m~read(text)
  if got == .nil then got = "nil"
  else call is "'"text"' there and back", m~read(m~show(got)), got
  call is "'"text"'", got m~problem(text), want
::routine no
  use arg m, text, want
  p = m~problem(text)
  call is "'"text"' refused", (m~read(text) == .nil) (p~pos(want) > 0), "1 1"
  if p~pos(want) = 0 then say "  " p
::routine refuse
  use arg what, m, v
  signal on syntax name refused
  m~settle(v)
  call is what, "taken", "refused"
  return
refused:
  call is what, "refused", "refused"
::routine meet
  use arg v, low, high, want
  got = .OodReading~new~meets(v, low, high)
  if got == .nil then got = "nil"
  call is "meets" v low high, got, want
::routine is
  use arg what, got, want
  .local~n = .n + 1
  if got~strip == want~string then return
  .local~bad = .bad + 1
  say "FAILED" what": got ["got"], want ["want"]"
::requires "OodEntryModel.cls"
