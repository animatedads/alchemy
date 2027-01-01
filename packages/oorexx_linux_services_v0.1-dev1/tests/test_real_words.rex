/* test_real_words.rex -- the same faulty files on the virtual Ubuntu 24.04 and on a real one: the same words and the same status.
 * tests/real/answers.txt has what the real programs said (tests/real/record.py). Code: Claude (Opus 5.6), 1 January 2027. */
parse source . . me; t = .Tally~new; nl = "0a"x
text = .GenuineConfigs~read(filespec("location", me) || "real/answers.txt")
do block over text~makeArray(nl || "=== ")
  if block~left(1) == "#" then iterate
  parse var block name (nl) "--- file " path (nl) body "--- command " cmd (nl) "--- status " st (nl) want
  body = body~changeStr(nl || "<no newline>" || nl, ""); if body~right(13) == "<no newline>" || nl then body = body~left(body~length - 13)
  want = want~strip("T", nl)
  s = .LinuxServer~new("ubuntu2404"); do c over ("pam ssh sudo apache bind cron")~makeArray(" "); ignore = s~add(c); end
  if path \== "-" then do; mode = "0644"; if path~pos("sudoers") > 0 then mode = "0440"; n = s~world~file(path, body, mode); n["mode"] = mode; n["owner"] = "root"; n["group"] = "root"; end
  s~begin
  r = s~run(cmd); got = (r~out || r~err)~strip("T", nl)
  t~ok(name, got == want & r~status = st, nl || "  got " r~status got || nl || "  real" st want)
end
exit t~done
::requires "LinuxLab.cls"
::requires "Tally.cls"
