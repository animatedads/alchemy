/* test_script.rex -- Tom Dyer's case: a script of "a few changes", written for Red Hat, run on an openSUSE.
 * Then the same script on a Rocky Linux 9, the system it was written for. Each fault that it leaves must be found and led back to its line in examples/a_few_changes.sh. Code: Claude (Opus 5.6), 1 January 2027. */
parse source . . me; home = filespec("location", me) || "../"
t = .Tally~new; text = .GenuineConfigs~read(home || "examples/a_few_changes.sh")~makeArray("0a"x)
call one "a_few_changes_rocky", .resources~rocky
t~is("Rocky: the administrator still gets in", .PamLogin~try(s, "sshd", "tom", "correct horse")["ok"], 1); t~is("Rocky: sudo works", s~sudoRefused("tom"), "")
t~is("Rocky: who stands in the directory does not", .PamLogin~try(s, "sshd", "anna", "directory pass")["ok"], 0)
t~is("Rocky: SELinux enforces as before", s~subsystems["selinux"]~mode, "enforcing"); t~is("Rocky: Apache runs, on another port than before", s~unitRunning("httpd.service") s~subsystems["apache"]~portList~makeString("L", " "), "1 8080 443")
down = ""; do b over s~reboot; down = down b[1]; end; t~is("Rocky: after the next boot this is down", down~strip, "docker.service")
call one "a_few_changes", .resources~want
t~is("sudo refuses the administrator with the right password", s~sudoRefused("tom")~makeArray("0a"x)[1], "Sorry, try again.")
down = ""; do b over s~reboot; down = down b[1]; end; t~is("after the next boot these are down", .ShellSystem~sortNames(down~strip~makeArray(" "))~makeString("L", " "), "apache2.service docker.service")
t~is("and AppArmor has nothing loaded", s~subsystems["apparmor"]~loaded~items, 0)
exit t~done

one:
  parse arg lab; list = arg(2)
  use arg , list
  lab = .LinuxLab~fromFile(home || "labs/" || lab || ".lab"); s = lab~server
  t~ok("the script itself ends well: that is the trap", lab~outputs[1][2]~status = 0)
  found = .directory~new; do f over s~check; if \s~isShipped(f) then do; if \found~hasIndex(f~id) then found[f~id] = .array~new; found[f~id]~append(f); end; end
  do x over list
    parse var x id words
    if \found~hasIndex(id) then do; t~ok(id, .false, found~allIndexes~makeString("L", " ")); iterate; end
    hit = .false; saw = ""
    do f over found[id]
      st = s~stepFor(f); if st == .nil then do; saw = saw "(no step)"; iterate; end
      n = st~where~word(3); saw = saw n; if n~datatype("W") then if text[n]~pos(words) > 0 then hit = .true
    end
    t~ok(id "came from the line with:" words, hit, saw)
  end
  return
::requires "LinuxLab.cls"
::requires "Tally.cls"
::resource want
pam.local-gone cat > /etc/pam.d/common-auth
pam.slow-names /etc/nsswitch.conf
ldap.unreachable cat > /etc/nslcd.conf
ldap.no-certificate-check cat > /etc/nslcd.conf
sudo.pam cat > /etc/pam.d/common-auth
sudo.everybody Defaults targetpw
apache.port-twice echo "Listen 80"
docker.json cat > /etc/docker/daemon.json
apparmor.off-at-boot systemctl disable apparmor
apparmor.files-gone rm -f /etc/apparmor.d
apparmor.selinux-file cat > /etc/selinux/config
commands.foreign setenforce 1
commands.foreign authconfig
commands.foreign yum install
commands.failed /etc/httpd/conf/httpd.conf
::END
::resource rocky
apache.port-gone /etc/httpd/conf/httpd.conf
ldap.not-asked /etc/nsswitch.conf
docker.json cat > /etc/docker/daemon.json
pam.nobody-reads cat > /etc/pam.d/common-auth
pam.nobody-reads cat > /etc/nslcd.conf
pam.changed-by-hand /etc/nsswitch.conf
commands.foreign authconfig
commands.failed yum install
commands.failed systemctl stop apparmor
commands.failed cp /etc/pam.d/common-auth
commands.failed systemctl restart nslcd
commands.failed echo "Listen 80"
::END
