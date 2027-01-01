/* test_shell.rex -- case, [[ ]], source and eval: the same answers as a real bash (tests/real/bash.txt). Code: Claude (Opus 5.6), 1 January 2027. */
parse source . . me; t = .Tally~new; s = .LinuxServer~new("ubuntu2404"); s~begin; l = .GenuineConfigs~read(filespec("location", me) || "real/bash.txt")~makeArray("0a"x)
do i = 2 to l~items by 2
  parse value l[i + 1]~substr(2) with st want; r = s~run(l[i]); got = (r~out || r~err)~strip("T", "0a"x)~translate("|", "0a"x)
  t~ok(l[i], got == want & r~status = st, r~status got "  bash:" st want)
end
nl = "0a"x
r = s~runScript("/root/c.sh", "#!/bin/bash" || nl || "case $1 in" || nl || "  # the first" || nl || "  start)" || nl || "    echo on > /root/state" || nl || "    ;;" || nl || "  stop) echo off > /root/state ;;" || nl || "esac" || nl || "if [[ -f /root/state ]]; then" || nl || "  cat > /root/case.txt <<EOT" || nl || "case x in" || nl || "[[ y ]]" || nl || "EOT" || nl || "fi" || nl, "start")
t~is("a script with case: its line", s~ledger~changesOf("/root/state")[1]~step~where, "/root/c.sh line 5"); t~is("its words as written", s~ledger~changesOf("/root/state")[1]~step~text, "echo on > /root/state")
t~is("a here-document with such words is left alone", s~textOf("/root/case.txt"), "case x in" || nl || "[[ y ]]" || nl)
ignore = s~world~file("/opt/lib.sh", "set_it() {" || nl || "  echo $1 > /root/lib" || nl || "}" || nl); s~ledger~shadowOf("/opt/lib.sh")
r = s~runScript("/root/u.sh", ". /opt/lib.sh" || nl || "set_it deep" || nl); t~is("a function out of a file that was read in", s~textOf("/root/lib"), "deep" || nl)
r = s~run("(( x = 1 ))"); t~is("what is not there is said", r~status, 126)
exit t~done
::requires "LinuxLab.cls"
::requires "Tally.cls"
