/* test_shell_script.rex -- four things that a script of a customer needs, reported by lane as400-platform (REQ-00016797):
 * the words after a script, read in a loop, functions, here-documents. In bash, zsh and the Korn shell of AIX.
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. Needs this package only.
 * The expected texts are what bash 5 prints for these lines; they were not run in a real shell beside this test.
 */
nl = "0a"x; tab = "09"x; passed = 0; failed = 0
do context over .array~of("Debian 12 with bash.", "macOS 15 with zsh.", "AIX 7.3 with ksh.")
  say context
  w = .ShellWorld~fromContext(context); x = .ShellExec~new(w)
  w~file("/tmp/list.txt", "alpha 1" || nl || "beta 2" || nl || "gamma 3" || nl, "0644")
  w~file("/tmp/s.sh", "echo got $1 and $2 of $#" || nl, "0755")
  call run "sh /tmp/s.sh A B; echo outer $#", "got A and B of 2|outer 0", 0
  call run "sh -c 'echo $1 $2' zero one two", "one two", 0
  call run "while read n c; do echo $c:$n; done < /tmp/list.txt", "1:alpha|2:beta|3:gamma", 0
  call run "read a < /tmp/list.txt; read b < /tmp/list.txt; echo $a/$b", "alpha 1/alpha 1", 0                    /* each < opens the file anew */
  call run "printf 'one\ntwo\n' | { read a; read b; echo $b $a; }", "two one", 0
  call run "{ read a; read b; read c; read d; echo $?; echo $c; } < /tmp/list.txt", "1|gamma 3", 0
  call run "greet() { echo hello $1; return 3; echo never; }; greet tom; echo st=$?", "hello tom|st=3", 0
  call run "f() { g $1; }; g() { echo in g $1; }; f deep; echo args=$#", "in g deep|args=0", 0
  call run "count() { n=0; while read l; do n=$((n+1)); done; echo $n; }; count < /tmp/list.txt", "3", 0
  call run "ok() { true; }; bad() { false; }; ok && echo yes; bad || echo no", "yes|no", 0
  call run "ls() { echo mine; }; ls /tmp", "mine", 0                                                             /* a function comes before a command */
  call run "cat <<EOF" || nl || "home is $HOME" || nl || 'a "quoted" word' || nl || "EOF" || nl || "echo after", "home is" w~env["HOME"] || '|a "quoted" word|after', 0
  call run "cat <<'EOF' | tr a-z A-Z" || nl || "keep $HOME as it is" || nl || "EOF", "KEEP $HOME AS IT IS", 0
  call run "x=5; cat <<-END" || nl || tab || "x is $x" || nl || tab || "END", "x is 5", 0
  call run "wc -l <<EOF | tr -d ' '" || nl || "1" || nl || "2" || nl || "EOF", "2", 0
  call run "cat > /tmp/made.txt <<EOF" || nl || "line one" || nl || "EOF" || nl || "cat /tmp/made.txt", "line one", 0
  if context~pos("AIX") = 0 then do
    call run "x=outer; f() { local x=inner y=2; echo $x $y; }; f; echo $x [$y]", "inner 2|outer []", 0
    call run "n=1; up() { local n; n=5; inner; echo up $n; }; inner() { echo inner $n; n=9; }; up; echo top $n", "inner 5|up 9|top 1", 0
  end
  if context~pos("AIX") = 0 then call run "function twice { echo $1 $1; }" || nl || "twice x", "x x", 0
  /* ~ is a home directory at the start of a word, and only there, and only unquoted (v0.1-dev49) */
  h = w~env["HOME"]
  call run "echo ~ ~/x '~' " || '"~"' || " a~b ~nobody12", h h || "/x ~ ~ a~b ~nobody12", 0
  call run "echo made > ~/t.txt; cat < ~/t.txt; cat $HOME/t.txt", "made|made", 0
  call run "y=~/z; echo $y", h || "/z", 0
  c = w~copy; call is "a copy of the machine has the functions", c~functions~hasIndex("greet"), .true
end
w = .ShellWorld~fromContext("Debian 12 with bash."); x = .ShellExec~new(w)
call run "return 2; echo here", "here|bash: return: can only `return' from a function or sourced script", 0
call run "loop() { loop; }; loop", "bash: loop: maximum function nesting level exceeded (100)", 1
call is "version", .ShellCursor~module_version, "0.1-dev49"
say passed "passed," failed "failed"
exit failed > 0
run: r = x~run(arg(1)); t = (r~out || r~err)~strip("T", "0a"x)~makeArray("0a"x)~makeString("L", "|")
  if t == arg(2) & r~status = arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED $" arg(1)~changeStr("0a"x, "\n"); say "   got:" t "["r~status"]"; say "   not:" arg(2) "["arg(3)"]"; return
is: if arg(2) == arg(3) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); say "   got:" arg(2); say "   not:" arg(3); return
::requires "ShellExec.cls"
