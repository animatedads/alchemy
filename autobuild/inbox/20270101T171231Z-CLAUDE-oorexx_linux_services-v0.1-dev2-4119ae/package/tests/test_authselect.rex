/* test_authselect.rex -- what the model of authselect makes is, byte for byte, what the real authselect of Rocky Linux 9 makes.
 * The same for pam-config of openSUSE. tests/real/authselect has the output of "authselect test" of the real program. Code: Claude (Opus 5.6), 1 January 2027. */
parse source . . me; t = .Tally~new; s = .LinuxServer~new("rocky9"); w = s~world
call SysFileTree filespec("location", me) || "real/authselect/*.txt", "F.", "FO"
do i = 1 to f.0
  text = .GenuineConfigs~read(f.i); parse var text "authselect test " what ("0a"x) want; what = what~changeStr(" -a", "")~space(1)
  on = .set~new; do x over what~subWord(2)~makeArray(" "); if x \== "" then on~put(x); end
  got = .Authselect~test(w, what~word(1), on)~strip("T", "0a"x); want = want~strip("T", "0a"x); where = ""
  if got \== want then do; a = got~makeArray("0a"x); b = want~makeArray("0a"x); do k = 1 to max(a~items, b~items); if a[k] \== b[k] then do; where = "line" k || ": [" || a[k] || "] real [" || b[k] || "]"; leave; end; end; end
  t~ok("authselect test" what, got == want, where)
end
/* pam-config --add --ldap of openSUSE Leap 15.6, against the files that the real one wrote; and back again */
s = .LinuxServer~new("leap156"); ignore = s~add("pam"); ignore = s~add("ldap"); s~begin
do n over .array~of("auth", "account", "password", "session"); t~ok("pam-config --add --ldap: common-"n, s~textOf("/etc/pam.d/common-"n) == .GenuineConfigs~read(filespec("location", me) || "real/pam-config-ldap-"n".txt")); end
r = s~run("pam-config --delete --ldap"); t~ok("pam-config --delete --ldap gives the file of the installation", r~status = 0 & s~textOf("/etc/pam.d/common-auth") == .GenuineConfigs~read(.GenuineConfigs~home || "/made/leap156/etc/pam.d/common-auth-pc"))
exit t~done
::requires "rxunixsys" LIBRARY
::requires "LinuxLab.cls"
::requires "Tally.cls"
