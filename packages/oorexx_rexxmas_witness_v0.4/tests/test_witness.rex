/* test_witness.rex -- every verdict, with a stand-in interpreter and kept
 *  answers; the generators; and, where gcc and clang are installed, the
 *  compilers themselves. Architecture: Tom Dyer. Code: Claude (Opus 5.6). */
parse source . . me
here = me~left(me~lastPos("/")); bad = 0; n = 0
want = .directory~of(("agree", "AGREE"), ("agree_modulo", "AGREE"), ("wrong_status", "WRONG"), ("wrong_output", "WRONG"), ("missed", "MISSED"), ("named", "NAMED"), ("not_there", "NOT_THERE"), ("not_there_ub", "NOT_THERE"), ("read", "READ"), ("broke", "BROKE"), ("no_witness", "NO_WITNESS"))
tmp = SysTempFileName("/tmp/rw-test-?????"); run = .RwRun~new(tmp); null = .LogNullLogger~instance
do k over want~allIndexes~sort
  f = here"cases/"k~lower || ".c"
  r = run~judge(null, k, .RwRun~kept(f".expected"), here"../adapters/c.rex", here"fake", f)
  call check k, r["verdict"], want[k]
end
call SysMkDir tmp"/two"; call SysMkDir tmp"/two/src"          /* an old copy beside src is not the one to test */
.RwRun~write(tmp"/two/src/CInterpreter.cls", .RwRun~read(here"fake/src/CInterpreter.cls"))
.RwRun~write(tmp"/two/CInterpreter.cls", "::class CEngine public" || "0a"x || "::method run" || "0a"x || "  return 99" || "0a"x || "::attribute output" || "0a"x)
call check "src is what is loaded", run~loaded(here"../adapters/c.rex", tmp"/two")[1], qualify(tmp"/two/src/CInterpreter.cls")
call check "and judged", run~judge(null, "agree", .RwRun~kept(here"cases/agree.c.expected"), here"../adapters/c.rex", tmp"/two", here"cases/agree.c")["verdict"], "AGREE"
call SysFileDelete tmp"/two/src/CInterpreter.cls"; call SysFileDelete tmp"/two/CInterpreter.cls"; call SysRmDir tmp"/two/src"; call SysRmDir tmp"/two"
run~seconds = 2
.RwRun~write(tmp"/hang.c", "/* fake hang 0 */ int main(){return 0;}")
r = run~judge(null, "hang", .RwRun~answer("RETURN"), here"../adapters/c.rex", here"fake", tmp"/hang.c")
call check "hang", r["verdict"], "BROKE"
run~seconds = 20
do g over .array~of("INT", "TYPED")
  a = .RwGenerate~new(g, 5)~program
  call check g "repeats", .RwGenerate~new(g, 5)~program == a, 1
  call check g "seeds differ", .RwGenerate~new(g, 6)~program == a, 0
end
plain = ""; do s = 1 to 30; plain = plain || .RwGenerate~new("TYPED", s, .false)~program; end
call check "live", .RwGenerate~new("INT", 5, .true, .false, .true)~program~pos("volatile") > 0, 1
call check "no suffixes", plain~pos("5UL") + plain~pos("3u"), 0
a = .RwRun~answer("RETURN", 7, "x" || "0900"x || "y" || "0a"x); .RwRun~keep(tmp"/k", a); b = .RwRun~kept(tmp"/k")
call check "kept output", b["output"] == a["output"] & b["status"] = 7, 1
address system "command -v gcc && command -v clang" with output stem o. error stem e.
if rc = 0 then do
  call native "int main(){return 300;}", "RETURN 44"
  call native "int main(){int a[2]={1,2}; int i=2; return a[i];}", "REFUSE 0"
  call native "int main(){int x; if(x>3) return 1; return 0;}", "REFUSE 0"
  call native "int main(){return y;}", "NONE 0"
  s = "#include <stdio.h>" || "0a"x || "int main(){" || "0a"x || "/* fake return 1 */" || "0a"x || "int a=1;" || "0a"x || "int b=2;" || "0a"x || "return a-1;" || "0a"x || "}"
  small = run~shrink(here"../adapters/c.rex", here"fake", s, "WRONG", ".c")
  call check "shrink", small~pos("int b") = 0 & small~pos("main") > 0, 1
end
else say "gcc or clang is not here: 5 checks left out"
machine = value("RW_MACHINE", , "ENVIRONMENT")
if machine == "" then machine = value("ALCHEMY_REPO_ROOT", , "ENVIRONMENT")"/packages/oorexx_asm_machine_v0.1-dev1"
address system "command -v gcc" with output stem o. error stem e.
if rc = 0 & SysFileExists(machine"/src/AsmMachines.cls") then do
  s = "#include <stdio.h>" || "0a"x || "static int g = 7; int z; int main(){ long a = -5; printf(""%ld %lu %s %d\n"", a, (unsigned long)a, ""hi"", g + z); return 300; }" || "0a"x
  .RwRun~write(tmp"/m.c", s)
  a = run~interpreter(here"../adapters/machine.rex", machine, tmp"/m.c", "gcc -O0")
  call check "machine code", a["kind"] a["status"] a["output"], "RETURN 44 -5 18446744073709551611 hi 7" || "0a"x
end
else say "gcc or oorexx_asm_machine is not here: 1 check left out"
address system "rm -rf" tmp
say (n - bad) "of" n "checks right"
exit bad > 0
native:
  .RwRun~write(tmp"/n.c", arg(1) || "0a"x); x = run~native(tmp"/n.c")
  call check "native" arg(1), x["kind"] x["status"], arg(2)
  return
check:
  n = n + 1
  if arg(2) \== arg(3) then do; bad = bad + 1; say "WRONG" arg(1) || ": wanted" arg(3) "and got" arg(2); end
  return
::requires "RwGenerate.cls"
::requires "RwWitness.cls"
