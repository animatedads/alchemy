/* accesscheck.rex: access.cls on the stand-in: refused, allowed, switched off, not there.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
.local~accesscheck.counts = .array~of(0, 0)
read = "android.permission.READ_CONTACTS"; fine = "android.permission.ACCESS_FINE_LOCATION"; coarse = "android.permission.ACCESS_COARSE_LOCATION"
says = "feature not currently accessible"
a = .Access~of("contacts")
call check a~state == "NOT_GRANTED" & \a~granted, "contacts are not granted at first:" a~state
found = .Contacts~find("ann")
call check \found~ok & found~answer~abbrev(says) & found~items~items == 0, "asked for, they are answered, not an error:" found~answer
call check found~howToFix \== "", "and how to mend it:" found~howToFix
.Android~post("test.permission", read, 0, 0, 0)
call check a~request~state == "BLOCKED", "refused for good:" a~state
call check a~howToFix~pos("settings") > 0, "then only the settings help:" a~howToFix
.Android~post("test.permission", read, 0, 1, 0)
call check a~request~state == "NOT_GRANTED", "refused once it can be asked again:" a~state
.Android~post("test.permission", read, 0, 1, 1)
call check a~request~granted & a~answer == "" & a~howToFix == "", "allowed:" a~state
tab = "09"x; nl = "0A"x
.Android~post("test.access", "contacts", "+" || nl || "Ann Lee" || tab || "p:0141 555 0101" || tab || "e:ann@example.org" || nl || tab || "p:999")
found = .Contacts~find("ann")
call check found~ok & found~items~items == 2, "two contacts are found:" found~items~items
c = found~items[1]
call check c["NAME"] == "Ann Lee" & c["PHONES"][1] == "0141 555 0101" & c["EMAILS"][1] == "ann@example.org", "the first has its parts:" c["NAME"]
c = found~items[2]
call check c["NAME"] == "" & c["PHONES"]~items == 1, "one without a name is kept"
.Android~post("test.access", "contacts", "+")
call check .Contacts~find("zz")~ok & .Contacts~find("zz")~items~items == 0, "none found is an answer too"
.Android~post("test.access", "contacts", "-the provider died")
call check .Contacts~find~answer == says": the provider died.", "a fault of Android's is an answer:" .Contacts~find~answer

p = .Access~of("LOCATION_FINE")
call check p~state == "NOT_GRANTED", "the place is not granted at first"
.Android~post("test.permission", coarse, 0, 0, 1)
call check p~request~state == "COARSE", "only the approximate place was allowed:" p~state
call check \.Place~now("FINE")~ok, "the exact one is then not given"
.Android~post("test.access", "place", "+ 55.8456 -4.4239 1800 1200 network")
here = .Place~now
call check here~ok & here~latitude == 55.8456 & here~longitude == -4.4239 & here~accuracy == 1800 & here~age == 1 & here~source == "network" & here~fresh, "the approximate one is:" here~latitude here~longitude
.Android~post("test.access", "place", "~ 55.8 -4.4 -1 90000 gps")
call check .Place~now~ok & \.Place~now~fresh & .Place~now~age == 90, "the last one known is marked so"
.Android~post("test.access", "place", "-no place was found in the time given")
call check .Place~now~answer == says": no place was found in the time given.", "no place is an answer"
.Android~post("test.access", "location", "0")
call check .Access~of("LOCATION")~state == "OFF" & .Access~of("LOCATION")~howToFix~pos("Switch Location on") == 1, "switched off on the phone"
.Access~of("LOCATION")~request
call check .Android~ask("device.lastintent")~pos("LOCATION_SOURCE_SETTINGS") > 0, "to ask then opens that page"
.Android~post("test.access", "location", "-")
call check .Access~of("LOCATION")~state == "NOT_AVAILABLE" & .Access~of("LOCATION")~howToFix == "", "a device without places"

f = .Access~of("FILES")
call check f~state == "NOT_GRANTED" & f~howToFix~pos("manage all files") > 0, "all files:" f~howToFix
f~request
call check .Android~ask("device.lastintent")~pos("MANAGE_APP_ALL_FILES_ACCESS_PERMISSION|package:com.rasenfalcon.oorexx") > 0, "its page is opened for this app"
.Android~post("test.access", "allfiles", "1")
call check f~refresh~granted, "switched on there, it is granted"
.Android~post("test.access", "allfiles", "-")
call check f~refresh~state == "NOT_GRANTED", "before Android 11 it is two permissions"
do one over .array~of("READ", "WRITE"); .Android~post("test.permission", "android.permission."one"_EXTERNAL_STORAGE", 0, 0, 1); end
call check f~request~granted, "asked for together:" f~state
call check .Access~folders~items == 2, "the phone's folder and the card's:" .Access~folders~makeString("L", " ")
signal on syntax name refused
.Access~of("MICROPHONE")
call check .false, "an unknown name is an error"
signal ended
refused: call check condition("O")~message~pos("MICROPHONE") > 0, "an unknown name is an error"
ended:
say
say "ACCESSCHECK" .local~accesscheck.counts[1] "passed," .local~accesscheck.counts[2] "failed"
return .local~accesscheck.counts[2]
::requires "access.cls"
::routine check
  use strict arg ok, what
  n = 2 - ok
  .local~accesscheck.counts[n] = .local~accesscheck.counts[n] + 1
  say word("PASS FAIL", n)" " what
