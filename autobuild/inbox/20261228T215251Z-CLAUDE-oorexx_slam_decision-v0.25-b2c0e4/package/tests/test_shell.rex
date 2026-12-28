/* test_shell.rex -- the shell sectors on SLAM's virtual bash.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 *
 * fixtures/shell/{B,S,D}_*.jsonl   ChatGPT's bash, openSUSE Leap and Debian
 *        sets (500 rows each). Their answer keys were shown to Claude when
 *        uploaded, so they are development data. Development used B only;
 *        S and D were then run once on frozen code (2026-12-21): 495/500 each.
 *        v0.10 hung on rows 054, 059, 064, 069 and 074 of each set: their
 *        keys said cut prints no newline, but cut ends every line with one
 *        (real bash agrees), so no option was correct. ChatGPT corrected
 *        those 15 keys (v0.11 fixtures).
 * Every set must now give all rows right (500 old, 200 fresh), 0 wrong, no hang-on.
 * Also: virtual bash results recorded from real bash (bin/bash_oracle.rex)
 * for a few oddities, checked without bash installed.
 */
here = filespec("location", .context~package~name)
sep = .File~separator
pkg = here || ".." || sep
fx = here || "fixtures" || sep || "shell" || sep
skill = .ShellSkill~new(pkg || "shell_intents.src")
j = .json~new
fails = 0
/* the old sets (corrected keys) and the fresh sets (development data since
   v0.12; they were held out for v0.10's single run) */
do set over .array~of("B", "S", "D", "fresh_B", "fresh_S", "fresh_D")
  key = .directory~new
  s = .stream~new(fx || set || "_answers.jsonl"); s~open("read")
  do while s~lines > 0
    a = j~fromJson(.JsonText~utf8(s~linein)); key[a["id"]] = a["answer"]
  end
  s~close
  right = 0; wrong = 0; hung = ""
  s = .stream~new(fx || set || "_questions.jsonl"); s~open("read")
  do while s~lines > 0
    r = j~fromJson(.JsonText~utf8(s~linein))
    d = skill~decide(r)
    if d["pick"] = 0 then do; hung = hung r["id"]~substr(3); iterate; end
    if r["options"][d["pick"]] == key[r["id"]] then right = right + 1
    else do; wrong = wrong + 1; say "  FAIL" r["id"] "picked" r["options"][d["pick"]] "|" d["why"]~left(100); end
  end
  s~close
  say "set" set || ":" right "right," wrong "wrong, hang on at" hung~strip
  rows = 500; if set~left(6) == "fresh_" then rows = 200
  if right \= rows | wrong \= 0 | hung~strip \== "" then fails = fails + 1
end
/* oddities, as real bash gave them */
cases = .array~of(-
  .array~of("x='a  b'; printf '[%s]' $x ""$x""", "[a][b][a  b]"), -
  .array~of("printf '%s|' *.nomatch", "*.nomatch|"), -
  .array~of("ls /nope 2>&1 >/dev/null | wc -l", "1" || "0a"x), -
  .array~of("ls /nope >/dev/null 2>&1 | wc -l", "0" || "0a"x), -
  .array~of("printf 'a:4:b' | cut -d: -f2", "4" || "0a"x), -
  .array~of("echo $(( -7 / 2 )) $(( -7 % 3 )) $((2**3))", "-3 -1 8" || "0a"x), -
  .array~of("v=hello.tar.gz; echo ${v%.*} ${v##*.}", "hello.tar gz" || "0a"x))
do c over cases
  w = .ShellWorld~fromContext("Working directory is /srv/t.")
  r = .ShellExec~new(w)~run(c[1])
  if r~out \== c[2] then do; say "  FAIL oddity:" c[1] "gave" r~out; fails = fails + 1; end
end
if fails = 0 then do; say "PASS test_shell"; exit 0; end
say "FAIL test_shell" fails; exit 1
::requires "ShellSkill.cls"
::requires "SlamDecisionRun.cls"
