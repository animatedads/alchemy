/* t02_entry.rex: what a number box and a date field make of what people type.  No dialog.
   Copyright (c) 2026-2027 Tom Dyer, Rasen Falcon, Alchemy project.  CPL v1.0.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 January 2027. */
numeric digits 20
.local~bad = 0; .local~n = 0
m = .OodNumber~new; m~places = 2; m~min = -100; m~max = 50000
call num m, "12", 12;            call num m, " 12.5 ", 12.5;       call num m, "-3.25", -3.25;    call num m, "+7", 7
call num m, ".5", 0.5;           call num m, "5.", 5;              call num m, "007", 7;          call num m, "1,234.50", 1234.5
call num m, "1 234", 1234;       call num m, "12,345", 12345;      call num m, "- 4", -4;         call num m, "3.10", 3.1
call num m, "0", 0;              call num m, "-0", 0;              call num m, "2.500", 2.5;      call num m, "", "nil"
call no m, "1,5", "cannot be read for certain: write 1.5 if that is meant"
call no m, "1,23", "1.23 if that is meant";  call no m, "1,2345", "cannot be read";  call no m, "1,234,56", "is not a number"
call no m, "abc", "is not a number";  call no m, "1e3", "is not a number"; call no m, "12x", "is not a number"; call no m, "1.2.3", "is not a number"
call no m, "-", "is not a number"; call no m, ".", "is not a number"; call no m, "--5", "is not a number"; call no m, "1,234 567", "is not a number"
call no m, "3.141", "can have 2 decimal places"; call no m, "-100.01", "has to be -100.00 or more"; call no m, "50000.01", "has to be 50000.00 or less"
call no m, "12345678901234567890", "is too long"
call is "named in the message", m~problem("x", "Price"), "Price is not a number."
call is "written", m~show(3) m~show(-0.5) m~show(1234.5), "3.00 -0.50 1234.50"
w = .OodNumber~new; w~min = 1
call no w, "2.5", "has to be a whole number"; call num w, "2.0", 2; call is "whole", w~show(1e6), 1000000
e = .OodNumber~new; e~places = 2; e~decimal = ","; e~group = "."; e~unit = "EUR"
call is "a comma and a unit", e~show(1234567.5) "|" e~show(-999), "1.234.567,50 EUR | -999,00 EUR"
call num e, "1.234,5", 1234.5; call num e, "3,5 eur", 3.5; call num e, "3,5EUR", 3.5; call no e, "1.5", "write 1,5 if that is meant"
call is "turned", m~turn(.nil, 1) m~turn(4.5, 1) m~turn(49999.5, 1) m~turn(-99.5, -10) w~turn(.nil, 1), "0 5.5 50000 -100 1"
m~step = 0.1; v = 0; do 10; v = m~turn(v, 1); end; call is "ten tenths are one", v, 1
call refuse "a program's word is no number", m, "ten"
call random 1, 2, 99
do i = 1 to 2000
  x = (random(0, 99999) - 50000) / 100 * random(1, 9)
  if x < -100 | x > 50000 then iterate
  do k over .array~of(m, e)
    if k~read(k~show(x)) \= x then do; call is "there and back" x, k~read(k~show(x)), x; leave i; end
  end
end
call is "numbers there and back", i, 2001

d = .OodDay~new; d~today = "2027-01-01"
do t over .array~of("2027-01-31", "31/1/2027", "31/01/27", "31.1.2027", "31-1-2027", "31 Jan 2027", "31 january 27", "Jan 31 2027", "31st Jan, 2027", "31/1", "31 jan", "2027/1/31", "2027 Jan 31", "+30", " 31 Jan. 2027 ")
  call day d, t, "2027-01-31"
end
call day d, "today", "2027-01-01"; call day d, "Tomorrow", "2027-01-02"; call day d, "yesterday", "2026-12-31"; call day d, "-1", "2026-12-31"; call day d, "", "nil"
call day d, "29/2/2028", "2028-02-29"; call day d, "29 feb 2000", "2000-02-29"; call day d, "1/1/76", "2076-01-01"; call day d, "1/1/78", "1978-01-01"; call day d, "3 sept 2027", "2027-09-03"
call no d, "29/2/2027", "is no day: February 2027 has 28 days"; call no d, "29/2/1900", "February 1900 has 28"; call no d, "31/2/2027", "has 28 days"; call no d, "31/4/2027", "April 2027 has 30"
call no d, "1/13/2027", "has no month 13"; call no d, "0/1/2027", "is no day"; call no d, "1/0/2027", "has no month 0"
do t over .array~of("soon", "31", "31 ja 2027", "1/2/3/4", "jan feb 2027", "31/1/027", "12345", "2027", "+x", "1/2/20277", "1 1.5 2027", "2027-01", "31 Jan 0027")
  call no d, t, "is not a date I can read. Write it as 31 Jan 2027."
end
d~order = "MDY"; call day d, "1/31/2027", "2027-01-31"; call day d, "31 Jan 2027", "2027-01-31"; call no d, "31/1/2027", "has no month 31"
d~style = "NUMBERS"; call is "written in the order", d~show("2027-01-31"), "01/31/2027"; d~order = "DMY"; call is "and", d~show("2027-01-31"), "31/01/2027"; d~style = "ISO"; call is "iso", d~show("2027-01-31"), "2027-01-31"
d~style = "TEXT"; d~min = "2027-01-01"; d~max = "2027-12-31"
call no d, "31/12/2026", "has to be 1 Jan 2027 or later"; call no d, "1/1/28", "has to be 31 Dec 2027 or earlier"
call is "turned", d~turn(.nil, 1) d~turn("2027-02-28", 1) d~turn("2027-01-31", 10) d~turn("2027-03-31", -10) d~turn("2027-01-01", -1) d~turn("2027-12-15", 10), "2027-01-01 2027-03-01 2027-02-28 2027-02-28 2027-01-01 2027-12-31"
call refuse "a program's day that is none", d, "2027-02-30"; call refuse "nor this", d, "31 Jan 2027"
d~min = .nil; d~max = .nil
b = date("B", "19791230", "S")
do i = b to b + 36600                     -- a hundred years, each day, three ways
  iso = date("I", i, "B")
  do s over .array~of("TEXT", "ISO", "NUMBERS")
    d~style = s
    if d~read(d~show(iso)) \== iso then do; call is "there and back" iso s, d~read(d~show(iso)), iso; leave i; end
  end
end
call is "every day of a hundred years, there and back", i, b + 36601
say .n "checks," .bad "failed"
exit .bad > 0
num: procedure
  use arg m, text, want
  got = m~read(text); if got == .nil then got = "nil"
  call is "'"text"'", got m~problem(text), want
  return
day: procedure
  use arg m, text, want
  got = m~read(text); if got == .nil then got = "nil"
  call is "'"text"'", got m~problem(text), want
  return
no: procedure
  use arg m, text, want
  call is "'"text"' refused", (m~read(text) == .nil) (m~problem(text)~pos(want) > 0) m~problem(text), 1 1 m~problem(text)
  return
refuse: procedure
  use arg what, m, v
  signal on syntax name refused
  m~settle(v)
  call is what, "taken", "refused"
  return
refused:
  call is what, "refused", "refused"
  return
is: procedure
  use arg what, got, want
  .local~n = .n + 1
  if got~strip == want~string then return
  .local~bad = .bad + 1
  say "FAILED" what": got ["got"], want ["want"]"
  return
::requires "OodEntryModel.cls"
