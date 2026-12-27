/* unit_starts.rex -- programs that start at the same moment do not wait for each other (DeskStart, 27 Dec 2026).
 * rexx unit_starts.rex [PLAIN]      PLAIN shows the fault that DeskStart goes round: ooRexx on its own.
 * Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse arg how .
if .DeskStart~before == "" then do; say "NOT RUN no bash here"; exit 0; end
rounds = 60; stuck = 0; wrong = 0
do i = 1 to rounds
  l = .array~new; do j = 1 to 4; l~append(.One~new(how)); end
  do x over l; x~run(i); end
  do 200 until ended(l); call SysSleep .01; end
  if \ended(l) then do; stuck = stuck + 1; address system "pkill -f 'sed s/^/[>]starts/'"; do 200 until ended(l); call SysSleep .01; end; end
  do x over l; if x~got \== ">starts" || i then wrong = wrong + 1; end
  if stuck = 3 then leave
end
if stuck = 0 & wrong = 0 then say "PASS" i - 1 "rounds of four at once, none stuck, every answer whole"; else say "FAIL" stuck "stuck," wrong "wrong, in" i "rounds"
out = .array~new; address system .DeskStart~line("sh -c 'exit 7'"); a = rc; address system .DeskStart~line("no-such-program-x") with error stem e.; b = rc
address system .DeskStart~line("printf '%s|' 'a b' 'it'\''s' '$HOME'") with output using (out)
if a = 7 & b \= 0 & out[1] == "a b|it's|$HOME|" then say "PASS its end code and its words arrive as they are"; else do; say "FAIL" a b out[1]; stuck = 1; end
exit stuck + wrong > 0
ended: procedure; use arg l; do x over l; if x~over = 0 then return .false; end; return .true
::class One
::attribute over unguarded
::attribute got unguarded
::method init; expose how; use arg how; self~over = 0; self~got = ""
::method run unguarded
  expose how; use arg i; reply
  line = "sed s/^/\>starts/"; if how \== "PLAIN" then line = .DeskStart~line(line)
  o = .array~new; address system line with input using (.array~of(i)) output using (o)
  self~got = o~makeString("L", " "); self~over = 1
::requires "DeskStart.cls"
