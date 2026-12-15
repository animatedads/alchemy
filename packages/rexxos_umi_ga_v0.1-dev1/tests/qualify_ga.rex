/* qualify_ga.rex WORKDIR -- rexxos_umi_ga dev1 in QEMU: the GA µMI personality under Muse's µMI BIOS 3, from a
   preloaded template, over the ABI 2 banks.  The parent side, as umi_abi2_witness dev4 qualified it.
   Architecture: Tom Dyer.  Specification v0.1: ChatGPT.  Harness: Claude (Opus 5.5), 15 Dec 2026.
   Every envelope digest goes through the estate's crypto package on the Foreign Runtime; the harness fails, rather
   than fall back, if the evidence names any other provider.  Progress is logged through oorexx_logging.
   Environment: UMI_BIOS, UMI_PRELOAD, GA_HOST (build/ga_host), UMI_QEMU (default qemu-system-x86_64). */
parse arg work .
if work == "" then do
  say "usage: rexx qualify_ga.rex WORKDIR"
  exit 2
end
q = .GaQualification~new
exit q~run(work)

::class GaQualification
::attribute pass
::attribute fail

::method run
  expose log broker work down up serial pid pass fail host qerr
  use strict arg work
  numeric digits 30
  pass = 0; fail = 0
  service = .LogService~new("rexxos_umi_ga-qualification")
  service~addTarget(.GaConsoleTarget~new("console", .Log~INTERNAL))
  service~addRule(.LogRule~new("ga-progress", "rexxos_umi_ga", "GaQualification", "RUN", .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .nil, .array~of("console")))
  log = service~loggerFor(self, "RUN")
  log~log(.Log~INFO, "rexxos_umi_ga 0.1-dev1 QEMU qualification; GaJob" .GaJob~module_version "("||.GaJob~module_lastChanged||")")
  signal on syntax name broken
  /* ---- crypto: Foreign Runtime, with evidence on every digest ---- */
  installed = .CryptoForeignRuntimeInstaller~install
  broker = installed["broker"]
  builtin = self~sha256("rexxos_umi_ga builtin fitness GA.ONEMAX v1")
  self~check(builtin == "66951bc8b841435147a5ee5655d2c857b5531d196311348738deb2ac7c20dfc8", -
    "the built-in fitness identity, digested by crypto on the Foreign Runtime (foreign.openssl.crypto)")
  /* ---- banks and QEMU ---- */
  host = value("GA_HOST",,"ENVIRONMENT")
  bios = value("UMI_BIOS",,"ENVIRONMENT"); pre = value("UMI_PRELOAD",,"ENVIRONMENT")
  qemu = value("UMI_QEMU",,"ENVIRONMENT")
  if qemu == "" then qemu = "qemu-system-x86_64"
  if \SysFileExists(bios) | \SysFileExists(pre) | \SysFileExists(host) then do
    self~check(.false, "UMI_BIOS, UMI_PRELOAD and GA_HOST must name existing files")
    return 1
  end
  call SysMkDir work
  down = work"/down.bin"; up = work"/up.bin"; serial = work"/serial.log"; qerr = work"/qemu.err"
  address system "rm -f '"down"' '"up"'; truncate -s 16M '"down"' '"up"'"
  self~poke(down, 0, "UMI ABI2 BOOT v=1 gen=1" || "0a"x)
  cmd = qemu "-machine pc,accel=tcg -m 32M,slots=2,maxmem=1G -smp 1 -nodefaults -display none -no-reboot -nic none" ,
    "-object memory-backend-file,id=ram0,mem-path="pre",size=32M,share=off -machine memory-backend=ram0" ,
    "-object memory-backend-file,id=down,mem-path="down",size=16M,share=on,readonly=on,rom=on" ,
    "-device pc-dimm,id=d0,memdev=down,addr=0x100000000" ,
    "-object memory-backend-file,id=up,mem-path="up",size=16M,share=on" ,
    "-device pc-dimm,id=d1,memdev=up,addr=0x101000000" ,
    "-bios" bios "-global apic-common.vapic=off -serial file:"serial "-monitor none"
  log~log(.Log~INFO, "QEMU: TCG, 32 MiB from the preloaded template (private copy-on-write), DOWN ROM at 4 GiB, UP at 4 GiB + 16 MiB")
  t0 = .DateTime~new
  address system cmd ">/dev/null 2>"qerr" & echo $! >"work"/qemu.pid"
  call SysSleep 0.2
  pid = linein(work"/qemu.pid"); call stream work"/qemu.pid", "c", "close"
  /* ---- boot and readiness ---- */
  ready = self~waitSerial("GA READY gen=1", 60)
  bootMs = (.DateTime~new - t0)~microseconds % 1000
  self~check(ready, "the GA personality booted under µMI BIOS 3 and reported READY (boot-to-READY" bootMs "ms, TCG)")
  if \ready then signal finish
  r = self~peekOnce(up, 0, 200)
  self~check(left(r, 21) == "UMI ABI2 READY gen=1" || "0a"x & pos("personality=rexxos_umi_ga v=0.1-dev1", r) > 0, -
    "readiness in UP: the witness's form, then the personality line")
  self~pss("waiting (READY, no job)")
  /* ---- the jobs ---- */
  j1 = .GaJob~new("J1.GA.ONEMAX"); j1~returnPopulation = .true
  out1 = self~okRun(1, j1, "OneMax P=100 L=256, 50 generations, tournament, single-point, population returned")
  bad = .GaJob~new("J1.GA.ONEMAX"); bad~populationSize = 1
  self~refusedRun(2, bad~blob, "J1.GA.ONEMAX", "", "", "GA REFUSED reason=3 INVALID_CONFIGURATION detail=80", "a refused configuration (P=1)")
  self~check(self~peekOnce(up, x2d(200000), length(out1)) == copies("00"x, length(out1)), "the refused job cleared Bulk OUT: no partial result")
  self~refusedRun(3, j1~blob, "J1.GA.ONEMAX", "GA.TWOMAX", "", "GA REFUSED reason=8 INVALID_EXECUTABLE_MODULE detail=0 entry", "an unknown entry")
  self~refusedRun(4, j1~blob, "J1.GA.ONEMAX", "", copies("ab", 32), "GA REFUSED reason=8 INVALID_EXECUTABLE_MODULE detail=1 pkg_sha256", "a package that is not the built-in fitness")
  self~refusedRun(5, j1~blob, "J1.GA.ONEMAX", "", "", "GA REFUSED envelope (umi_mail::parse)", "a malformed envelope (duplicate key)", "DUPLICATE")
  self~refusedRun(6, j1~blob, "J1.GA.ONEMAX", "", "", "GA REFUSED reason=20 UNSUPPORTED_IN_THIS_RELEASE detail=0 LOAD (fitness modules are dev2)", "op=LOAD", "LOAD")
  j7 = .GaJob~new("J7.GA.ONEMAX512")
  j7~populationSize = 200; j7~genomeLength = 512; j7~mutationRate = 2**31 % 512
  j7~policy = 5; j7~generationLimit = 2000; j7~target = 512; j7~statisticsInterval = 0; j7~seed = 1
  out7 = self~okRun(7, j7, "OneMax P=200 L=512 to the optimum (target 512, limit 2000 generations)", .true)
  if out7 \== "" then do
    o = .GaOutput~new(out7)
    self~check(o~bestFitness = 512 & o~termination = 4, "the optimum was reached:" o~generations "generations," o~evaluations "evaluations")
  end
  j8 = .GaJob~new("J8.GA.POP"); j8~generationLimit = 10; j8~population = .GaOutput~new(out1)~population; j8~returnPopulation = .true
  out8 = self~okRun(8, j8, "the population returned by run 1, supplied as the initial population")
  out9 = self~okRun(9, j1, "run 1 again (exact replay)")
  self~check(out9 == out1 & out1 \== "", "replay: run 9's output is byte-identical to run 1's")
  big = .GaJob~new("J1.GA.ONEMAX"); big~populationSize = 16777216; big~genomeLength = 16777216
  self~refusedRun(10, big~blob, "J1.GA.ONEMAX", "", "", "GA REFUSED reason=6 ARENA_EXHAUSTION detail=168", "2^24 candidates of 2^24 bits (refused, never truncated)")
  self~pss("after the last completion (ACK held)")
finish:
  s = self~slurp(serial)
  self~check(pos("GA FAULT", s) = 0, "the guest reported no fault")
  if SysIsFileDirectory("/proc/"pid) then do
    address system "for f in /proc/"pid"/fd/*; do case $(readlink $f) in *down.bin) grep '^flags' /proc/"pid"/fdinfo/${f##*/};; esac; done" with output stem fl.
    ok = 0
    do i = 1 to fl.0
      parse var fl.i . v .
      if right(v, 1) == "0" then ok = 1
    end
    self~check(ok & fl.0 > 0, "QEMU itself holds DOWN read-only")
  end
  address system "kill" pid "2>/dev/null"
  log~log(.Log~INFO, "guest console (serial), as captured:")
  do l over s~makeArray("0a"x)
    if l~strip \== "" then log~log(.Log~INFO, "  guest|" l~strip)
  end
  e = self~slurp(qerr)
  if e~strip \== "" then log~log(.Log~INFO, "qemu stderr:" e~strip)
  log~log(.Log~INFO, "RESULT pass="pass "fail="fail)
  return fail > 0
broken:
  c = condition("O")
  say "harness error" c["CODE"] c["MESSAGE"] "line" sigl "rc="rc "condition" condition("C") condition("D")
  fail += 1
  signal finish

/* a job that must complete: the guest's output must equal the hosted engine's and the reference model's */
::method okRun
  expose log work up host
  use strict arg inv, job, what, measure = .false
  args = job~blob
  log~log(.Log~INFO, "run" inv":" what "(args" length(args) "bytes)")
  t0 = .DateTime~new
  if measure then self~pssDuring
  resp = self~invoke(inv, args, job~job)
  ms = (.DateTime~new - t0)~microseconds % 1000
  ok = resp~status == "OK"
  self~check(ok, "run" inv "OK:" resp~msg "("ms "ms in the guest, TCG)")
  if \ok then return ""
  out = self~peekOnce(up, x2d(200000), resp~out_len)
  self~check(resp~steps = .GaOutput~new(out)~generations, "run" inv": steps = the generations in GA.STATUS")
  f = work"/args"inv".bin"
  self~writeFile(f, args)
  hostEngine = self~hostRun(f, job~job, "")
  hostModel = self~hostRun(f, job~job, "model")
  self~check(out == hostEngine, "run" inv": the guest's output is byte-identical to the same ga_core.o on the host (" || length(out) "bytes)")
  self~check(out == hostModel, "run" inv": and to the independent C reference model")
  return out

::method refusedRun
  expose log
  use strict arg inv, args, jobName, entry, pkg, expectMsg, what, variant = ""
  log~log(.Log~INFO, "run" inv":" what)
  resp = self~invoke(inv, args, jobName, entry, pkg, variant)
  self~check(resp~status == "REFUSED" & resp~msg == expectMsg & resp~out_len = 0 & resp~steps = 0, -
    "run" inv "REFUSED:" resp~msg)

/* publish one run in DOWN (Bulk IN, envelope, header with the sequence word last); collect the completion from UP */
::method invoke
  expose down up
  use strict arg inv, args, jobName, entry = "", pkg = "", variant = ""
  if entry == "" then entry = "GA.ONEMAX"
  if pkg == "" then pkg = "66951bc8b841435147a5ee5655d2c857b5531d196311348738deb2ac7c20dfc8"
  nl = "0a"x
  if variant == "LOAD" then
    env = "v=1"nl"gen=1"nl"inv="inv||nl"op=LOAD"nl"pkg_sha256="pkg||nl"pkg_off=0"nl"pkg_len="length(args)||nl
  else do
    env = "v=1"nl"gen=1"nl"inv="inv||nl"op=RUN"nl"pkg_sha256="pkg||nl"entry="entry||nl"job="jobName||nl ,
      || "step=0"nl"attempt=1"nl"args_off=0"nl"args_len="length(args)||nl"args_sha256="self~sha256(args)||nl ,
      || "deadline_ms=600000"nl"keys="nl
    if variant == "DUPLICATE" then env = env || "step=0"nl
  end
  self~poke(down, x2d(200000), args)
  self~poke(down, x2d(2000), env)
  self~poke(down, x2d(1000) + 8, le(1, 8) || le(inv, 8) || le(length(env), 4) || le(0, 4))
  self~poke(down, x2d(1000), le(inv, 8))                      -- the sequence word, last
  done = .false
  do 6000 until done
    done = ule(self~peekOnce(up, x2d(1000), 8)) = inv
    if \done then call SysSleep 0.05
  end
  r = .directory~new
  r~status = "TIMEOUT"; r~msg = "no completion"; r~out_len = 0; r~steps = 0
  if \done then return r
  h = self~peekOnce(up, x2d(1000), 32)
  text = self~peekOnce(up, x2d(2000), ule(substr(h, 25, 4)))
  do line over text~makeArray("0a"x)
    parse var line key "=" val
    if key \== "" then r[key~upper] = val
  end
  if ule(substr(h, 9, 8)) \= 1 | ule(substr(h, 17, 8)) \= inv | r~gen \= 1 | r~inv \= inv then r~status = "BAD-COMPLETION"
  return r

::method sha256
  expose broker
  use strict arg bytes
  d = .SHA256~new(bytes)~digest
  ev = broker~lastEvidence
  if ev == .nil then raise syntax 93.900 array("crypto: no provider evidence (Foreign Runtime not selected)")
  if ev~outcomeCode \== "COMPLETED" | ev~providerId \== "foreign.openssl.crypto" then
    raise syntax 93.900 array("crypto: SHA-256 did not run on the Foreign Runtime (provider" ev~providerId", outcome" ev~outcomeCode")")
  return d

::method hostRun
  expose work host
  use strict arg file, jobName, mode
  o = file".out."mode
  address system host "'"file"' '"o"' '"jobName"'" mode with output stem r.
  if r.0 < 1 then return "<ga_host failed>"
  if r.1~word(1) \= 0 then return "<refused" r.1">"
  return self~slurp(o)

::method pss
  expose log pid
  use strict arg what
  address system "grep '^Pss:' /proc/"pid"/smaps_rollup 2>/dev/null" with output stem p.
  if p.0 > 0 then log~log(.Log~INFO, "QEMU PSS" what":" p.1~word(2) "kB (the whole TCG process, not the guest's pages)")

::method pssDuring                      -- sample PSS 150 ms into the next run
  expose pid work
  address system "(sleep 0.15; grep '^Pss:' /proc/"pid"/smaps_rollup > '"work"/pss_active.txt' 2>/dev/null) &"

::method check
  expose log pass fail
  use strict arg ok, what
  if ok then do
    pass += 1
    log~log(.Log~INFO, "PASS" what)
  end
  else do
    fail += 1
    log~log(.Log~INFO, "FAIL" what)
  end

::method waitSerial
  expose serial
  use strict arg text, secs
  do secs * 20
    s = self~slurp(serial)
    if pos(text, s) > 0 then return .true
    if pos("GA FAULT", s) > 0 then return .false
    call SysSleep 0.05
  end
  return .false

::method poke                           -- the parent writes DOWN at an offset, without truncating
  use strict arg f, off, bytes
  s = .stream~new(f); ignore = s~open("write"); ignore = s~charout(bytes, off + 1); ignore = s~close

::method peekOnce                       -- UP: a fresh read-only handle, one read, a private copy
  use strict arg f, off, n
  if n = 0 then return ""
  s = .stream~new(f); ignore = s~open("read shared"); d = s~charin(off + 1, n); ignore = s~close
  return d

::method writeFile
  use strict arg f, bytes
  s = .stream~new(f); ignore = s~open("write replace"); ignore = s~charout(bytes); ignore = s~close

::method slurp
  use strict arg f
  if \SysFileExists(f) then return ""
  s = .stream~new(f); ignore = s~open("read shared"); d = s~charin(1, s~chars); ignore = s~close
  return d

/* console delivery for oorexx_logging: the timestamped progress log */
::class GaConsoleTarget public
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::method init
  expose name scope scopeObject enabled
  use strict arg name, scopeValue
  scopeObject = .Log~normalizeScope(scopeValue)
  scope = scopeObject~disclosure
  enabled = .true
::method accept
  expose enabled
  use strict arg event
  if \enabled then return .false
  say event~occurredAt event~levelName event~payload
  return .true

::requires "ga_job.cls"
::requires "LoggingCore.cls"
::requires "CryptoForeignRuntimeProvider.cls"
