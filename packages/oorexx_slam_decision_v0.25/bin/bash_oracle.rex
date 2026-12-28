/* bash_oracle.rex -- differential test of SLAM's virtual bash against real bash.
 *  Architecture: Tom Dyer.  Code: Claude (Opus 5.5), 2026-12-21.
 *
 *  Usage:  rexx bin/bash_oracle.rex CASES.jsonl [SCRATCHDIR]
 *  CASES.jsonl: one {"id", "context", "command"} per line, or question rows
 *  {"id", "context", "request"} whose request is "In this Bash session: <command>".
 *  For each case the virtual world is built from the context and the command
 *  runs on it; the same world is written under SCRATCHDIR and real bash runs
 *  the command there (paths rewritten into the scratch directory). Stdout,
 *  exit status and "stderr empty or not" must agree. Prints AGREE / DIFFER /
 *  SKIP counts, each difference, and one PASS or FAIL line (PASS: no DIFFER).
 *
 *  The world's dialect picks the real interpreter: bash, zsh -f, or bash
 *  3.2.57 (ORACLE_BASH32), in POSIX mode for a Mac's /bin/sh.
 *  Real bash only checks the virtual one: it never answers a question.
 *  Commands that would change things outside the scratch directory (rm -r,
 *  chmod -R, dd, curl, sh, kill, systemctl, package tools) are skipped.
 */
parse arg file scratch .
if file = "" then do; say "usage: rexx bin/bash_oracle.rex CASES.jsonl [SCRATCHDIR]"; exit 2; end
if scratch = "" then scratch = "/tmp/slam_bash_oracle"
j = .json~new
s = .stream~new(file)
if s~open("read") \= "READY:" then do; say "cannot read" file; exit 2; end
agree = 0; differ = 0; skip = 0; n = 0
unsafe = "rm dd curl wget sh bash kill systemctl journalctl zypper rpm apt-get apt apt-cache dpkg update-alternatives snapper sudo chown chgrp"
do while s~lines > 0
  line = s~linein
  if line~strip = "" then iterate
  r = j~fromJson(.JsonText~utf8(line))
  cmd = r~at("command")
  if cmd == .nil then do
    req = r~at("request")~string
    k = req~pos(": ")
    if k = 0 then do; skip = skip + 1; iterate; end
    pre = req~left(k - 1)
    if pre~words > 6 | pre~verify("$'""|;&<>(){}=*?", "M") > 0 then do; skip = skip + 1; iterate; end
    cmd = req~substr(k + 2)
    /* only requests that are a command line, not an English request */
    first = cmd~word(1)
    if \.ShellSystem~new~commands~hasIndex(first) then do; skip = skip + 1; iterate; end
  end
  ctx = r~at("context")~string
  n = n + 1
  /* virtual */
  w = .ShellWorld~fromContext(ctx)
  vr = virtual(w, cmd)
  if vr~isA(.String) then do
    say "VIRTUAL-ERROR" r["id"] vr "|" cmd
    differ = differ + 1
    iterate
  end
  vout = vr~out; vst = vr~status; verr = (vr~err \== "")
  /* is the command safe to run for real? */
  bad = .false
  do tok over cmd~space(1)~makeArray(" ")
    if wordpos(tok, unsafe) > 0 then bad = .true
  end
  if cmd~pos("-R") > 0 then bad = .true
  if bad then do; skip = skip + 1; iterate; end
  /* the same world, written to the scratch directory */
  /* a fresh world: the virtual run has changed w (variables, directory) */
  w0 = .ShellWorld~fromContext(ctx)
  call rebuild scratch, w0
  realCmd = cmd~changestr("/srv/", scratch || "/srv/")~changestr("/backup", scratch || "/backup")
  pre = "export LC_ALL=C; cd '" || scratch || w0~cwd || "' 2>/dev/null;"
  do k over w0~env~allIndexes
    if wordpos(k, "HOME PATH IFS LC_ALL USER") > 0 then iterate
    pre = pre k || "='" || w0~env[k]~changestr("'", "'\''") || "';"
  end
  script = scratch || ".sh"
  call SysFileDelete script
  call lineout script, pre realCmd
  call lineout script
  /* the real interpreter for the world's dialect: bash, zsh (zsh -f: default
     options), bash 3.2.57 (ORACLE_BASH32; macOS /bin/bash), and bash 3.2 in
     POSIX mode for macOS /bin/sh */
  b32 = value("ORACLE_BASH32", , "ENVIRONMENT")
  if b32 == "" then b32 = "/home/claude/work/oracles/bash32/bin/bash"
  select
    when w~shell == "zsh" then interp = "zsh -f"
    when w~shell == "bash32" then interp = b32
    when w~shell == "sh32" then interp = b32 "--posix"
    otherwise interp = "bash"
  end
  address system interp script "> " || scratch || ".out 2> " || scratch || ".err; echo $? > " || scratch || ".rc"
  rout = charin(scratch || ".out", 1, chars(scratch || ".out")); call stream scratch || ".out", "c", "close"
  rerr = chars(scratch || ".err") > 0; call stream scratch || ".err", "c", "close"
  rst = linein(scratch || ".rc"); call stream scratch || ".rc", "c", "close"
  rout = rout~changestr(scratch, "")
  if rout == vout & rst = vst & rerr == verr then agree = agree + 1
  else do
    differ = differ + 1
    say "DIFFER" r["id"] "|" cmd
    say "   bash:    " show(rout) "rc" rst "stderr" rerr
    say "   virtual: " show(vout) "rc" vst "stderr" verr "|" vr~err~strip
  end
end
s~close
say "AGREE" agree "DIFFER" differ "SKIP" skip "of" n + skip
if differ = 0 & agree > 0 then do; say "PASS bash_oracle"; exit 0; end
say "FAIL bash_oracle"; exit 1

virtual: procedure
  use arg w, cmd
  signal on syntax name vfail
  return .ShellExec~new(w)~run(cmd)
vfail:
  c = condition("O")
  if c~hasIndex("ADDITIONAL") then if c["ADDITIONAL"]~items > 0 then return c["ADDITIONAL"][1]~string
  return c~at("MESSAGE")~string

show: procedure
  use arg t
  return "'" || t~changestr("0a"x, "\n")~changestr("00"x, "\0") || "'"

/* write the virtual world's /srv, /backup and /tmp trees under the scratch dir */
rebuild: procedure
  use arg scratch, w
  address system "rm -rf '" || scratch || "' && mkdir -p '" || scratch || "'"
  do p over .ShellPath~sortC(w~fs~allIndexes)
    if p~left(5) \== "/srv/" & p \== "/srv" & p~left(7) \== "/backup" then iterate
    nd = w~fs[p]
    target = scratch || p
    if nd["type"] == "d" then address system "mkdir -p '" || target || "'"
    else do
      address system "mkdir -p '" || filespec("location", target) || "'"
      st = .stream~new(target); st~open("write replace"); st~charout(nd["data"]); st~close
      address system "chmod" nd["mode"]~right(3) "'" || target || "'"
    end
  end
  return

::requires "ShellExec.cls"
::requires "SlamDecisionRun.cls"
