/* test_shell_options.rex -- symbolic links, set options, exit, PIPESTATUS and
 * UTF-8 counts on the virtual bash; Gemini's ten rows; what must be refused.
 * Architecture: Tom Dyer. Questions: Gemini, given by Tom Dyer. Code and
 * scripts: Claude (Opus 5.6), 2026-12-22.
 * fixtures/shell/options_links.txt: script, stdout, status, "stderr written",
 * recorded from GNU bash 5.2.21 with LC_ALL=C in an empty directory.
 * fixtures/shell/gemini_2026-12-22.jsonl: E-009 and E-010 must hang on:
 * their keys are the exit code, and wc's count is printed before it.
 */
here = filespec("location", .context~package~name)
n = 0; fails = 0; nl = "0a"x; tab = "09"x
s = .stream~new(here || "fixtures/shell/options_links.txt"); s~open("read")
do while s~lines > 0
  parse value s~linein with c (tab) o (tab) st (tab) e
  if c == "" then iterate
  n = n + 1
  v = virtual(c)
  if v~isA(.String) then do; fails = fails + 1; say "FAIL refused:" c "|" v; iterate; end
  got = v~out~changestr("\", "\\")~changestr(nl, "\n")
  if got \== o | v~status \= st | (v~err \== "") \= e then do; fails = fails + 1; say "FAIL" c "| got" got v~status; end
end
s~close
if n < 60 then do; fails = fails + 1; say "FAIL only" n "scripts read"; end
do c over .array~of("set -x; echo a", "set -C; echo a", "set -o vi", "set -o", "set", "find -L . -type f", "ln -r a b", "LC_ALL=en_US.UTF-8 sort nofile", "readlink -m a")
  n = n + 1
  v = virtual(c)
  if \v~isA(.String) then do; fails = fails + 1; say "FAIL answered what it does not model:" c; end
end
skill = .ShellSkill~new(here || "../shell_intents.src"); j = .json~new
s = .stream~new(here || "fixtures/shell/gemini_2026-12-22.jsonl"); s~open("read")
do while s~lines > 0
  r = j~fromJson(.JsonText~utf8(s~linein)); n = n + 1
  d = skill~decide(r)
  if wordpos(r["id"], "E-009 E-010") > 0 then ok = (d["pick"] = 0)
  else do; ok = .false; if d["pick"] > 0 then ok = (r["options"][d["pick"]] == r["expected"]); end
  if \ok then do; fails = fails + 1; say "FAIL" r["id"] d["pick"] d["why"]~left(80); end
end
s~close
if fails = 0 then say "PASS test_shell_options:" n "cases"
else say "FAIL test_shell_options:" fails "of" n
exit fails > 0

virtual: procedure
  use arg c
  signal on syntax name refused
  return .ShellExec~new(.ShellWorld~new)~run(c)
refused:
  x = condition("O"); m = "refused"
  if x~hasIndex("ADDITIONAL") then if x["ADDITIONAL"]~items > 0 then m = x["ADDITIONAL"][1]~string
  return m

::requires "ShellSkill.cls"
::requires "SlamDecisionRun.cls"
