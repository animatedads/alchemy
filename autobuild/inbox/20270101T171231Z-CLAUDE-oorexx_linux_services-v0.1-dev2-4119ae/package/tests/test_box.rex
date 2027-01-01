/* test_box.rex -- the recorder, the tools and the genuine files. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 1 January 2027. */
t = .Tally~new; nl = "0a"x

/* ---- what the distributions ship: each of these was read in the package, and nothing else is reported on a fresh machine */
ships = .directory~new
ships["debian12"] = "apache.indexes apache.tells-version apparmor.empty ssh.x11"
ships["ubuntu2404"] = "apache.indexes apache.tells-version ssh.x11"
ships["leap156"] = "apache.indexes apparmor.allows-all ssh.root-password ssh.x11 sudo.everybody-if"
ships["rocky9"] = "apache.indexes mysql.open-network ssh.x11"
do d over .LinuxServer~distros
  s = .LinuxServer~new(d)
  do c over .LinuxServer~offers(d); ignore = s~add(c); end
  s~begin
  ids = .set~new; do f over s~check; ids~put(f~id); end
  t~is(d "fresh: the shipped oddities, and no fault", .ShellSystem~sortNames(ids~makeArray)~makeString("L", " "), ships[d])
  down = ""; do u over .Systemd~all(s); if s~failed(u) \== "" then down = down u; end; t~is(d "every service started with its genuine files", down, "")
  b = s~reboot; t~is(d "and again after a boot", b~items, 0)
  bad = 0; do p over s~pristine~allIndexes; n = s~world~node(p); if n == .nil then bad = bad + 1; end; t~is(d "every shipped file is there", bad, 0)
  t~is(d "a good log-on", .PamLogin~try(s, "sshd", "tom", "correct horse")["ok"], 1); t~is(d "a wrong password", .PamLogin~try(s, "sshd", "tom", "wrong")["ok"], 0)
  t~is(d "sudo", s~run("sudo whoami", "tom")~out, "root" || nl)
end

/* ---- the recorder */
s = .LinuxServer~new("debian12"); ignore = s~add("apache"); ignore = s~add("cron"); s~begin
inner = "echo 'ServerTokens Full' >> /etc/apache2/conf-enabled/security.conf" || nl
ignore = s~world~file("/opt/inner.sh", "#!/bin/sh" || nl || nl || inner, "0755"); s~world~node("/opt/inner.sh")["mode"] = "0755"; s~ledger~shadowOf("/opt/inner.sh")
outer = "#!/bin/bash" || nl || "# a comment" || nl || "for f in one two; do" || nl || "  echo $f \" || nl || "    > /root/$f" || nl || "done" || nl || "cat > /root/text <<EOT" || nl || "line 8 is text" || nl || "EOT" || nl || "if true; then" || nl || "  /opt/inner.sh" || nl || "fi" || nl
r = s~runScript("/root/outer.sh", outer); t~is("the script runs", r~status r~err, "0 ")
c = s~ledger~changesOf("/root/two"); t~is("a command over two lines in a loop", c[1]~step~where, "/root/outer.sh line 4")
c = s~ledger~changesOf("/root/text"); t~is("a here-document", c[1]~step~where, "/root/outer.sh line 7")
p = s~world~real("/etc/apache2/conf-enabled/security.conf"); c = s~ledger~changesOf(p); t~is("a script in a script: the line", c[1]~step~where, "/opt/inner.sh line 3")
t~is("and who called it", c[1]~step~callers[1], "called from /root/outer.sh line 11")
t~is("the line that came", c[1]~came[1][2], "ServerTokens Full")
n = s~linesOf(p)~items; t~is("the line knows its step", s~ledger~stepOf(p, n)~where, "/opt/inner.sh line 3"); t~ok("the lines before it are the package's", s~ledger~stepOf(p, 1) == .nil)
r = s~run("sed -i '1i # new first line' /etc/apache2/conf-enabled/security.conf"); q = "/etc/apache2/conf-enabled/security.conf"; t~ok("sed -i made a file of the link", \s~world~isLink(q))
t~is("a line put before it, in a file that was a link: it still knows", s~ledger~stepOf(q, n + 1)~where, "/opt/inner.sh line 3")
r = s~run("cp" q "/root/copy; mv /root/copy /root/moved"); t~is("and after cp and mv", s~ledger~stepOf("/root/moved", n + 1)~where, "/opt/inner.sh line 3")
r = s~runScript("/root/broken.sh", "echo first > /root/first" || nl || "if [ -f /x ]; then" || nl || "  echo never" || nl)
t~is("what stands before a syntax error has run", s~textOf("/root/first"), "first" || nl); t~ok("and the error is said", r~err~pos("syntax error: unexpected end of file") > 0 & r~status = 2, r~err)
r = s~runScript("/root/e.sh", "set -e" || nl || "false" || nl || "touch /root/no" || nl); t~ok("set -e stops the script", \s~world~exists("/root/no") & r~status = 1)
r = s~run("echo x > /etc/motd", "tom"); t~ok("who is not root does not write in /etc", r~err~pos("Permission denied") > 0, r~err)
r = s~run("echo x | sudo tee /etc/motd > /dev/null; cat /etc/motd"); t~is("sudo tee does", r~out, "x" || nl)

/* ---- the answers of the tools on the machine */
r = s~run("dpkg -V apache2"); t~ok("dpkg -V names the changed file", r~out~pos("c /etc/apache2/conf-available/security.conf") > 0, r~out)
r = s~run("a2enmod rewrite"); t~ok("a2enmod", r~out~pos("Enabling module rewrite.") > 0, r~out); r = s~run("apache2ctl -M"); t~ok("apache2ctl -M shows it", r~out~pos("rewrite_module (shared)") > 0)
r = s~run("a2enmod nosuch"); t~is("a module that is not there", r~err, "ERROR: Module nosuch does not exist!" || nl)
r = s~run("cp /etc/apache2/apache2.conf /root/a; echo Foo bar >> /etc/apache2/apache2.conf; apache2ctl configtest"); t~ok("configtest: a word that no Apache knows", r~err~pos("Invalid command 'Foo'") > 0, r~err)
r = s~run("cp /root/a /etc/apache2/apache2.conf")
r = s~run("echo '<Directory /x>' >> /etc/apache2/apache2.conf; apache2ctl configtest"); t~ok("configtest: an open section is", r~status = 1 & r~err~pos("was not closed") > 0, r~err)
t~is("Apache still runs", s~run("systemctl is-active apache2")~out, "active" || nl)
r = s~run("systemctl restart apache2"); t~is("until somebody restarts it", s~run("systemctl is-active apache2")~out, "failed" || nl)
r = s~run("journalctl -u apache2"); t~ok("the journal says why", r~out~pos("was not closed") > 0, r~out)
r = s~run("echo '61 * * * * true' | crontab -"); t~ok("crontab refuses a bad minute", r~err~pos('"-":0: bad minute') > 0, r~err)
r = s~run("systemctl start nosuch"); t~is("a unit that is not there", r~status r~err, "5 Failed to start nosuch.service: Unit nosuch.service not found." || nl)
r = s~run("systemctl mask cron; systemctl start cron"); t~ok("a masked unit", r~err~pos("is masked") > 0, r~err)

/* ---- sed: these answers are those of GNU sed 4.9 */
do x over .resources~sed
  parse var x in "~" args "~" want
  ignore = s~world~file("/tmp/in", in~translate("0a"x, "|") || nl); r = s~run("sed" args "/tmp/in"); t~is("sed" args, r~out~strip("T", nl)~translate("|", nl), want)
end
r = s~run("sed -i 's/(x/y/w z' /tmp/in"); t~ok("sed refuses what it does not know and leaves the file", r~status > 0, r~status)

/* ---- a lab from text; the dice; mistakes are named by their line */
a = .LinuxLab~new("system debian12" || nl || "nice ssh" || nl || "naughty apache" || nl || "dice 7"); b = .LinuxLab~new("system debian12" || nl || "nice ssh" || nl || "naughty apache" || nl || "dice 7")
t~is("the same dice, the same fault", a~planted[1]~name, b~planted[1]~name)
t~ok("a wrong word is named", mistake("system debian12" || nl || "nicee ssh")~pos("line 2") > 0); t~ok("nice and naughty at once", mistake("system debian12" || nl || "nice ssh" || nl || "naughty ssh")~pos("nice and naughty") > 0)
exit t~done

mistake: procedure
  parse arg text
  signal on syntax name got
  x = .LinuxLab~new(text); return ""
got:
  return condition("O")~additional~makeString("L", " ")

::requires "LinuxLab.cls"
::requires "Tally.cls"
::resource sed
aab ab b~'s/\(a*\)b/[\1]/g'~[aa] [a] []
zfoobarxq~-E 's/(foo|bar)+x/<&>/'~z<foobarx>q
hello world~-E 's/([a-z]+) ([a-z]+)/\2 \1/'~world hello
/usr/usr/usr~'s#/usr#/opt#2'~/usr/opt/usr
abxc~'s/x*/-/g'~-a-b-c-
#Port 22~-E 's/^#?(Port) .*/\1 2222/'~Port 2222
aaaab~'s/a\{2,3\}/Z/'~Zab
a|b|c|d~'2,3d'~a|d
a|b|c|d~-n '/b/,/c/p'~b|c
a|b|c~'/b/!d'~b
a|b~'$a last'~a|b|last
a|b|c~'/b/c\new'~a|new|c
a|b~'1i first'~first|a|b
cat concat cat~'s/\bcat\b/dog/g'~dog concat dog
a b~'s/[[:space:]]/_/;s/b/c/'~a_c
a|b|c~-e '/a/d' -e 's/b/x/'~x|c
abc~'y/abc/xyz/'~xyz
a|b|c~'2q'~a|b
::END
