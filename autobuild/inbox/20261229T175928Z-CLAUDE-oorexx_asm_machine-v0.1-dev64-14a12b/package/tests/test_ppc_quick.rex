/* test_ppc_quick.rex - the short way of the ppc64 chip against the general way, which is the reference.
 * Two machines run the same program side by side, one on each way.  After every step the events of the two are compared:
 * which module, which key, the old value and the new one, in their order.  So the tape, a step back and the state are the same.
 * The programs are those of three other tests (C with musl); their bytes are read from those files, so that they stand in the
 * package once.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2). */
passed = 0; failed = 0
here = .context~package~name; here = here~left(here~lastPos("/"))
call pair "test_libc.rex", .array~of("hello", "/nowhere"), 12000, "a C program: printf, malloc, getenv, a file that is not there"
call pair "test_host_gifts.rex", .array~of("host"), 12000, "getrandom, clock_gettime, getuid"
call pair "test_libc_float.rex", .array~of("fp", "12.5"), 9000, "arithmetic on double and float, printf with %f"
call pair "test_jump.rex", .array~of("jump"), 6000, "setjmp and longjmp: calls, returns, a return that leaves several calls"
say "the short way can be turned off, and a sprint takes it too"
elf = bytesOf("test_host_gifts.rex")
a = machine(elf, .array~of("host")); how = a~sprint(3000000); b = machine(elf, .array~of("host")); b~cpu~shortWay = .false; hb = b~sprint(3000000)
call check "a sprint on each way: the same end, the same output, the same registers", how == "EXITED" & hb == "EXITED" & a~environment~output == b~environment~output & state(a) == state(b), how hb
call check "the general way took no short way, the short way most", b~cpu~shortTaken = 0 & a~cpu~shortTaken > a~steps * 0.8, b~cpu~shortTaken a~cpu~shortTaken a~steps
say "what is not plain goes the general way"
m = .AsmMachines~build("ppc64", .array~of(" add r3,r4,r5", " blr")); how = m~run(10)
call check "a register that was never given a value: the result has none, and the short way was not taken for it (for the return it was)", how == "RETURNED" & m~cpu~register("R3")[2] == "00000000" & m~cpu~shortTaken = 1, how m~cpu~register("R3")[2] m~cpu~shortTaken
m = .AsmMachines~build("ppc64", .array~of(" li r3,5", " li r4,7", " add r3,r3,r4", " cmpdi r3,12", " beq out", " li r3,0", "out: blr")); how = m~run(20)
call check "known registers: the short way, and the right answer", how == "RETURNED" & m~cpu~register("R3")[1] = 12 & m~cpu~shortTaken = 6, how m~cpu~register("R3")[1] m~cpu~shortTaken
n = m~steps; do while m~back; end
call check "every step of the short way is taken back", m~steps = 0 & m~cpu~register("R3")[2] == "00000000", m~steps m~cpu~register("R3")[2]
m = .AsmMachines~build("ppc64", .array~of(" li r4,1", " ld r3,0(r4)", " blr")); how = m~run(10)
call check "a load from a place where no memory is: refused as before", how == "REFUSED" & m~fault~code == "UNMAPPED_ADDRESS", how
m = .AsmMachines~build("ppc64", .array~of(" li r3,9", " std r3,-8(r1)", " ld r4,-8(r1)", " ld r5,-16(r1)", " cmpdi r5,0", " blr")); how = m~run(10)
call check "a store and a load on the stack; a load of bytes that nobody wrote has no value, and to compare it is refused", how == "REFUSED" & m~fault~code == "UNINITIALISED" & m~cpu~register("R4")[1] = 9, how
say passed "passed," failed "failed"
exit failed > 0
pair: procedure expose passed failed here
  use arg file, arguments, limit, what
  elf = bytesOf(file); a = machine(elf, arguments); b = machine(elf, arguments); b~cpu~shortWay = .false
  n = 0; bad = 0; first = ""
  do while n < limit
    x = a~step; y = b~step
    if x \== y then do; bad += 1; first = "one stopped and the other not, at step" n; leave; end
    if \x then leave
    n += 1; ca = a~tapeAt(a~steps)~changes; cb = b~tapeAt(b~steps)~changes; same = (ca~items = cb~items)
    if same then do i = 1 to ca~items by 4
      if ca[i]~class \== cb[i]~class | ca[i + 1] \== cb[i + 1] | \alike(ca[i + 2], cb[i + 2]) | \alike(ca[i + 3], cb[i + 3]) then do; same = .false; leave; end
    end
    if \same then do; bad += 1; if first == "" then first = "step" n a~tapeAt(a~steps)~instruction~text; end
  end
  call check what": the events of" n "steps are the same on both ways (" || a~cpu~shortTaken "went the short way)", bad = 0 & n > 1000 & a~cpu~shortTaken > n % 2 & state(a) == state(b), bad "differ; the first:" first
  return
alike: procedure
  use arg x, y
  if x == .nil | y == .nil then return x == y
  if x~isA(.String) & y~isA(.String) then return x == y
  return x~class == y~class
state: procedure                             /* every register with its marks, and the bits of CR */
  use arg m
  c = m~cpu; t = c~pc c~at("K.CR.BITS")
  do r over c~registerNames; v = c~register(r); t = t v[1] v[2]; end
  return t
bytesOf: procedure expose here               /* the program that stands at the end of another test, behind ::resource elf */
  use arg file
  s = .stream~new(here || file); l = s~arrayIn; s~close; t = ""; in = .false
  do x over l
    if x~strip == "::resource elf" then do; in = .true; iterate; end
    if in then do; if x~left(5) == "::END" then leave; t = t || x~strip; end
  end
  return x2c(t)
machine: procedure
  use arg elf, arguments
  return .AsmMachines~machineFor(.AsmMachines~newCpu("ppc64"), .AsmElf~read(elf, ""), "", "paged", 100, arguments, .array~new)
check: procedure expose passed failed
  if arg(2) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); if arg(3, "E") then say "   got:" arg(3); return
::requires "AsmMachines.cls"
::requires "AsmElf.cls"
