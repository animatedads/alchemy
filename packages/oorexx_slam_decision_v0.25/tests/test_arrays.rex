/* test_arrays.rex -- shell arrays and substrings on the virtual shells, with
 * no real shell needed. Every expected value is what the real shell printed
 * (bash 5.2, bash 3.2.57, zsh 5.9) on 2026-12-21; bin/bash_oracle.rex runs
 * the same commands against them (fixtures shell_semantics, shell_dialects).
 * Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-21.
 */
nl = "0a"x
c = .array~new
/* dialect, command, expected stdout, expected status */
c~append(.array~of("", "a=(x y z); echo ${a[0]} ${a[1]} ${#a[@]} ${a[@]}", "x y 3 x y z" || nl, 0))
c~append(.array~of("", "a=(x 'y z' ''); printf '[%s]' ${a[@]}; echo; printf '[%s]' ""${a[@]}""; echo", "[x][y][z]" || nl || "[x][y z][]" || nl, 0))
c~append(.array~of("", "a=(x y z); echo ${a[-1]}", "z" || nl, 0))
c~append(.array~of("", "a=(x y z); a+=(w); a[1]=Q; echo ${a[@]} ${#a[@]}", "x Q z w 4" || nl, 0))
c~append(.array~of("", "a=(x y z); a[5]=k; echo ${#a[@]} ${!a[@]}", "4 0 1 2 5" || nl, 0))
c~append(.array~of("", "a=(x y z); unset a[1]; echo ${a[@]} ${#a[@]} ${!a[@]}", "x z 2 0 2" || nl, 0))
c~append(.array~of("", "a=(x y z w); echo ${a[@]:1:2}; echo ${a[@]:2}", "y z" || nl || "z w" || nl, 0))
c~append(.array~of("", "a=(x y z); echo ${a[2]} $a[2] ${#a}", "z x[2] 1" || nl, 0))
c~append(.array~of("", "y=abcdef; echo ${y:1:3} ${y:2} ${y: -2} ${y:1:-1}", "bcd cdef ef bcde" || nl, 0))
c~append(.array~of(" Shell is zsh.", "a=(x y z); echo ${a[0]} ${a[1]} ${#a[@]} ${a[@]}", "x 3 x y z" || nl, 0))
c~append(.array~of(" Shell is zsh.", "a=(x y z); echo $a; echo ${a[2]} $a[2] ${#a}", "x y z" || nl || "y y 3" || nl, 0))
c~append(.array~of(" Shell is zsh.", "a=(x 'y z' ''); printf '[%s]' ${a[@]}; echo", "[x][y z]" || nl, 0))
c~append(.array~of(" Shell is zsh.", "a=(x y z); a+=(w); a[1]=Q; echo ${a[@]} ${a[-1]}", "Q y z w w" || nl, 0))
c~append(.array~of(" Shell is zsh.", "a=(x y z); a[0]=q; echo no", "", 1))
c~append(.array~of(" Shell is bash 3.2.", "a=(x y z); a+=(w); echo ${#a[@]} ${a[3]}", "4 w" || nl, 0))
c~append(.array~of(" Shell is bash 3.2.", "mapfile -t a < /dev/null; echo st $?", "st 127" || nl, 0))
c~append(.array~of(" Shell is bash 3.2.", "declare -A m; echo st $?", "st 2" || nl, 0))
fails = 0
do x over c
  w = .ShellWorld~fromContext("Working directory is /srv/t." || x[1])
  r = .ShellExec~new(w)~run(x[2])
  if r~out \== x[3] | r~status \= x[4] then do
    fails = fails + 1
    say "FAIL" x[1] x[2] "| got" r~out~changestr(nl, "|") "status" r~status r~err~changestr(nl, " ")
  end
end
/* what is not modelled must say so, not answer */
do cmd over .array~of("declare -A m", "local q=1", "a=(x); a[-1]=y")
  if \refuses(cmd) then do; fails = fails + 1; say "FAIL answered an unmodelled command:" cmd; end
end
if fails = 0 then say "PASS test_arrays:" c~items + 3 "cases"
else say "FAIL test_arrays" fails
exit fails > 0
::requires "ShellExec.cls"

::routine refuses
  use strict arg cmd
  w = .ShellWorld~fromContext("Working directory is /srv/t.")
  signal on syntax name refused
  r = .ShellExec~new(w)~run(cmd)
  return .false
refused:
  return .true
