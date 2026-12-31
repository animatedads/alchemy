/* test_3270.rex - a 3270 at the platform.  The other end is the Terminal Machine's TN3270 client (ChatGPT) over a real socket.
   Checked by hand with x3270 and s3270 4.1 too: models 2, 4 and 5, 3278 and 3279.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
.local~checks = 0; .local~bad = 0
here = filespec("location", .context~package~name); root = SysTempFileName("/tmp/as400-test-??????"); s = .As400System~new(root); j = s~newJob("H", "QSECOFR"); ignore = s~attach(j, here"../examples/DISPLAY"); n = s~network; .local~s = s
do port = 23351 to 23390; n~server = .As400TelnetServer~new(s, .Doorman~new, port); if j~do("STRTCPSVR")~ok then leave; end; .local~srv = n~server
say "sign on, and the keys of IBM's table"
t = .Terminal3270~new(port, "IBM-3279-2-E"); t~pump; call has t, "Sign On", "the sign on screen"; call check "three things are typed, the password is hidden", t~field(2)~nonDisplay & \t~field(1)~nonDisplay
t~type(1, "QSECOFR"); t~type(2, "SESAME"); t~press("7D"); call has t, "AlchemyOS4 Main Menu", "signed on"
t~press("F3"); call has t, "AlchemyOS4 Main Menu", "PF3 is Clear and no F3: the screen again"; t~press("6D"); call has t, "AlchemyOS4 Main Menu", "the CLEAR key: the same"
t~press("F2"); call has t, "Display Keyboard Map", "PF2: the keys"; call has t, "PA1, then PF1 to PF12", "  how F1 to F12 are reached"; t~press("7D"); call has t, "Main Menu", "  and back"
t~press("F9"); call has t, "That key does nothing here.", "PF9 has no function"; t~type(1, "WRKLIB"); t~press("7D"); call check "Enter is Reset while a message stands there", t~text~pos("nothing here") = 0 & t~text~pos("Main Menu") > 0, t~text
call check "  what was typed is still there", t~text~pos("===> WRKLIB") > 0, t~text; t~press("7D"); call has t, "Work with Libraries", "  and the next Enter sends it"
t~press("F9"); t~press("F8"); call has t, "nothing here", "another key does not take the message away"; t~press("7A"); call check "PF10, Error Reset, does", t~text~pos("nothing here") = 0, t~text
t~press("6C"); t~press("7C"); call has t, "Main Menu", "PA1 and PF12: F12"; t~type(1, "WRKLIB"); t~press("7D"); t~press("6E"); t~press("F4"); call has t, "Main Menu", "PA2 and PF4: F16"; t~type(1, "WRKLIB"); t~press("7D"); t~press("C4"); call has t, "Main Menu", "PF16 alone: F16"
say "Print and System Request"
t~press("F4"); call has t, "The screen is spooled file 1.", "PF4 prints"; t~press("7D"); f = s~library("QGPL")~find("QPRINT", "*OUTQ")~files; call check "  what stands there", f~items = 1 & f[1]~lines~toString~pos("AlchemyOS4 Main Menu") > 0
t~press("7B"); call has t, "System Request", "PF11"; t~type(1, "3"); t~press("7D"); call has t, "Job", "  option 3"; t~press("7D"); call has t, "Main Menu", "  and back"
say "a program: attributes and numbers"
t~command("CHGCURLIB DISPLAY"); t~command("CALL ATTP"); call has t, "What a display does", "the program's screen"
call check "RI, UL", t~light(4) == "F2" & t~light(5) == "F4", t~light(4) t~light(5); call check "CS becomes an underscore (page 246)", t~light(6) == "F4", t~light(6); call check "BL is red on a 3279 and does not blink", t~light(7) == "" & t~colour(7) == "F2", t~light(7) t~colour(7)
call check "the colours", t~colour(9) t~colour(10) t~colour(11) t~colour(12) t~colour(13) == "F2 F5 F6 F3 F1", t~colour(9) t~colour(10) t~colour(11) t~colour(12) t~colour(13)
call check "a number: the numeric lock is asked for", t~field(1)~numeric; t~type(1, "-1234"); t~press("7D"); call has t, "1234-", "the sign in the first place"
t~type(1, "12-"); t~press("7D"); call has t, "12-", "  or behind"; t~type(1, "  77"); t~press("7D"); call has t, "  77 ", "blanks before a number: there is no Field Exit"
t~type(2, "secret"); t~press("7D"); call check "a hidden field stays hidden", t~text~pos("secret") = 0; t~press("F4"); t~press("7D"); call check "  on paper too", f[2]~lines~toString~pos("secret") = 0 & f[2]~lines~toString~pos("What a display") > 0
t~press("6C"); t~press("F3"); call has t, "Main Menu", "PA1 and PF3: the program ends"
say "another table of keys"
t~command("DSPKBDMAP"); call has t, "Roll Down (page up)                PF7", "DSPKBDMAP"; t~press("7D"); t~command("CHGKBDMAP PF3(*F3) PF9(*F9)"); call has t, "2 keys are changed", "CHGKBDMAP"; t~command("CHGKBDMAP PF3(*FOO)"); call has t, "CPD0084", "a function that there is not"
call check "CPF8701 where there is no 3270", j~do("DSPKBDMAP")~message~id == "CPF8701"; t~press("6C"); t~press("7C"); t~press("F3"); call has t, "Sign On", "now PF3 is F3, and that signs off"
say "what is no answer"
t~record("7DC1C1115D7FC1"x); call check "input for a field that is not there: that terminal goes", t~gone; t = .Terminal3270~new(port, "IBM-3278-2"); t~pump; call has t, "Sign On", "a 3278 without -E"; t~record("7D"x || "4040"x || "11"x); call check "half an order", t~gone
t = .Terminal3270~new(port, "IBM-3101"); t~pump; call check "what is neither 5250 nor 3270 is refused by name", t~gone & t~text~pos("Sign On") = 0
say "models, without a wire"
a = "0440"x || "04110008"x || "110101"x || "22"x || "C1"x || "20"x || "110A05"x || "28"x || "C2"x || "20"x || "110B05"x || "30"x || "C3"x || "20"x
d = .As400Display3270~new("IBM-3278-2-E"); b = d~screen(a); call check "a 3278: BL blinks, no colours", b~pos("41F1"x) > 0 & b~pos("42"x) = 0 & b~left(1) == "F5"x, b~c2x
d = .As400Display3270~new("IBM-3278-2"); b = d~screen(a); call check "without -E only what every 3270 has", b~pos("29"x) = 0 & b~pos("1D"x) > 0, b~c2x
d = .As400Display3270~new("IBM-3278-4-E"); b = d~screen(a); call check "a Model 4 shows 43 rows, and messages in the last", b~left(1) == "7E"x & d~messageRow = 43 & d~complain("C1"x)~pos(.Address3270~encode(3360)) > 0
do x over .array~of("IBM-3277-2", "IBM-3279-5-E", "IBM-DYNAMIC"); call check "  " x, .As400Display3270~knows(x); end; do x over .array~of("IBM-3179-2", "IBM-5250-11", "IBM-3477-FC", "IBM-5292-2"); call check "  no 3270:" x, \.As400Display3270~knows(x); end
s~powerDown; address system "rm -rf '"root"'"
say; say .checks "checks," .bad "failed"; exit .bad > 0
has: procedure; call check arg(3), arg(1)~text~pos(arg(2)) > 0, arg(1)~text; return
check: procedure
  .local~checks = .checks + 1; if arg(2) then return
  .local~bad = .bad + 1; say "FAILED" arg(1); if arg(3, "E") then say "       got:" arg(3)~left(2500)~strip
  return
::requires "As400Telnet.cls"
::requires "TN3270Wire.cls"
::requires "CodePage3270.cls"
::class Doorman
::method check
  return arg(2) == "SESAME"
::class Terminal3270
::attribute gone
::method init
  expose socket wire
  use strict arg port, type
  socket = .Socket~new; ignore = socket~connect(.InetAddress~new("127.0.0.1", port)); wire = .TN3270Wire~new(.nil, .TN3270TelnetProfile~new(type)); self~gone = .false
::method pump
  expose socket wire
  idle = 0; do while idle < 3 & \self~gone
    did = .As400Server~turn(.array~of(.srv), 0.01); if socket~select(.array~of(socket), .array~new, .array~new, 0.02) < 1 then do; idle += did = 0; iterate; end
    idle = 0; b = socket~recv(4096); if b == .nil | b == "" then do; self~gone = .true; return; end
    do r over wire~feed(b); if \r~ok then say "FAILED the client refused:" r~code r~detail; end; o = wire~drainOutbound; if o \== "" then ignore = socket~send(o)
  end
::method record
  expose socket wire
  ignore = socket~send(wire~frameInput(arg(1))); self~pump
::method text
  expose wire
  return wire~model~text(wire~stream~codepage)
::method field
  expose wire
  return wire~model~inputFields[arg(1)]
::method type
  expose wire
  use strict arg n, t
  r = wire~model~setFieldText(self~field(n), t, wire~stream~codepage); if \r~ok then say "FAILED typing" t":" r~code r~detail
::method press                             /* Enter and PF bring the changed fields, the others only themselves */
  expose wire
  a = arg(1)~x2c; if wordPos(arg(1), "6C 6E 6B 6D") > 0 then self~record(a); else self~record(wire~stream~buildReadModified(a))
::method command
  self~type(1, arg(1)); self~press("7D")
::method at private                        /* the field at place 40 of a row */
  expose wire
  return wire~model~fieldAtPosition(arg(1), 40)
::method light
  v = self~at(arg(1))~extendedAttribute("41"x); if v == .nil then return ""; return v~c2x
::method colour
  v = self~at(arg(1))~extendedAttribute("42"x); if v == .nil then return ""; return v~c2x
