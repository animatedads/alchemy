/* v1.7 multi-admin */
sw=.CiscoSwitch~new
alice=sw~newVtySession("alice"); bob=sw~newVtySession("bob")
alice~exec("enable"); bob~exec("enable")
alice~exec("configure terminal"); alice~exec("hostname ALICE")
bob~exec("configure terminal"); bob~exec("hostname BOB")
call check sw~hostname="BOB", "last writer wins no lock"
call check alice~exec("do show users")~pos("*")>0, "show users asterisk own"
call check alice~exec("end") || alice~exec("who")~pos("bob")>0, "who lists admins"
alice~exec("configure terminal"); alice~exec("interface Gi0/1"); alice~exec("description half-finished")
bob~exec("end"); bob~exec("copy running-config startup-config")
call check sw~cli(.array~of("enable","show startup-config"))~makeString("L")~pos("half-finished")>0, "copy persists other admin half work"
call check bob~exec("clear line vty 0")~pos("booted")>0, "clear line boots admin"
call check alice~disconnected, "alice disconnected"
sw2=.CiscoSwitch~new
a=sw2~newVtySession("a"); b=sw2~newVtySession("b")
a~exec("enable"); b~exec("enable")
a~exec("configure terminal"); a~exec("configuration mode exclusive")
call check b~exec("configure terminal")~pos("Configuration locked")>0, "exclusive lock blocks hung session"
call check b~exec("clear line vty 0")~pos("booted")>0, "clear line recovery"
call check b~exec("configure terminal")~pos("Enter configuration")>0, "lock recovered"
sw3=.CiscoSwitch~new; sw3~setMaxVtySessions(2)
x=sw3~newVtySession("x"); y=sw3~newVtySession("y"); z=sw3~newVtySession("z")
call check z~pos("VTY exhaustion")>0, "vty exhaustion refused"
sw3~cli(.array~of("enable","reload in 100"))
out=sw3~cli(.array~of("reload in 50"))~makeString("L")
call check out~pos("Reload collision")>0, "reload in collision"
call check sw3~cli(.array~of("show reload"))~makeString("L")~pos("Reload scheduled")>0, "show reload"
call check sw~journal~makeString("L")~pos("alice")>0, "journal who typed"
say "ALL PASS multi-admin"
exit 0
check: procedure; parse arg cond, label
  if \cond then do; say "FAIL" label; exit 1; end
  say "ok" label; return
::requires "CiscoSwitch.cls"
