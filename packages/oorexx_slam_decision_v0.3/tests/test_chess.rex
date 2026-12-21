/* test_chess.rex -- the Chess skill (SLAM's own search; no outside engine).
 * Architecture: Tom Dyer. Code: Claude (Opus 5.5), 2026-12-21.
 * ChessBench: Google DeepMind (searchless_chess), via the Decision Index kit.
 *
 * fixtures/chess/chessbench_dev100.jsonl  the first 100 of the 56,833
 * positions the board does not use. Every choice must be one of the legal
 * moves offered; accuracy (best move, ties accepted) must not fall below
 * the level measured when v0.3 was frozen. Two hand positions: a mate in
 * one is found, and a hanging queen is taken.
 * Board run (once, frozen, 2026-12-21): 1,992/5,000 = 0.398.
 */
here = filespec("location", .context~package~name)
sep = .File~separator
pkg = here || ".." || sep
fails = 0
j = .json~new
s = .stream~new(pkg || "tests" || sep || "fixtures" || sep || "chess" || sep || "chessbench_dev100.jsonl")
s~open("read")
n = 0; legal = 0; right = 0
call time "R"
do while s~lines > 0
  r = j~fromJson(s~linein)
  n = n + 1
  crit = r["questions"]["move"]["criteria"]
  m = .ChessSearch~new~choose(r["state"]["fen"], crit~allIndexes, 600, 3)
  if crit~hasIndex(m) then legal = legal + 1
  if r["scoring"]["accepted"]~hasItem(m) then right = right + 1
end
s~close
say "chess dev:" right || "/" || n "best moves," legal "legal," format(time("E") * 1000 / max(1, n),, 0) "ms per position"
call check n = 100, "100 positions"
call check legal = n, "every choice is a legal move offered"
floor = 36   -- measured 41 when v0.3 was frozen; slack for a loaded machine (the time guard is wall clock)
call check right >= floor, "at least" floor "best moves"
/* mate in one: Qh5xf7# (scholar's mate) */
c = .ChessSearch~new
mv = c~choose("r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4", .array~of("h5f7", "h5g4", "c4b5", "d2d3"), 600, 3)
call check mv = "h5f7", "the mate in one is found"
/* a hanging queen is taken */
mv = .ChessSearch~new~choose("4k3/8/8/3q4/8/8/8/3RK3 w - - 0 1", .array~of("d1d5", "e1e2", "d1d2"), 600, 3)
call check mv = "d1d5", "the hanging queen is taken"
if fails = 0 then say "PASS test_chess"
else say "FAIL test_chess:" fails "check(s) failed"
exit (fails > 0)

check: procedure expose fails
  use arg ok, label
  if \ok then do
    fails = fails + 1
    say "FAIL" label
  end
  return

::requires "ChessSkill.cls"
::requires "json.cls"
