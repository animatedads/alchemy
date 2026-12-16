/* qualify_ga.rex WORKDIR -- rexxos_umi_ga dev1.1: the GA personality qualified as a µMI, natively and in QEMU.
   Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Harness: Claude (Opus 5.5), 15 Dec 2026.

   For each execution column (UMI_ACCELS, default "native tcg kvm"):
     correctness  ten invocations over the ABI 2 banks: five completed jobs whose outputs must be byte-identical
                  (and digest-identical) to the same ga_core.o on the host and to the independent C model; exact
                  replay; five refusals that leave Bulk OUT clear.
     timing       one fixed job (OneMax P=200 L=512, one elite, 200 generations, seed 7: 40,000 evaluations) five times,
                  measured in separate parts: input SHA-256, envelope processing, pure engine, output SHA-256,
                  transport and completion, and the complete lifecycle.  Guest parts come from the guest's TSC
                  stamps (UP+0x800), converted at the host TSC rate and checked against the parent's clock.
     memory       (QEMU columns) the baseline's method: four concurrent µMIs, readiness barrier, two waves, total
                  and per-µMI PSS at waiting and completed-held.
   native = the same objects as a host process on the same bank files (tests/host/ga_native_umi.c).
   KVM unavailable is recorded as unavailable, not as a failure, unless UMI_REQUIRE_KVM=1.
   Every digest: crypto on the Foreign Runtime, evidence checked (ga_digest.cls).  Progress: oorexx_logging.
   Environment: UMI_QEMU, UMI_BIOS, UMI_PRELOAD, GA_HOST, GA_NATIVE, UMI_ACCELS, UMI_REQUIRE_KVM, UMI_PLATFORM. */
parse arg work .
if work == "" then do
  say "usage: rexx qualify_ga.rex WORKDIR"
  exit 2
end
q = .GaQualification~new(work)
exit q~run

::class GaQualification
::method module_version class
  return "0.1-dev1.1"
::method module_lastChanged class
  return "2026-12-15"
::attribute work
::attribute log
::attribute digest
::attribute tscHz
::attribute qemu
::attribute bios
::attribute preload
::attribute nativeBin

::method init
  expose work pass fail hostCache rows memRows
  use strict arg work
  pass = 0; fail = 0
  hostCache = .table~new
  rows = .array~new; memRows = .array~new

::method run
  expose work log digest tscHz qemu bios preload nativeBin host pass fail rows memRows platform
  numeric digits 30
  log = .GaProgress~for(self, "run", "rexxos_umi_ga-qualification")
  log~log(.Log~INFO, "rexxos_umi_ga 0.1-dev1.1 qualification; GaJob" .GaJob~module_version)
  signal on syntax name broken
  digest = .GaDigest~new
  self~check(digest~bytes("rexxos_umi_ga builtin fitness GA.ONEMAX v1") == "66951bc8b841435147a5ee5655d2c857b5531d196311348738deb2ac7c20dfc8", -
    "the built-in fitness identity, digested by crypto on the Foreign Runtime (foreign.openssl.crypto, evidence checked)")
  host = value("GA_HOST",,"ENVIRONMENT"); nativeBin = value("GA_NATIVE",,"ENVIRONMENT")
  bios = value("UMI_BIOS",,"ENVIRONMENT"); preload = value("UMI_PRELOAD",,"ENVIRONMENT")
  qemu = value("UMI_QEMU",,"ENVIRONMENT")
  if qemu == "" then qemu = "qemu-system-x86_64"
  platform = value("UMI_PLATFORM",,"ENVIRONMENT")
  if platform == "" then platform = qemu
  accels = value("UMI_ACCELS",,"ENVIRONMENT")
  if accels == "" then accels = "native tcg kvm"
  requireKvm = value("UMI_REQUIRE_KVM",,"ENVIRONMENT") == "1"
  call SysMkDir work
  address system nativeBin "--tsc-hz" with output stem t.
  tscHz = t.1
  log~log(.Log~INFO, "platform:" platform"; host TSC" format(tscHz / 1e6, , 1) "MHz (calibrated against CLOCK_MONOTONIC_RAW); polling every 1 ms")
  do acc over accels~makeArray(" ")
    if acc == "kvm" then do
      address system "test -r /dev/kvm -a -w /dev/kvm"
      if rc \= 0 then do
        if requireKvm then self~check(.false, "KVM required (UMI_REQUIRE_KVM=1) but /dev/kvm is not usable here")
        else log~log(.Log~INFO, "KVM: unavailable on this host (no usable /dev/kvm) - recorded as unavailable, not failed")
        rows~append(.array~of("kvm", "unavailable"))
        iterate
      end
    end
    log~log(.Log~INFO, "==== column" acc)
    self~correctness(acc)
    self~timing(acc)
    if acc \== "native" then self~memory(acc)
  end
finish:
  self~report
  log~log(.Log~INFO, "RESULT pass="pass "fail="fail)
  return fail > 0
broken:
  c = condition("O")
  say "harness error" c["CODE"] c["MESSAGE"] "line" sigl "rc="rc "condition" condition("C") condition("D")
  fail = fail + 1
  signal finish

/* ---------------------------------------------------------------------------------------------------------------- */
::method correctness
  expose log
  use strict arg acc
  u = .GaUmi~new(self, acc, "c-"acc)
  if \self~startReady(u) then return
  j1 = .GaJob~new("J1.GA.ONEMAX"); j1~returnPopulation = .true
  out1 = self~okRun(u, 1, j1, "OneMax P=100 L=256, 50 generations, population returned")
  bad = .GaJob~new("J1.GA.ONEMAX"); bad~populationSize = 1
  self~refusedRun(u, 2, bad~blob, "J1.GA.ONEMAX", "", "", "GA REFUSED reason=3 INVALID_CONFIGURATION detail=80", "a refused configuration (P=1)")
  self~check(u~peekUp(x2d(200000), max(length(out1), 1)) == copies("00"x, max(length(out1), 1)), acc": the refused job cleared Bulk OUT")
  self~refusedRun(u, 3, j1~blob, "J1.GA.ONEMAX", "GA.TWOMAX", "", "GA REFUSED reason=8 INVALID_EXECUTABLE_MODULE detail=0 entry", "an unknown entry")
  self~refusedRun(u, 4, j1~blob, "J1.GA.ONEMAX", "", copies("ab", 32), "GA REFUSED reason=8 INVALID_EXECUTABLE_MODULE detail=1 pkg_sha256", "a package that is not the built-in fitness")
  self~refusedRun(u, 5, j1~blob, "J1.GA.ONEMAX", "", "", "GA REFUSED envelope (umi_mail::parse)", "a malformed envelope (duplicate key)", "DUPLICATE")
  self~refusedRun(u, 6, j1~blob, "J1.GA.ONEMAX", "", "", "GA REFUSED reason=20 UNSUPPORTED_IN_THIS_RELEASE detail=0 LOAD (fitness modules are dev2)", "op=LOAD", "LOAD")
  j7 = self~optimumJob
  out7 = self~okRun(u, 7, j7, "OneMax P=200 L=512 to the optimum")
  if out7 \== "" then do
    o = .GaOutput~new(out7)
    self~check(o~bestFitness = 512 & o~termination = 4, acc": the optimum was reached:" o~generations "generations," o~evaluations "evaluations")
  end
  if out1 \== "" then do
    j8 = .GaJob~new("J8.GA.POP"); j8~generationLimit = 10; j8~population = .GaOutput~new(out1)~population; j8~returnPopulation = .true
    out8 = self~okRun(u, 8, j8, "run 1's population supplied as the initial population")
  end
  out9 = self~okRun(u, 9, j1, "run 1 again (exact replay)")
  self~check(out9 == out1 & out1 \== "", acc": replay: run 9's output is byte-identical to run 1's")
  big = .GaJob~new("J1.GA.ONEMAX"); big~populationSize = 16777216; big~genomeLength = 16777216
  self~refusedRun(u, 10, big~blob, "J1.GA.ONEMAX", "", "", "GA REFUSED reason=6 ARENA_EXHAUSTION detail=168", "2^24 x 2^24 bits (refused, never truncated)")
  self~check(pos("GA FAULT", u~console) = 0, acc": the µMI reported no fault")
  if acc \== "native" then self~check(u~downHeldReadOnly, acc": QEMU itself holds DOWN read-only")
  else self~check(u~downHeldReadOnly, acc": the native process holds DOWN read-only")
  do l over u~console~makeArray("0a"x)
    if l~strip \== "" then log~log(.Log~INFO, "  "acc"|" l~strip)
  end
  u~stop

::method optimumJob
  j = .GaJob~new("J7.GA.ONEMAX512")
  j~populationSize = 200; j~genomeLength = 512; j~mutationRate = 2**31 % 512
  j~policy = 5; j~generationLimit = 2000; j~target = 512; j~statisticsInterval = 0; j~seed = 1
  return j

::method timingJob                      -- identical in every column: 200 + 200 x 199 = 40,000 evaluations
  j = .GaJob~new("JT.GA.TIMING")
  j~populationSize = 200; j~genomeLength = 512; j~mutationRate = 2**31 % 512; j~elites = 1
  j~policy = 1; j~generationLimit = 200; j~statisticsInterval = 0; j~seed = 7
  return j

/* ---------------------------------------------------------------------------------------------------------------- */
::method timing
  expose log rows tscHz
  use strict arg acc
  u = .GaUmi~new(self, acc, "t-"acc)
  if \self~startReady(u) then return
  waiting = u~pss
  job = self~timingJob
  samples = .array~new
  do i = 1 to 5
    m = self~measuredRun(u, i, job)
    if m == .nil then leave
    samples~append(m)
  end
  held = u~pss
  u~stop
  if samples~items < 5 then return
  row = .array~of(acc)
  do key over .array~of("shaIn", "envelope", "engine", "shaOut", "transport", "lifecycle")
    vals = .array~new
    do s over samples
      vals~append(s[key])
    end
    row~append(self~median(vals) "("self~minimum(vals)")")
  end
  row~append(samples[1]["evaluations"])
  row~append(waiting)
  row~append(held)
  rows~append(row)
  log~log(.Log~INFO, acc": median of 5 (minimum) - input SHA-256" row[2] "ms, envelope" row[3] "ms, engine" row[4] "ms, output SHA-256" row[5] "ms, transport" row[6] "ms, lifecycle" row[7] "ms")

/* one timed invocation; returns a table of milliseconds, or .nil */
::method measuredRun
  expose log digest tscHz
  use strict arg u, inv, job
  numeric digits 30
  args = job~blob
  t0 = .DateTime~new
  argsSha = digest~bytes(args)
  t1 = .DateTime~new
  env = self~envelope(inv, args, job~job, argsSha)
  tp = u~publish(inv, args, env)
  if \u~waitDone(inv, 600) then do
    self~check(.false, u~kind": timing run" inv "did not complete")
    return .nil
  end
  tc = .DateTime~new
  r = u~collect(inv)
  out = u~peekUp(x2d(200000), r~out_len)
  t2 = .DateTime~new
  outSha = digest~bytes(out)
  t3 = .DateTime~new
  ok = r~status == "OK" & out == self~hostOutput(args, job~job, "")
  if inv = 1 then self~check(ok, u~kind": timing job output byte-identical to the host engine ("r~msg")")
  tim = r~timing
  if tim == .nil then do
    self~check(.false, u~kind": no diagnostics line for timing run" inv)
    return .nil
  end
  m = .table~new
  toMs = 1000 / tscHz
  m["shaIn"] = (t1 - t0)~totalMicroseconds / 1000
  m["shaOut"] = (t3 - t2)~totalMicroseconds / 1000
  m["engine"] = (tim["ENGINE_DONE"] - tim["ADMITTED"]) * toMs
  m["envelope"] = ((tim["ADMITTED"] - tim["SEEN"]) + (tim["PUBLISHED"] - tim["ENGINE_DONE"])) * toMs
  guestSpan = (tim["PUBLISHED"] - tim["SEEN"]) * toMs
  wall = (tc - tp)~totalMicroseconds / 1000
  m["transport"] = wall - guestSpan
  m["lifecycle"] = (t3 - t0)~totalMicroseconds / 1000
  m["evaluations"] = .GaOutput~new(out)~evaluations
  /* the conversion must agree with the parent's own clock: the guest's span lies inside the parent's */
  if guestSpan > wall + 0.25 then self~check(.false, u~kind": guest TSC span" format(guestSpan, , 3) "ms exceeds the parent's" format(wall, , 3) "ms: TSC rate assumption fails")
  else if inv = 1 then self~check(.true, u~kind": guest TSC span" format(guestSpan, , 3) "ms lies within the parent's" format(wall, , 3) "ms (TSC conversion consistent)")
  return m

::method median
  use strict arg vals
  s = vals~sortWith(.NumericComparator~new)
  return format(s[(s~items + 1) % 2], , 3)

::method minimum
  use strict arg vals
  s = vals~sortWith(.NumericComparator~new)
  return format(s[1], , 3)

/* ---------------------------------------------------------------------------------------------------------------- */
::method memory                          -- the baseline's method: 4 µMIs, readiness barrier, two waves
  expose log memRows
  use strict arg acc
  numeric digits 30
  umis = .array~new
  do i = 1 to 4
    umis~append(.GaUmi~new(self, acc, "m-"acc"-"i))
  end
  do u over umis
    u~start
  end
  allReady = .true
  do u over umis
    if \u~waitReady(120) then allReady = .false
  end
  self~check(allReady, acc": four concurrent GA µMIs reached READY (barrier)")
  if \allReady then do
    do u over umis
      u~stop
    end
    return
  end
  row = .array~of(acc)
  ok = .true
  do wave = 1 to 2
    row~append(self~pssTotal(umis))                                  -- waiting
    jobs = .array~new
    do i = 1 to 4
      j = .GaJob~new("JW"wave"."i); j~seed = 100 * wave + i; j~generationLimit = 40
      jobs~append(j)
      e = self~envelope(wave, j~blob, j~job, self~digest~bytes(j~blob))
      umis[i]~publish(wave, j~blob, e)
    end
    do i = 1 to 4
      if \umis[i]~waitDone(wave, 300) then ok = .false
      else do
        r = umis[i]~collect(wave)
        out = umis[i]~peekUp(x2d(200000), r~out_len)
        if r~status \== "OK" | out \== self~hostOutput(jobs[i]~blob, jobs[i]~job, "") then ok = .false
      end
    end
    row~append(self~pssTotal(umis))                                  -- completed-held
  end
  self~check(ok, acc": 8/8 jobs over two waves of four, each output byte-identical to the host engine")
  memRows~append(row)
  log~log(.Log~INFO, acc": PSS total, four µMIs - wave 1 waiting" row[2] "MiB, completed-held" row[3] "MiB; wave 2 waiting" row[4] "MiB, completed-held" row[5] "MiB")
  do u over umis
    u~stop
  end

::method pssTotal
  use strict arg umis
  numeric digits 30
  kb = 0
  do u over umis
    kb = kb + u~pssKb
  end
  return format(kb / 1024, , 2)

/* ---------------------------------------------------------------------------------------------------------------- */
::method startReady
  expose log
  use strict arg u
  u~start
  ok = u~waitReady(120)
  self~check(ok, u~kind": the GA personality reported READY (boot-to-READY" u~bootMs "ms)")
  if ok then self~check(pos("personality=rexxos_umi_ga v=0.1-dev1.1", u~peekUp(0, 200)) > 0, u~kind": readiness in UP: the witness's line, then the personality line")
  else u~stop
  return ok

::method okRun
  expose log
  use strict arg u, inv, job, what
  args = job~blob
  log~log(.Log~INFO, u~kind "run" inv":" what)
  r = self~invoke(u, inv, args, job~job)
  ok = r~status == "OK"
  self~check(ok, u~kind "run" inv "OK:" r~msg)
  if \ok then return ""
  out = u~peekUp(x2d(200000), r~out_len)
  self~check(r~steps = .GaOutput~new(out)~generations, u~kind "run" inv": steps = the generations in GA.STATUS")
  hostEngine = self~hostOutput(args, job~job, "")
  hostModel = self~hostOutput(args, job~job, "model")
  self~check(out == hostEngine & out == hostModel, u~kind "run" inv": output byte-identical to the host engine and the C model (" || length(out) "bytes)")
  self~check(self~digest~bytes(out) == self~digest~bytes(hostEngine), u~kind "run" inv": and digest-identical (SHA-256 on the Foreign Runtime)")
  return out

::method refusedRun
  expose log
  use strict arg u, inv, args, jobName, entry, pkg, expectMsg, what, variant = ""
  log~log(.Log~INFO, u~kind "run" inv":" what)
  r = self~invoke(u, inv, args, jobName, entry, pkg, variant)
  self~check(r~status == "REFUSED" & r~msg == expectMsg & r~out_len = 0 & r~steps = 0, u~kind "run" inv "REFUSED:" r~msg)

::method invoke
  expose digest
  use strict arg u, inv, args, jobName, entry = "", pkg = "", variant = ""
  e = self~envelope(inv, args, jobName, digest~bytes(args), entry, pkg, variant)
  u~publish(inv, args, e)
  if \u~waitDone(inv, 600) then do
    r = .directory~new
    r~status = "TIMEOUT"; r~msg = "no completion"; r~out_len = 0; r~steps = 0
    return r
  end
  return u~collect(inv)

::method envelope
  use strict arg inv, args, jobName, argsSha, entry = "", pkg = "", variant = ""
  if entry == "" then entry = "GA.ONEMAX"
  if pkg == "" then pkg = "66951bc8b841435147a5ee5655d2c857b5531d196311348738deb2ac7c20dfc8"
  nl = "0a"x
  if variant == "LOAD" then
    return "v=1"nl"gen=1"nl"inv="inv||nl"op=LOAD"nl"pkg_sha256="pkg||nl"pkg_off=0"nl"pkg_len="length(args)||nl
  e = "v=1"nl"gen=1"nl"inv="inv||nl"op=RUN"nl"pkg_sha256="pkg||nl"entry="entry||nl"job="jobName||nl ,
    || "step=0"nl"attempt=1"nl"args_off=0"nl"args_len="length(args)||nl"args_sha256="argsSha||nl ,
    || "deadline_ms=600000"nl"keys="nl
  if variant == "DUPLICATE" then e = e || "step=0"nl
  return e

::method hostOutput                     -- ga_host on the same args: the engine ("") or the model ("model"); cached
  expose work hostCache
  use strict arg args, jobName, mode
  key = args || "|" || jobName || "|" || mode
  if hostCache~hasIndex(key) then return hostCache[key]
  f = work"/host-"hostCache~items".bin"
  s = .stream~new(f); ignore = s~open("write replace"); ignore = s~charout(args); ignore = s~close
  o = f".out"
  address system value("GA_HOST",,"ENVIRONMENT") "'"f"' '"o"' '"jobName"'" mode with output stem r.
  out = "<ga_host failed>"
  if r.0 >= 1 then do
    if r.1~word(1) = 0 then do
      s = .stream~new(o); ignore = s~open("read"); out = s~charin(1, s~chars); ignore = s~close
    end
    else out = "<refused" r.1">"
  end
  hostCache[key] = out
  return out

::method check
  expose log pass fail
  use strict arg ok, what
  if ok then do
    pass = pass + 1
    log~log(.Log~INFO, "PASS" what)
  end
  else do
    fail = fail + 1
    log~log(.Log~INFO, "FAIL" what)
  end

::method report
  expose work log rows memRows platform tscHz
  lines = .array~new
  lines~append("Timing, ms: median of 5 (minimum). One job in every column: OneMax P=200 L=512, one elite, 200 generations, seed 7.")
  lines~append("Platform:" platform"; host TSC" format(tscHz / 1e6, , 1) "MHz; parent polls every 1 ms.")
  lines~append("")
  lines~append("| ms | input SHA-256 | envelope | pure engine | output SHA-256 | transport + completion | lifecycle | evaluations | PSS ready MiB | PSS held MiB |")
  lines~append("|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
  do r over rows
    if r[2] == "unavailable" then lines~append("|" r[1] "| unavailable on this host (not a failure) |||||||||")
    else lines~append("|" r[1] "|" r[2] "|" r[3] "|" r[4] "|" r[5] "|" r[6] "|" r[7] "|" r[8] "|" r[9] "|" r[10] "|")
  end
  lines~append("")
  lines~append("Memory, the baseline's method: four concurrent µMIs, readiness barrier, two waves of four jobs (whole QEMU processes' PSS, MiB).")
  lines~append("")
  lines~append("| | wave 1 waiting | wave 1 completed-held | wave 2 waiting | wave 2 completed-held | per µMI waiting | per µMI completed-held |")
  lines~append("|---|---:|---:|---:|---:|---:|---:|")
  do r over memRows
    lines~append("|" r[1] "|" r[2] "|" r[3] "|" r[4] "|" r[5] "|" format(r[2] / 4, , 2) "|" format(r[5] / 4, , 2) "|")
  end
  s = .stream~new(work"/results.md"); ignore = s~open("write replace")
  do l over lines
    ignore = s~lineout(l)
    log~log(.Log~INFO, l)
  end
  ignore = s~close

/* ================================================================================================================ */
::class GaUmi                            -- one µMI: QEMU (tcg/kvm) or the native process, on its own bank files
::attribute kind get
::attribute bootMs get

::method init
  expose h kind dir down up serial pid bootMs
  use strict arg h, kind, name
  dir = h~work"/"name
  call SysMkDir dir
  down = dir"/down.bin"; up = dir"/up.bin"; serial = dir"/serial.log"
  pid = ""; bootMs = -1

::method start
  expose h kind dir down up serial pid t0
  address system "rm -f '"down"' '"up"' '"serial"'; truncate -s 16M '"down"' '"up"'"
  self~poke(0, "UMI ABI2 BOOT v=1 gen=1" || "0a"x)
  if kind == "native" then cmd = h~nativeBin "'"down"' '"up"' >'"serial"' 2>&1"
  else cmd = h~qemu "-machine pc,accel="kind "-m 32M,slots=2,maxmem=1G -smp 1 -nodefaults -display none -no-reboot -nic none" ,
    "-object memory-backend-file,id=ram0,mem-path="h~preload",size=32M,share=off,readonly=on,rom=off -machine memory-backend=ram0" ,
    "-object memory-backend-file,id=down,mem-path="down",size=16M,share=on,readonly=on,rom=on" ,
    "-device pc-dimm,id=d0,memdev=down,addr=0x100000000" ,
    "-object memory-backend-file,id=up,mem-path="up",size=16M,share=on" ,
    "-device pc-dimm,id=d1,memdev=up,addr=0x101000000" ,
    "-bios" h~bios "-global apic-common.vapic=off -serial file:"serial "-monitor none 2>'"dir"/qemu.err'"
  t0 = .DateTime~new
  address system cmd "& echo $! >'"dir"/pid'"
  call SysSleep 0.05
  pid = linein(dir"/pid"); call stream dir"/pid", "c", "close"

::method waitReady
  expose serial t0 bootMs
  use strict arg secs
  do secs * 1000
    s = self~console
    if pos("GA READY gen=1", s) > 0 then do
      bootMs = (.DateTime~new - t0)~totalMicroseconds % 1000
      return .true
    end
    if pos("GA FAULT", s) > 0 then return .false
    call SysSleep 0.001
  end
  return .false

::method publish                         -- Bulk IN, envelope, header, the sequence word last; returns its time
  use strict arg inv, args, env
  self~poke(x2d(200000), args)
  self~poke(x2d(2000), env)
  self~poke(x2d(1000) + 8, le(1, 8) || le(inv, 8) || le(length(env), 4) || le(0, 4))
  self~poke(x2d(1000), le(inv, 8))
  return .DateTime~new

::method waitDone
  use strict arg inv, secs
  do secs * 1000
    if ule(self~peekUp(x2d(1000), 8)) = inv then return .true
    call SysSleep 0.001
  end
  return .false

::method collect
  use strict arg inv
  h = self~peekUp(x2d(1000), 32)
  text = self~peekUp(x2d(2000), ule(substr(h, 25, 4)))
  r = .directory~new
  do line over text~makeArray("0a"x)
    parse var line key "=" val
    if key \== "" then r[key~upper] = val
  end
  if ule(substr(h, 9, 8)) \= 1 | ule(substr(h, 17, 8)) \= inv | r~gen \= 1 | r~inv \= inv then r~status = "BAD-COMPLETION"
  d = self~peekUp(x2d(800), 256)
  r~timing = .nil
  if left(d, 14) == "GA TIMING inv=" then do
    parse var d "GA TIMING inv=" dinv " seen=" seen " admitted=" admitted " engine_done=" done " published=" published "0a"x .
    if dinv = inv then do
      t = .table~new
      t["SEEN"] = seen; t["ADMITTED"] = admitted; t["ENGINE_DONE"] = done; t["PUBLISHED"] = published
      r~timing = t
    end
  end
  return r

::method console
  expose serial
  if \SysFileExists(serial) then return ""
  s = .stream~new(serial); ignore = s~open("read shared"); d = s~charin(1, s~chars); ignore = s~close
  if d == "" then return ""
  return d~changeStr("0d"x, "")

::method pss                             -- one process's PSS, MiB
  numeric digits 20
  return format(self~pssKb / 1024, , 2)

::method pssKb
  expose pid
  address system "grep '^Pss:' /proc/"pid"/smaps_rollup 2>/dev/null" with output stem p.
  if p.0 < 1 then return 0
  return p.1~word(2)

::method downHeldReadOnly                -- the process holds DOWN read-only (O_ACCMODE 0 in fdinfo)
  expose pid down
  address system "for f in /proc/"pid"/fd/*; do [ ""$(readlink $f)"" = '"down"' ] && grep '^flags' /proc/"pid"/fdinfo/${f##*/}; done; true" with output stem fl.
  ok = fl.0 > 0
  do i = 1 to fl.0
    parse var fl.i . v .
    if right(v, 1) \== "0" then ok = .false
  end
  return ok

::method stop
  expose pid
  if pid \== "" then address system "kill" pid "2>/dev/null; sleep 0.1"
  pid = ""

::method poke                            -- the parent writes DOWN at an offset, without truncating
  expose down
  use strict arg off, bytes
  s = .stream~new(down); ignore = s~open("write"); ignore = s~charout(bytes, off + 1); ignore = s~close

::method peekUp                          -- UP: a fresh read-only handle, one read, a private copy
  expose up
  use strict arg off, n
  if n = 0 then return ""
  s = .stream~new(up); ignore = s~open("read shared"); d = s~charin(off + 1, n); ignore = s~close
  return d

::requires "ga_job.cls"
::requires "ga_digest.cls"
::requires "ga_console_target.cls"
