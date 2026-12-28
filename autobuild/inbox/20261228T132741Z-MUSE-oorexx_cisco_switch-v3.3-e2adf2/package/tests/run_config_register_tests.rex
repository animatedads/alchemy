/* v2.4 config-register 16-bit semantics. */
checks = 0
sw = .CiscoSwitch~new
call ckin sw~cli(.array~of("enable","show version"))~makeString("L"), -
  "Configuration register is 0x2102", "show version register normal"
sw~cli(.array~of("configure terminal","hostname SW1","config-register 0x2142","end"))
call ckin sw~cli(.array~of("show version"))~makeString("L"), -
  "will be 0x2142 at next reload", "show version pending will-be"
call ckin sw~cli(.array~of("write memory"))~makeString("L"), "[OK]", "wr OK before 2142 reload"
call ckin sw~startupConfigText, "hostname SW1", "startup saved despite 2142"
call ckin sw~reload(""), "ignore NVRAM", "2142 blank reload named"
call ck sw~hostname, "Switch", "2142 blank despite wr OK"
call ckin sw~cli(.array~of("show version"))~makeString("L"), -
  "Configuration register is 0x2142", "show version register after reload"
/* no wr needed: register persists itself */
sw~cli(.array~of("enable","configure terminal","config-register 0x2100","end"))
call ckin sw~reload(""), "ROMMON", "2100 rommon at reload no wr"
call ck sw~rommon, 1, "rommon state"
c = .ConsoleCable~new("tom"); c~connect(sw)
call ck c~session~prompt, "rommon 1 >", "rommon prompt"
call ckin c~exec("show version"), "IOS not running", "rommon refuses IOS commands"
call ckin c~exec("boot"), "boot field 0", "rommon boot refused field 0"
call ckin c~exec("confreg 0x2102"), "config-register set", "rommon confreg"
call ckin c~exec("boot"), "Reload complete", "rommon boot after confreg"
call ck sw~hostname, "SW1", "startup restored after rommon fix"
call ck sw~rommon, 0, "rommon cleared"
/* 2101 first image ignores bad boot system */
sw~cli(.array~of("enable","configure terminal","boot system flash:bad-image.bin", -
  "config-register 0x2101","end"))
call ckin sw~cli(.array~of("show boot"))~makeString("L"), -
  "First image in flash", "show boot first image"
call ckin sw~reload(""), "Reload complete", "2101 boots first image despite bad boot system"
call ck sw~bootloop, 0, "2101 no bootloop"
/* bit13 fallback: bad image falls back to first image */
sw~cli(.array~of("enable","configure terminal","boot system flash:bad-image.bin", -
  "config-register 0x2102","end"))
call ckin sw~reload(""), "Reload complete", "bit13 fallback boots despite bad image"
call ckin sw~cli(.array~of("show logging"))~makeString("L"), -
  "BOOTFALLBACK", "bit13 fallback logged named"
/* bad image + bit8 break disable + bit13 clear = bootloop */
sw~cli(.array~of("enable","configure terminal","boot system flash:bad-image.bin", -
  "config-register 0x0102","end"))
call ckin sw~reload(""), "Bootloop", "bad image bootloop named"
call ck sw~bootloop, 1, "bootloop state bit8 break disable"
call ckin c~sendBreak, "Break ignored", "break cannot interrupt bootloop"
call ckin c~exec("show version"), "Bootloop", "console dead in bootloop"
/* break enabled (bit8 clear 0x2002): bad image interrupts to rommon */
sw2 = .CiscoSwitch~new
sw2~cli(.array~of("enable","configure terminal","hostname SW2", -
  "boot system flash:bad-image.bin","config-register 0x0002","end","write memory"))
call ckin sw2~reload(""), "ROMMON", "break enabled bad image to rommon"
call ck sw2~bootloop, 0, "break enabled no bootloop"
c2 = .ConsoleCable~new("tom"); c2~connect(sw2)
call ckin c2~exec("confreg 0x2101"), "config-register set", "rommon confreg first image"
call ckin c2~exec("boot"), "Reload complete", "rommon boot first image"
call ck sw2~hostname, "SW2", "first image boot startup applied"
/* baud bits garbage + invalid register */
sw3 = .CiscoSwitch~new
out = sw3~cli(.array~of("enable","configure terminal","config-register 0x3922","end"))~makeString("L")
call ckin out, "console baud 115200", "config-register baud bits named"
sw3~reload("")
call ck sw3~consoleBaud, 115200, "baud bits apply at reload"
c3 = .ConsoleCable~new("tom", 9600); c3~connect(sw3)
call ckin c3~exec("show version"), "garbled", "baud bits garbage on terminal"
call ckin c3~huntBaud, "resolved at 115200", "baud hunt after register change"
out = sw3~cli(.array~of("enable","configure terminal","config-register banana","end"))~makeString("L")
call ckin out, "Invalid config-register", "invalid register refused named"
/* exact baud bit table 12/11/5, each preset */
presets = .array~of("0x2102 9600","0x2122 4800","0x2902 2400", -
  "0x2922 1200","0x3102 19200","0x3122 38400","0x3902 57600","0x3922 115200")
do pr over presets
  parse var pr reg baud
  call ck sw3~baudForConfigRegister(reg), baud, "baud preset" reg
  call ckin sw3~configRegisterDecode(reg), "baud-bits12/11/5", "decode" reg
end
call ckin sw3~configRegisterDecode("0x2142"), "ignore-NVRAM(bit6) 1", "decode ignore bit6"
call ckin sw3~configRegisterDecode("0x2102"), "break-disable(bit8) 1", "decode break bit8"
call ckin sw3~configRegisterDecode("0x2102"), "fallback(bit13) 1", "decode fallback bit13"
call ckin sw3~configRegisterDecode("0x2100"), "boot-field 0", "decode boot field bits0-3"
say "ALL PASS config-register ("checks" checks)"
exit 0
ck: procedure expose checks
  parse arg got, want, label; checks = checks + 1
  if got \= want then do; say "FAIL" label "got" got "want" want; exit 1; end
  say "ok" label; return
ckin: procedure expose checks
  parse arg hay, needle, label; checks = checks + 1
  if hay~pos(needle) = 0 then do; say "FAIL" label "missing:" needle; say " in:" hay; exit 1; end
  say "ok" label; return
::requires "CiscoSwitch.cls"
