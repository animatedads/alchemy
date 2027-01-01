/* test_rights.rex -- what an ordinary user may do to files: the words, the status and the result of the real programs
 * (tests/real/rights.txt, written by tests/real/record_rights.sh). Code: Claude (Opus 5.6), 1 January 2027. */
parse source . . me; t = .Tally~new; nl = "0a"x; l = .GenuineConfigs~read(filespec("location", me) || "real/rights.txt")~makeArray(nl)
do i = 2 to l~items by 2
  parse value l[i + 1]~substr(2) with st want
  s = .LinuxServer~new("ubuntu2404"); w = s~world
  do x over .array~of("d/a aa 0644 root", "d/s ss 0600 root", "d/e ee 0666 root", "o/b bb 0644 nobody", "o/c cc 0644 root")
    parse var x f text mode who; n = w~file("/srv/rr/" || f, text || nl, mode); n["mode"] = mode; n["owner"] = who; n["group"] = who
  end
  do x over .array~of("/srv/rr root", "/srv/rr/d root", "/srv/rr/o nobody"); parse var x f who; n = w~node(f); n["mode"] = "0755"; n["owner"] = who; n["group"] = who; end
  s~begin; w~cwd = "/srv/rr"; r = s~run(l[i], "nobody"); got = (r~err || r~out)~strip("T", nl)~translate("|", nl)
  if want~left(5) == "bash:" then want = want~changeStr("line 1: ", "")
  parse var got a "sed" b ": Perm" .; if want~pos("temporary file") > 0 then do; want = want~left(want~pos("sed", 10) - 1); got = got~left(got~pos("sed", 10) - 1); end
  t~ok(l[i], sorted(got) == sorted(want) & r~status = st, r~status got "  real:" st want)
end
exit t~done
sorted: procedure; parse arg x; return x~makeArray("|")~sort~makeString("L", "|")
::requires "LinuxLab.cls"
::requires "Tally.cls"
