/* scene-test.rex -- OodScene3D, headless: ids, the command lines it queues, its faults.
 * Needs no ooDialog and no renderer.  Exit 0 when every check passes.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5).  CPL 1.0.
 * use: rexx scene-test.rex          (from the package directory) */
pass = 0
fail = 0
s = .OodScene3D~new
call check s~module_version == "0.1.0", "module_version answers 0.1.0"
call check s~module_lastChanged == "2026-12-13", "module_lastChanged answers 2026-12-13"
call check s~takeBatch == "", "a new scene has nothing queued"

b = s~box(1, 2, 3)
p = s~sphere(0.6)
red = s~material("LIT", 0.9, 0.1, 0.1)
n = s~node(b, red)
s~place(n, 1, 2, 3, 0, 30, 0, 2)
s~light(2, "point", 1, 1, 0.5, 0, 4, 0)
s~light(3, "off")
s~hide(n)
batch = s~takeBatch
lines = batch~makeArray("0a"x)
call check b == 1 & p == 2 & red == 3 & n == 4, "meshes, materials and nodes share one id counter"
call check lines~items == 8, "eight changes make eight lines"
call check lines[1] == "box 1 1 2 3", "box line"
call check lines[2] == "sphere 2 0.6 24 16", "sphere line with default segments"
call check lines[3] == "mat 3 lit 0.9 0.1 0.1 1 32", "material kind lowercased, alpha and shininess defaulted"
call check lines[4] == "node 4 1 3", "node line"
call check lines[5] == "trs 4 1 2 3 0 30 0 2 2 2", "one scale given is used for all three axes"
call check lines[6] == "light 2 point 1 1 0.5 0 4 0", "point light line"
call check lines[7] == "light 3 off", "light off line"
call check lines[8] == "show 4 0", "hide line"
call check s~takeBatch == "", "takeBatch empties the queue"

v = .array~of(0, 0, 0, 0, 0, 1,  1, 0, 0, 0, 0, 1,  0, 1, 0, 0, 0, 1)
i = .array~of(0, 1, 2)
m = s~mesh(v, i)
line = s~takeBatch
call check line~word(1) == "mesh" & line~word(2) == m & line~word(3) == 3 & line~word(4) == 3, "mesh header: id, 3 vertices, 3 indices"
call check line~words == 4 + 18 + 3, "mesh line carries every value"

call check raises("s~mesh(.array~of(1, 2, 3), .array~of(0, 1, 2))"), "vertices not in sixes are refused"
call check raises("s~mesh(v, .array~of(0, 1))"), "indices not in threes are refused"
call check raises("s~material('shiny', 1, 1, 1)"), "an unknown material kind is refused"
call check raises("s~matrix(4, .array~of(1, 2, 3))"), "a matrix of other than 16 numbers is refused"
call check s~takeBatch == "", "a refused call queues nothing"
call check s~present == "", "present with no viewport does nothing"
call check s~newViewId == 1 & s~newViewId == 2, "viewport ids count on their own"

say pass "passed," fail "failed"
if fail > 0 then exit 1
exit 0

check:
  use arg chkOk, chkWhat
  if chkOk then do
    pass = pass + 1
    say "PASS" chkWhat
  end
  else do
    fail = fail + 1
    say "FAIL" chkWhat
  end
  return

raises:
  use arg raiseExpr
  signal on syntax name raised
  interpret raiseExpr
  signal off syntax
  return .false
raised:
  say "  (expected) rc" rc "line" sigl "condition" condition("C") condition("D")
  return .true

::requires "src/ood3dScene.cls"
