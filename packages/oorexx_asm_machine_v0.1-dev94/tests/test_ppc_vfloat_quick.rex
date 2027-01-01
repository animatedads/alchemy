/* test_ppc_vfloat_quick.rex - the vector floating point of the ppc64 chip on the short way against the general way, which is
 * the reference.  Architecture: Tom Dyer.  Code: Claude (Sonnet 5.6).  Random operands (usual numbers, and with them zeros of
 * both signs, denormalized numbers, infinities, NaNs, the ends of the range and ties), NJ on and off: after every step the
 * events of the two ways are the same.  Arguments: rounds (default 12), seed (default 1). */
numeric digits 25
parse arg rounds seed .
if rounds=="" then rounds=12; if seed=="" then seed=1
call random ,,seed
passed = 0; failed = 0
ops = .array~of("vaddfp 3,1,2", "vsubfp 3,1,2", "vmaddfp 3,1,4,2", "vnmsubfp 3,1,4,2", "vmaxfp 3,1,2", "vminfp 3,1,2", "vcmpeqfp 3,1,2", "vcmpgefp 3,1,2", "vcmpgtfp 3,1,2", "vcmpbfp 3,1,2", "vcfsx 3,2,@", "vcfux 3,2,@", "vctsxs 3,2,@", "vctuxs 3,2,@", "vrfin 3,2", "vrfiz 3,2", "vrfip 3,2", "vrfim 3,2", "vcmpeqfp. 3,1,2", "vcmpgefp. 3,1,2", "vcmpgtfp. 3,1,2", "vcmpbfp. 3,1,2")
steps = 0; differ = 0; first = ""
do round = 1 to rounds
  src = .array~new
  do o over ops; src~append(" " || o~changestr("@", random(0, 31))); end
  src~append(" blr")
  a = .AsmMachines~build("ppc64", src); b = .AsmMachines~build("ppc64", src); b~cpu~shortWay = .false
  nj = random(0, 1)
  va = vector(); vb = vector(); vc = vector()
  if random(0, 3) = 0 then vb = va
  do x over .array~of(a, b)
    c = x~cpu; c~set("VSCR", nj * 65536); c~set("K.VSCR", "1111")
    c~set("V1", va); c~set("K.V1", copies("1", 16)); c~set("V2", vb); c~set("K.V2", copies("1", 16)); c~set("V4", vc); c~set("K.V4", copies("1", 16))
  end
  do n = 1 to ops~items
    x = a~step; y = b~step
    if x \== y | \x then do; differ += 1; if first == "" then first = "stopped:" ops[n] how(a) how(b); leave; end
    steps += 1
    ca = a~tapeAt(a~steps)~changes; cb = b~tapeAt(b~steps)~changes; same = (ca~items = cb~items)
    if same then do i = 1 to ca~items by 4
      if ca[i]~class \== cb[i]~class | ca[i + 1] \== cb[i + 1] | ca[i + 2] \== cb[i + 2] | ca[i + 3] \== cb[i + 3] then do; same = .false; leave; end
    end
    if \same then do; differ += 1; if first == "" then first = ops[n] "nj" nj d2x(va, 32) d2x(vb, 32) d2x(vc, 32) "got" d2x(a~cpu~at("V3"), 32) "wants" d2x(b~cpu~at("V3"), 32); end
  end
  if a~cpu~at("V3") \== b~cpu~at("V3") | a~cpu~at("CR") \== b~cpu~at("CR") | a~cpu~at("VSCR") \== b~cpu~at("VSCR") then differ += 1
  taken = a~cpu~shortTaken
  do while a~back; end
  if a~steps \= 0 then differ += 1
end
call check "both ways give the same events, registers, CR6 and SAT:" steps "steps", differ = 0 & steps = rounds * ops~items, differ "differ; the first:" first
call check "the short way was taken", taken >= ops~items, taken
say passed "passed," failed "failed"
exit failed > 0
how: procedure
  use arg m
  if m~fault == .nil then return "-"
  return m~fault~code m~fault~message
vector: procedure
  numeric digits 45
  v = 0
  do 4; v = v * 4294967296 + single(); end
  return v
single: procedure                            /* a word: mostly usual numbers near each other */
  numeric digits 25
  s = random(0, 1) * 2147483648; f = random(0, 4095) * 2048 + random(0, 2047)
  select case random(0, 19)
    when 0 then return s
    when 1 then return s + f
    when 2 then return s + 2139095040
    when 3 then return s + 2139095040 + max(f, 1)
    when 4 then return s + 8388608 + random(0, 3)
    when 5 then return s + 2139095039 - random(0, 3)
    when 6 then return s + random(1, 254) * 8388608 + f
    when 7 then return s + random(126, 128) * 8388608 + random(0, 1) * 4194304
    when 8 then return s + random(150, 157) * 8388608 + f
    otherwise return s + random(115, 140) * 8388608 + f
  end
check: procedure expose passed failed
  if arg(2) then do; passed += 1; return; end
  failed += 1; say "FAILED" arg(1); if arg(3, "E") then say "   got:" arg(3); return
::requires "AsmMachines.cls"
