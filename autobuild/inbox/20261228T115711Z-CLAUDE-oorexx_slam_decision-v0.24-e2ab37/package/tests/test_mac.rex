/* test_mac.rex -- SLAM's virtual Mac: zsh by default, /bin/bash 3.2.57,
 * /bin/sh as bash 3.2 in POSIX mode, BSD stat/sed/wc, launchd, Homebrew.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 * Expected values: shell behaviour as real zsh 5.9 and bash 3.2.57 gave it
 * (tests/fixtures/shell_dialects.jsonl runs them for real); BSD tools from
 * macOS's manual pages (stat(1), sed(1), launchctl(1), md5(1)) and Apple's
 * text_cmds wc.c; Homebrew from its own formula index (needs brew.pkgdb in
 * SLAM_PKGDB; those cases are skipped without it).
 */
ctx = "macOS 15 Sequoia on a MacBook. Current directory /Users/user/work. /Users/user/work/notes contains beta, alpha, beta, each on its own line."
cases = .array~new
/* the shells */
cases~append(.array~of(ctx, "echo $SHELL $HOME", "/bin/zsh /Users/user" || "0a"x, 0))
cases~append(.array~of(ctx, "x='a b'; for w in $x; do echo ""<$w>""; done", "<a b>" || "0a"x, 0))
cases~append(.array~of(ctx, "echo *.nomatch; echo after", "", 1))
cases~append(.array~of(ctx, "systemctl status worker", "", 127))
cases~append(.array~of(ctx, "bash -c 'x=Hi; echo ${x,,}'", "", 1))
cases~append(.array~of(ctx, "bash -c 'x=""a b""; printf ""[%s]"" $x'", "[a][b]", 0))
cases~append(.array~of(ctx, "sh -c 'echo hi |& cat'", "", 2))
cases~append(.array~of(ctx, "command -v ls brew sed", "/bin/ls" || "0a"x || "/opt/homebrew/bin/brew" || "0a"x || "/usr/bin/sed" || "0a"x, 0))
/* BSD userland */
cases~append(.array~of(ctx, "stat -c %s notes", "", 1))
cases~append(.array~of(ctx, "stat -f '%z %N' notes", "16 notes" || "0a"x, 0))
cases~append(.array~of(ctx, "stat -f %Sp notes", "-rw-r--r--" || "0a"x, 0))
cases~append(.array~of(ctx, "wc -l notes", "       3 notes" || "0a"x, 0))
cases~append(.array~of(ctx, "wc -l < notes", "       3" || "0a"x, 0))
cases~append(.array~of(ctx, "sed -i 's/beta/B/' notes; cat notes", "beta" || "0a"x || "alpha" || "0a"x || "beta" || "0a"x, 0))
cases~append(.array~of(ctx, "sed -i '' 's/beta/B/' notes; cat notes", "B" || "0a"x || "alpha" || "0a"x || "B" || "0a"x, 0))
cases~append(.array~of(ctx, "sed -i .bak 's/alpha/A/' notes; cat notes notes.bak", "beta" || "0a"x || "A" || "0a"x || "beta" || "0a"x || "beta" || "0a"x || "alpha" || "0a"x || "beta" || "0a"x, 0))
cases~append(.array~of(ctx, "sed -n 2p notes", "alpha" || "0a"x, 0))
/* launchd */
cases~append(.array~of(ctx || " The launchd agent com.example.worker is loaded.", "launchctl list | grep -c com.example.worker", "1" || "0a"x, 0))
cases~append(.array~of(ctx || " The launchd agent com.example.worker is loaded.", "launchctl kill TERM gui/501/com.example.worker; launchctl print gui/501/com.example.worker | grep state", "09"x || "state = not running" || "0a"x, 0))
cases~append(.array~of(ctx, "launchctl print gui/501/com.example.none", "", 113))
fails = 0; n = 0
do c over cases
  n = n + 1
  w = .ShellWorld~fromContext(c[1])
  r = .ShellExec~new(w)~run(c[2])
  ok = (r~status = c[4])
  if c[3] \== "" | c[4] = 0 then ok = ok & (r~out == c[3])
  if \ok then do
    fails = fails + 1
    say "FAIL" n c[2] "| got" c2x(r~out) "status" r~status "err" r~err~left(80)~changestr("0a"x, " ")
  end
end
/* the dialect and the system */
w = .ShellWorld~fromContext(ctx)
if w~shell \== "zsh" | w~system~name \== "macOS" then do; fails = fails + 1; say "FAIL dialect" w~shell w~system~name; end
w = .ShellWorld~fromContext("macOS Sonoma. Shell is /bin/bash. Current directory /Users/user.")
if w~shell \== "bash32" then do; fails = fails + 1; say "FAIL bash32 detection" w~shell; end
w = .ShellWorld~fromContext("macOS Sonoma. The script runs under /bin/sh. Current directory /Users/user.")
if w~shell \== "sh32" then do; fails = fails + 1; say "FAIL sh32 detection" w~shell; end
/* Homebrew, when its catalogue is present */
w = .ShellWorld~fromContext(ctx)
if w~packages~catalogue \== .nil then do
  r = .ShellExec~new(w)~run("brew install wget >/dev/null; brew list | wc -l; brew uninstall openssl@4")
  n = n + 1
  if r~status \= 1 | r~err~pos("required by wget") = 0 then do; fails = fails + 1; say "FAIL brew dependency refusal" r~status r~err; end
  r = .ShellExec~new(w)~run("brew install no-such-formula-xyz")
  n = n + 1
  if r~status \= 1 | r~err~pos("No available formula") = 0 then do; fails = fails + 1; say "FAIL brew unknown" r~status r~err; end
end
else say "brew cases skipped: no brew.pkgdb in SLAM_PKGDB"
/* the Mac sector through the decision door: model slam-decision-mac */
here = filespec("location", .context~package~name)
fx = here || "fixtures" || .File~separator || "shell" || .File~separator
j = .json~new
key = .directory~new
s = .stream~new(fx || "mac_dev_answers.jsonl"); s~open("read")
do while s~lines > 0
  a = j~fromJson(.JsonText~utf8(s~linein)); key[a["id"]] = a["answer"]
end
s~close
dec = .SlamDecider~new(here || ".." || .File~separator || "home_concepts.src")
s = .stream~new(fx || "mac_dev_questions.jsonl"); s~open("read")
right = 0; total = 0; lastState = .nil; lastQs = .nil
do while s~lines > 0
  r = j~fromJson(.JsonText~utf8(s~linein))
  state = .directory~new
  state["context"] = r["context"]; state["request"] = r["request"]; state["question"] = r["question"]
  crit = .directory~new; want = ""
  letters = "a b c d e f"
  do k = 1 to r["options"]~items
    crit[letters~word(k)] = r["options"][k]
    if r["options"][k] == key[r["id"]] then want = letters~word(k)
  end
  q = .directory~new; q["type"] = "choice"; q["instructions"] = r["question"]; q["criteria"] = crit
  qs = .directory~new; qs["q1"] = q
  out = dec~decide(state, qs, "slam-decision-mac")
  total = total + 1
  got = out["answers"]["q1"]~at("choice")
  if got == want, out["hang_on"] == "" then right = right + 1
  else say "  FAIL sector" r["id"] "got" got "want" want out["hang_on"]
  lastState = state; lastQs = qs
end
s~close
n = n + total
if right \= total then fails = fails + 1
/* a Mac row is not a Debian question */
out = dec~decide(lastState, lastQs, "slam-decision-debian")
n = n + 1
if out["hang_on"] == "" then do; fails = fails + 1; say "FAIL a Mac row was answered by the Debian sector"; end
if fails = 0 then say "PASS test_mac:" n "cases"
else say "FAIL test_mac" fails
exit fails > 0
::requires "ShellExec.cls"
::requires "SlamDecision.cls"
::requires "SlamDecisionMcp.cls"
