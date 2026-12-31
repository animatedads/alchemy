/* UmiNativeHost.cls -- the parent MI's side of a µMI whose guest is ChatGPT's genuine native ooRexx (rexxos_micro_mi
 * dev37, native commissioning transport v1), not the emulator's Rexx stand-in.  rexxos_grid_emulator v0.1-dev34.
 *
 * Architecture: Tom Dyer (15 Dec 2026: "based on dev37 we are at a point where you can effectively spawn the uMI running
 * the uMI environment when testing, no qemu").  Native interpreter, guest runtime and the transport's wire format:
 * ChatGPT (REQ-00011821; rexxos_micro_mi v0.1-dev37 commissioning/emulator/README.md, authoritative).  Parent side:
 * Claude (Opus 5.5).
 *
 * Selected with GRID_UMI_GUEST=native; the executable is GRID_UMI_NATIVE (native-emulator.elf), checked against its
 * pinned SHA-256 before first use.  No fallback: a missing or different executable is an error, never the stand-in.
 *
 * What it is: one fresh static ELF child per invocation, in its own network namespace and process group, fed one
 * UMIIN001 request on stdin; its UMIOUT01 response on stdout judged as hostile input; stderr kept as diagnostics.
 * What it is not: QEMU, or the production ABI 2 banks; no service exchange (run(sf) jobs are refused), no injected
 * libraries, no runtime log rings (the job's stdout and stderr stand for JobOutput and JobErrors), no warm reuse.
 *
 * The same interface as UmiHost: start, load, run, restart, stop, provide, collect, logs, gen, inv, pid, restarts.
 * A generation here is an identity the parent gives, not a process: each invocation is a fresh process anyway.
 */
::class UmiNativeHost public
::constant NATIVE_SHA "889275288f41eb59e8354f16593015174927148ebe0a3278a4f5d6c7cbb97d32"   /* rexxos_micro_mi dev39 native-emulator.elf */
::constant MESSAGE_SHA "ca2a202cf118fdb0f15d727da6651d3b1ef044d6657372b70e457553d5a8bdea"   /* dev70: umimessage/umimessage.so */
/* dev70 (Tom Dyer, 30 Dec 2026: a bigger transfer, up and down).  The ooRexx guest (rexxos_micro_mi dev39) takes one frame of
   14 MiB, program, argument and INPUT slots together, and gives one of 14 MiB back: all of a 16 MiB bank but its 2 MiB of
   headers.  The other guests keep the sizes their owners built them with: FRAME_MAX, SRC_MAX and ARG_MAX. */
::constant WIDE_MAX 14680064
::constant FRAME_MAX 8388608
::constant SRC_MAX 1048576
::constant ARG_MAX 1048576
::constant RESULT_MAX 14680064
::constant SLOTS_MAX 8388608          /* WORK and OUTPUT slots together in the ooRexx guest; 16 MiB where the parent gives it a heap */
/* messages of a running guest: with the wide slot 1 MiB at a time and 32 MiB in all, each way; without it as in dev68 */
::constant ASK_MAX 33554432
::constant ANSWER_MAX 8388608
::constant LOG_MAX 65536
::constant MSG_MAX 200
::attribute name get
::attribute gen get unguarded
::attribute inv get unguarded
::attribute pid get unguarded
::attribute dir get
::attribute restarts get
::attribute backend get
::attribute personality get       /* dev36 */
::method module_version class
  return "0.1-dev71"
::method module_lastChanged class
  return "2026-12-24"
::method folder unguarded
  expose dir
  return dir

::method init
  expose name dir gen inv pid restarts loaded logger elf diag lastOut lastLogs backend stopped transport bank personality jars messages
  use strict arg name, dir, bulkMb=16, logger=.nil, personality=""
  messages=0
  /* dev36: the guest's language.  rexx: ChatGPT's native ooRexx (stdio or bank).  java: Muse's Java µMI (bank only,
     µMI BIOS 3): the job's classes travel with it as input slots, its entry a static int method. */
  if personality=="" then personality=value("GRID_UMI_PERSONALITY",,"ENVIRONMENT")
  if personality=="" then personality="rexx"
  if wordpos(personality, "rexx java python rust ga crexx")=0 then raise syntax 93.900 array("µMI: personality" umiCut(personality, 32) "is not rexx, java, python, rust, ga or crexx")
  jars=.directory~new
  gen=0; inv=0; pid=0; restarts=0; loaded=.directory~new; diag=.directory~new; lastOut=.directory~new
  lastLogs=.directory~new; stopped=.false
  .UmiHost~nativeCrypto
  if \SysIsFileDirectory(dir) then call SysMkDir dir
  transport="stdio"; if value("GRID_UMI_GUEST",,"ENVIRONMENT")=="bank" then transport="bank"
  if personality\=="rexx" & transport\=="bank" then raise syntax 93.900 array("µMI: the" personality "personality runs only over the banks (GRID_UMI_GUEST=bank)")
  if transport=="bank" then do      /* dev35: a real QEMU guest per invocation, the frame through the DOWN/UP banks */
    bank=.UmiNativeHost~bankConfig(personality)    /* raises when anything is missing or not pinned: no fallback */
    backend="QEMU bank guest" personality bank["guestSha"]~left(16) "accel="bank["accel"] "boot="bank["boot"] bank["qemuSha"]~left(16) "(UMIWIRE1 commissioning transport; not production ABI 2)"
    if personality=="ga" then backend="QEMU bank guest ga" bank["guestSha"]~left(16) "accel="bank["accel"] "boot=rom" bank["qemuSha"]~left(16) "(mailbox ABI 2 banks, ABI 1 envelopes)"
  end
  else do
    elf=.UmiNativeHost~executable          /* raises when absent or not the pinned binary: no fallback */
    backend="native-emulator.elf" .UmiNativeHost~executableSha "(rexxos_micro_mi dev39 commissioning transport v1)"
  end

/* the executable, checked once per process: GRID_UMI_NATIVE, its SHA-256 the pinned one or GRID_UMI_NATIVE_SHA */
::method executable class
  expose path sha
  if var("PATH") then return path
  p=value("GRID_UMI_NATIVE",,"ENVIRONMENT")
  if p=="" then raise syntax 93.900 array("µMI native: GRID_UMI_GUEST=native but GRID_UMI_NATIVE names no executable; no fallback to the stand-in")
  if \SysFileExists(p) then raise syntax 93.900 array("µMI native: no executable" p)
  want=value("GRID_UMI_NATIVE_SHA",,"ENVIRONMENT"); if want=="" then want=self~NATIVE_SHA
  .UmiHost~nativeCrypto
  b=charin(p, 1, stream(p, "c", "query size")); call stream p, "c", "close"
  sha=umiSha(b)
  if sha\==want then raise syntax 93.900 array("µMI native:" p "is SHA-256" sha", not" want": not run")
  path=p
  return path
/* dev35: the bank transport's kit, checked once per process.  Every artefact is pinned: the Standard 16/40 bundle Tom
   supplied (Codex's build of ChatGPT's dev38 candidate, archive aa543a93...), Muse's BIOS 3 ROM when GRID_UMI_BOOT=rom.
   GRID_UMI_BANK_BUNDLE  the bundle folder (guest.elf, preload-jump.elf, guest-ram-preloaded.bin, bank-profile.txt)
   GRID_UMI_QEMU         the QEMU executable (stock or Muse's qemu-umi); its SHA-256 is recorded, not pinned
   GRID_UMI_ACCEL        tcg or kvm, said explicitly: no fallback from one to the other
   GRID_UMI_BOOT         kernel (preload-jump.elf through the firmware) or rom (Muse's µMI BIOS, GRID_UMI_BIOS)
   GRID_UMI_FIRMWARE     a firmware folder for -L (kernel boot with qemu-umi), or empty */
::constant BANK_PINS "guest.elf 4124556d45224782bce92ec4453dc918ef27baeb9811c9154a33dbd5f9a549a1 preload-jump.elf 9451f7328bfa0edcfe7a056a21c4fd7d7a3341d9311d047c26542af04c21f096 guest-ram-preloaded.bin 95d730ae71dc3fd6563a910bb488634a5f67ef871f13afd22c47c8f26ad992eb bank-profile.txt 79c048f23acd5cd5266bc5987420419a2824a1dd0c0d9694ef550d7b6b9159da"
/* dev63: µMI BIOS 4 (umi_abi2_witness v0.1-dev5; adopted by Tom Dyer 19 Dec 2026): BIOS 3 plus the local APIC set
   to pass 8259 interrupts in through LINT0.  (dev45-dev62 pinned BIOS 3, 724353a4....) */
::constant ROM_PIN "a3cf30dbb74363ba7562145db1dbfd838bc38998ba9194796760b1a1e53bb4a2"
/* dev37: Muse's Java µMI v0.1-dev14 (the Java ME-shaped core: java.lang, java.util, java.io, threads, monitors; it runs
   job-brought runtimes such as NetRexx's 42 classes): guest.elf64 as delivered, and the 40 MiB template made from it by
   Muse's make_template.py (dev8's script; here, once; its SHA-256 pinned).  Boot by µMI BIOS 3 only.
   (dev36 pinned dev8: guest.elf64 3cb378e3..., template f848b6cd....) */
/* dev65: Muse's Java µMI v0.1-dev47 (guest.elf f030960d...; dev64 pinned dev46, 4fc045eb...; dev63 dev42, built from the published source, as the guest bundles
   v0.1-dev4 carry it): the run-header fix, the right export count, strings to 8191 bytes. */
::constant JAVA_PINS "guest.elf64 ee1843f74a9bd462e9c2209c8126b18417e6128993f69ef160f4b9bd18e1563c guest-ram-preloaded.bin 5490810558d0143d821564ddb8cf53db383c896bce02d929f07d169dd2f7bb4d umi-classes/org/netrexx/umi/UmiService.class ddd4c46b86359922f66e9927e1569c859b70757cfcd0215ccb1aea90cdc5c73d umi-classes/org/netrexx/umi/UmiServiceException.class bd639c0e5de0cf48a96f6668068e7679fd3238cb99f66017a2131d4af0c861b3"
/* dev38: ChatGPT's Python µMI v0.1-dev10: genuine CPython 3.13.5, freestanding, booted by µMI BIOS 3.  The booted BIN as
   delivered (486b0a6b...), laid at 4 MiB into a 40 MiB zero template as ChatGPT's fixture does (pinned fe17837f...).
   It needs RDRAND (-cpu max under TCG) and holds its answer until the parent's ACK at DOWN+0x5000 (boot flag 1). */
/* dev39: the Rust µMI witness (rust-umi.zip, 15 Dec 2026, by Grok): freestanding no_std Rust, the transport checked field by field
   as in ChatGPT's bank-entry.cpp; its work is fixed: FNV-1a 64 of the request frame, with a job log.  It runs no job
   code, so the parent can check it: the frame it sent, hashed here, must equal the answer. */
::constant RUST_PINS "guest.elf64 38431d84eef01ef2a022dce2e26917f12fd6d1a2ccdcd9a8a7cff9eeee996d9b guest-ram-preloaded.bin b3c80fe26dae1b3c3aa57a1ada95fa8b77f2f9842af3edbfdf8afcbb24f305c4"
::constant PYTHON_PINS "python-guest.bin 486b0a6b644266223ff86530ff98f217b459d538e5d1d8f6e8ff4947d339817d guest-ram-preloaded.bin fe17837f956ac09dc3ac1b8b61861b5d3ef6053c5fa0f7cc2718cf85abec6049"
/* dev41: the GA µMI (rexxos_umi_ga v0.1-dev1.1; architecture Tom Dyer, specification ChatGPT, engine and guest
   Claude (Opus 5.5) in the GA chat), built unchanged from the published package here (NASM 2.16.01, g++ 13.3, binutils
   2.42): preload.bin, the 32 MiB template with the image at 0x400000.  Its image is not byte-reproducible across
   toolchains (the package says so), so the bundle carries the build and the parent pins it.  ga_host is the package's
   host engine, the tests' oracle; the parent never runs it. */
/* dev46: rexxos_umi_ga v0.1-dev2.1 (the GA chat; Tom Dyer's architecture), built unchanged from the published package
   here with its tests/build.sh (NASM 2.16.01, g++ 13.3): ga_umi.bin 20320 bytes, the size its own sandbox evidence
   records.  dev2 adds numeric and permutation genomes, seven built-in fitness functions and a halting wait
   (readiness "wait=hlt"); under KVM it stamps kvmclock.  A ProtocolVersion 1 job behaves as in dev1. */
::constant GA_PINS "preload.bin 0867b24b2d408779cd10e3a09433154d50aaa12416bb799f5a5d51c41f2f92b4"
::constant GA_BUILTINS "GA.ONEMAX GA.SPHERE GA.ROSENBROCK GA.RASTRIGIN GA.ACKLEY GA.TSP GA.KNAPSACK"
::method gaFitness class            /* dev46: a built-in's pkg_sha256: SHA-256 of "rexxos_umi_ga builtin fitness <entry> v1" */
  use strict arg entry
  if wordpos(entry, self~GA_BUILTINS)=0 then return ""
  .UmiHost~nativeCrypto
  return umiSha("rexxos_umi_ga builtin fitness" entry "v1")
/* dev43: the cREXX µMI (rexxos_crexx_umi v0.1-dev1; cREXX by Adrian Sutherland and contributors, MIT, upstream develop
   cdeee3f8, 1.0.0-beta.3, its single-threaded rxlean VM, RXBIN 008, unchanged; the RexxOS guest adapter ChatGPT):
   artifacts/guest.bin as delivered, laid at 0x400000 in a 40 MiB template as ChatGPT's qualify.py does.  Its
   commissioning profile: the program field is RXBIN 008 bytes ("cReXx008", at most 256 KiB), no argument, no slots, the
   main program run, its integer result returned as decimal; hold with the ACK, as the Python guest. */
/* dev46: rexxos_crexx_umi v0.1-dev6 (ChatGPT; cREXX as dev1): artifacts/guest.bin as published, the same layout.
   dev6 keeps dev1's main-program mode and adds typed calls: a named procedure whose signature is a descriptor
   "rxsig1|<module.procedure>|<.int or .string>|<name>=<type>,..." with by-value int64 and byte-string arguments
   (CRXARG02), answered CRXRES02.  The parent takes the CRXARG02 frame that .CrexxCall builds, checks it against the
   entry, and turns the answer into a decimal (an .int) or the bytes (a .string). */
::constant CREXX_PINS "guest.bin 748e4c33fe7b6b33bdee3c922502629ed96198a8e58a4415b4609c4729eb185b guest-ram-preloaded.bin 6b2aca81d04adda418de6f361f6ef24d8e2889f9b1428f4303fb4985a1e52829"
::constant GA_FITNESS "66951bc8b841435147a5ee5655d2c857b5531d196311348738deb2ac7c20dfc8"   /* SHA-256 of "rexxos_umi_ga builtin fitness GA.ONEMAX v1" */
::method bankConfig class
  expose bankCfgs
  use strict arg personality="rexx"
  if \var("BANKCFGS") then bankCfgs=.directory~new
  if bankCfgs~hasIndex(personality) then return bankCfgs[personality]
  .UmiHost~nativeCrypto
  c=.directory~new; c["cfg"]=0; c["templateSha"]=""
  if personality=="java" | personality=="python" | personality=="rust" | personality=="ga" | personality=="crexx" then do
    if personality=="java" then do; ev="GRID_UMI_JAVA_BUNDLE"; pins=self~JAVA_PINS; end
    else if personality=="crexx" then do; ev="GRID_UMI_CREXX_BUNDLE"; pins=self~CREXX_PINS; end
    else if personality=="ga" then do; ev="GRID_UMI_GA_BUNDLE"; pins=self~GA_PINS; end
    else if personality=="rust" then do; ev="GRID_UMI_RUST_BUNDLE"; pins=self~RUST_PINS; end
    else do; ev="GRID_UMI_PYTHON_BUNDLE"; pins=self~PYTHON_PINS; end
    d=value(ev,,"ENVIRONMENT")
    if d=="" | \SysIsFileDirectory(d) then raise syntax 93.900 array("µMI bank:" ev "names no" personality "bundle folder; no fallback")
    do k=1 to words(pins) by 2
      f=d"/"word(pins, k)
      if \SysFileExists(f) then raise syntax 93.900 array("µMI bank: the" personality "bundle has no" word(pins, k))
      if fileSha(f)\==word(pins, k+1) then raise syntax 93.900 array("µMI bank:" personality word(pins, k) "is not the pinned one; not run")
    end
    q=value("GRID_UMI_QEMU",,"ENVIRONMENT"); if q=="" | \SysFileExists(q) then raise syntax 93.900 array("µMI bank: GRID_UMI_QEMU names no QEMU")
    a=value("GRID_UMI_ACCEL",,"ENVIRONMENT"); if wordpos(a, "tcg kvm")=0 then raise syntax 93.900 array("µMI bank: GRID_UMI_ACCEL must be tcg or kvm, said explicitly")
    r=value("GRID_UMI_BIOS",,"ENVIRONMENT")
    if \SysFileExists(r) then raise syntax 93.900 array("µMI bank: the" personality "personality boots only by µMI BIOS 3: GRID_UMI_BIOS")
    if fileSha(r)\==self~ROM_PIN then raise syntax 93.900 array("µMI bank:" r "is not µMI BIOS 4 (a3cf30db...); not run")
    c["bundle"]=d; c["ram"]=40; c["heap"]=1; c["qemu"]=q; c["qemuSha"]=fileSha(q); c["accel"]=a; c["boot"]="rom"; c["rom"]=r
    c["firmware"]=""; c["guestSha"]=word(pins, 2)
    c["hold"]=0; c["cpu"]=""
    if personality=="python" then do; c["hold"]=1; c["cpu"]="max"; end     /* the ACK; RDRAND */
    if personality=="crexx" then do; c["hold"]=1; c["cpu"]="max"; end      /* dev43: the ACK, as ChatGPT's qualify.py */
    if personality=="ga" then c["ram"]=32
    bankCfgs[personality]=c
    return c
  end
  d=value("GRID_UMI_BANK_BUNDLE",,"ENVIRONMENT")
  if d=="" | \SysIsFileDirectory(d) then raise syntax 93.900 array("µMI bank: GRID_UMI_BANK_BUNDLE names no bundle folder; no fallback")
  /* dev66: GRID_UMI_BANK_TRIAL=<SHA-256 of guest-ram-preloaded.bin>: that template in place of the published one, said
     explicitly.  For a guest on its way to being published. */
  pins=self~BANK_PINS; trial=value("GRID_UMI_BANK_TRIAL",,"ENVIRONMENT")
  if trial\=="" then do
    if trial~length\=64 | trial~verify("0123456789abcdef")>0 then raise syntax 93.900 array("µMI bank: GRID_UMI_BANK_TRIAL is not a SHA-256")
    pins=pins~changeStr(word(pins, 6), trial)
  end
  c["cfg"]=1; c["templateSha"]=word(pins, 6)      /* dev67: the published guest (ChatGPT dev38) reads UMICFG01 */
  do k=1 to words(pins) by 2
    f=d"/"word(pins, k)
    if \SysFileExists(f) then raise syntax 93.900 array("µMI bank: the bundle has no" word(pins, k))
    if fileSha(f)\==word(pins, k+1) then raise syntax 93.900 array("µMI bank:" word(pins, k) "is not the pinned one; not run")
  end
  pf=d"/bank-profile.txt"; tag=linein(pf); ram=linein(pf); heap=linein(pf); call stream pf, "c", "close"
  if tag\=="UMIBUNDLE1" | \datatype(ram, "W") | \datatype(heap, "W") then raise syntax 93.900 array("µMI bank: bank-profile.txt is not UMIBUNDLE1 RAM HEAP")
  q=value("GRID_UMI_QEMU",,"ENVIRONMENT"); if q=="" then raise syntax 93.900 array("µMI bank: GRID_UMI_QEMU names no QEMU")
  if \SysFileExists(q) then raise syntax 93.900 array("µMI bank: no QEMU" q)
  a=value("GRID_UMI_ACCEL",,"ENVIRONMENT"); if wordpos(a, "tcg kvm")=0 then raise syntax 93.900 array("µMI bank: GRID_UMI_ACCEL must be tcg or kvm, said explicitly")
  b=value("GRID_UMI_BOOT",,"ENVIRONMENT"); if b=="" then b="kernel"
  if wordpos(b, "kernel rom")=0 then raise syntax 93.900 array("µMI bank: GRID_UMI_BOOT must be kernel or rom")
  if b=="rom" then do
    r=value("GRID_UMI_BIOS",,"ENVIRONMENT")
    if \SysFileExists(r) then raise syntax 93.900 array("µMI bank: GRID_UMI_BOOT=rom needs GRID_UMI_BIOS")
    if fileSha(r)\==self~ROM_PIN then raise syntax 93.900 array("µMI bank:" r "is not µMI BIOS 4 (a3cf30db...); not run")
    c["rom"]=r
  end
  c["bundle"]=d; c["ram"]=ram; c["heap"]=heap; c["qemu"]=q; c["qemuSha"]=fileSha(q); c["accel"]=a; c["boot"]=b
  c["firmware"]=value("GRID_UMI_FIRMWARE",,"ENVIRONMENT"); c["guestSha"]=word(pins, 2)
  c["hold"]=0; c["cpu"]=""
  if trial\=="" then c["guestSha"]="TRIAL-"trial
  bankCfgs[personality]=c
  return c
/* dev40: a host-wide limit on QEMU guests running at once.  Twelve guests on two CPUs starved a Python guest calibrating
   its TSC (QEMU exit 49, in about half the runs here; Muse saw it under a 1.5-CPU quota), and UmiJobs had to run the item
   again.  Each bank guest now takes one of N slot locks (flock on DIR/slot.K, held by the guest's own shell and QEMU,
   so the kernel releases it when they end, however they end) before QEMU starts; the job's deadline starts when the slot
   is taken.
   GRID_UMI_MAX_GUESTS   N; 0 = no limit (dev39's behaviour); unset = one per CPU this process may use (nproc), and no
                         more than the cgroup CPU quota (cpu.max), at least 1
   GRID_UMI_SLOT_DIR     the lock folder, shared by every parent that should share the limit; default
                         /tmp/grid-umi-slots-UID (per user: a lock file another user made is not ours to open)
   GRID_UMI_SLOT_WAIT    seconds a guest may wait for a slot before it is refused (default 600) */
::method messageLibrary class   /* dev68: the guest's side of the message slot, pinned as every other part of a guest */
  expose messageLib
  if var("MESSAGELIB") then return messageLib
  f=filespec("location", .context~package~name)"../umimessage/umimessage.so"
  if \SysFileExists(f) then raise syntax 93.900 array("µMI: no file" f)
  b=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
  if umiSha(b)\==self~MESSAGE_SHA then raise syntax 93.900 array("µMI:" f "is not the pinned message library")
  d=.directory~new; d["name"]="umimessage"; d["bytes"]=b; d["sha"]=self~MESSAGE_SHA; d["size"]=b~length
  messageLib=d
  return d
::method guestSlots class
  expose slots
  if var("SLOTS") then return slots
  g=.directory~new
  n=value("GRID_UMI_MAX_GUESTS",,"ENVIRONMENT")
  if n\=="" then do
    if \datatype(n, "W") | n<0 then raise syntax 93.900 array("µMI bank: GRID_UMI_MAX_GUESTS must be a whole number, 0 for no limit")
    g["why"]="GRID_UMI_MAX_GUESTS"
  end
  else do
    address system "nproc" with output stem o. error stem e.
    n=1; if o.0>0 then if datatype(o.1~strip, "W") then n=o.1~strip
    g["why"]="nproc" n
    q="/sys/fs/cgroup/cpu.max"
    if SysFileExists(q) then do
      parse value linein(q) with quota period .; call stream q, "c", "close"
      if datatype(quota, "W") & datatype(period, "W") then if period>0 then do
        c=max(1, quota % period); if c<n then do; n=c; g["why"]="cgroup cpu.max" quota period; end
      end
    end
    n=max(1, n)
  end
  g["n"]=n
  w=value("GRID_UMI_SLOT_WAIT",,"ENVIRONMENT"); if w=="" then w=600
  if \datatype(w, "N") | w<=0 then raise syntax 93.900 array("µMI bank: GRID_UMI_SLOT_WAIT must be a positive number of seconds")
  g["wait"]=w
  d=value("GRID_UMI_SLOT_DIR",,"ENVIRONMENT")
  if n>0 then do
    address system "command -v flock" with output stem o. error stem e.
    if rc<>0 then raise syntax 93.900 array("µMI bank: the guest limit needs flock (util-linux); GRID_UMI_MAX_GUESTS=0 turns the limit off")
    if d=="" then do
      address system "id -u" with output stem o. error stem e.
      d="/tmp/grid-umi-slots-"o.1~strip
    end
    address system "umask 077; mkdir -p --" umiQuote(d) with output stem o. error stem e.
    if \SysIsFileDirectory(d) then raise syntax 93.900 array("µMI bank: cannot make the guest slot folder" d)
  end
  g["dir"]=d
  slots=g
  return slots
::method executableSha class
  expose sha
  return sha~left(16)
::method forget class          /* tests: take GRID_UMI_NATIVE, GRID_UMI_NATIVE_SHA and the bank settings again */
  expose path sha bankCfgs slots
  drop path sha bankCfgs slots

::method say private
  expose logger name gen
  use strict arg text
  if logger==.nil then .error~lineout(time("L") "UMI" name "gen" gen":" text)
  else if logger~hasMethod("LOG") then logger~log("UMI gen" gen":" text)
  else logger~say(name, "", "UMI gen" gen":" text)

::method provide
  expose provision
  use strict arg provision
  return self
::method provision unguarded
  expose provision
  if \var("PROVISION") then return .nil
  return provision

::method start
  expose gen inv loaded lastOut lastLogs backend dir transport personality
  gen+=1; inv=0; loaded=.directory~new; lastOut=.directory~new; lastLogs=.directory~new
  call umiScrub dir
  if transport=="bank" & personality=="ga" & value("GRID_UMI_RESIDENT",,"ENVIRONMENT")\=="0" then self~say("native µMI:" backend", one resident guest per generation, frozen between invocations (dev42)")
  else if transport=="bank" then self~say("native µMI: a fresh" backend "guest per invocation, its own DOWN/UP banks")
  else self~say("native µMI: a fresh" backend "child per invocation, in its own network namespace")
  return gen
::method alive unguarded
  expose stopped
  return \stopped
::method restart
  expose pid gen diag restarts lastLogs
  use strict arg reason
  old=gen
  k9=pid; if k9>1 then do; ignore=SysKill(-k9, 9); ignore=SysKill(k9, 9); end      /* dev68: read once; -0 is this process's own group */
  diag[old]=reason || "0a"x || lastLogs["JobErrors"]
  self~say("native µMI generation" old "ended by the parent ("reason")")
  restarts+=1
  if self~stopped then return .false
  return self~start
::method diagnostics
  expose diag
  use strict arg g
  return diag[g]
::method stop unguarded
  expose pid stopped
  stopped=.true
  k9=pid; if k9>1 then do; ignore=SysKill(-k9, 9); ignore=SysKill(k9, 9); end      /* dev68: read once; -0 is this process's own group */
  pid=0
::method stopped unguarded
  expose stopped
  return stopped

::method lastFrame unguarded      /* dev39 */
  expose lastFrame
  if \var("LASTFRAME") then return ""
  return lastFrame
::method load
  expose loaded personality jars
  use strict arg source
  if source~length=0 then raise syntax 93.900 array("µMI LOAD: a package is never empty")
  sha=umiSha(source)
  /* dev36: a Java job's code is a class bundle, UMIJAR1: "UMIJAR1" LF then, for each class, its name LF its length LF
     its bytes.  Each class goes to the guest as an input slot; nothing of the job is built into the guest. */
  if personality=="java" then jars[sha]=umiJar(source)
  if personality=="crexx" then do                       /* dev43: an RXBIN 008 module, checked before it is kept */
    if source~left(8)\=="cReXx008" then raise syntax 93.900 array("µMI LOAD: a cREXX package is an RXBIN 008 module (cReXx008)")
    if source~length>262144 then raise syntax 93.900 array("µMI LOAD: an RXBIN module of" source~length "bytes: more than 256 KiB")
  end
  loaded[sha]=source             /* LOAD and RUN go to the child together: there is no child between invocations */
  return sha

/* dev66: the guest's memory for this provision: "" when ready (profile), else why not.  Only a guest that reads the
   configuration record may be given one: any other would run as if nothing had been asked. */
::method shape private
  expose bank dir transport personality profile
  use strict arg p, messages=.false
  signal on syntax
  if transport\=="bank" then return "native commissioning transport v1 injects no libraries and sets no heap: it starts a finished executable; the QEMU guest (GRID_UMI_GUEST=bank) takes both"
  if personality\=="rexx" then return "a larger heap or an injected library is for the ooRexx guest, not" personality
  if bank["cfg"]\==1 then return "the published guest" bank["guestSha"]~left(12) "does not read the configuration record UMICFG01"
  libs=p~libraryList
  if messages then do
    do l over libs; if l["name"]=="umimessage" then return "the library name umimessage is taken: it is the message slot's own"; end
    libs~append(self~class~messageLibrary)
  end
  profile=.UmiProfile~compose(bank["bundle"]"/guest-ram-preloaded.bin", bank["templateSha"], filespec("location", dir)"umi-profiles", p~heap, libs)
  return ""
syntax: return condition("O")~message
::method profileText unguarded   /* dev66: what the guests start from, in words */
  expose profile
  if \var("PROFILE") then return ""
  if profile==.nil then return ""
  return profile["text"]

::method run
  expose loaded gen inv provision dir pid elf lastOut lastLogs transport personality jars lastFrame crexxRet profile
  use strict arg sha, entry, job, step, attempt, args, deadlineMs, keys="", handler=.nil
  numeric digits 24
  if \umiToken(entry) | \umiToken(job) | \umiCanonical(step) | \umiCanonical(attempt) | attempt=0 | \umiCanonical(deadlineMs) | deadlineMs=0 | \umiKeys(keys) then
    return .UmiResult~new("REFUSED", "", "bad entry, job, step, attempt, deadline or keys", "", gen, 0)
  if entry~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.!?")>0 then
    return .UmiResult~new("REFUSED", "", "entry" entry "is not a routine or method name", "", gen, 0)
  if handler\==.nil then if transport\=="bank" | wordpos(personality, "rexx java")=0 then      /* dev69: the Java guest too (Muse, dev61) */
    return .UmiResult~new("REFUSED", "", "messages between a µMI and its MI go through the banks of the ooRexx or the Java guest: native commissioning transport v1 has no service exchange", "", gen, 0)
  if \loaded~hasIndex(sha) then return .UmiResult~new("REFUSED", "", "package not loaded in this generation", "", gen, 0)
  slots=.array~new; given=.nil; if var("PROVISION") then given=provision
  if handler\==.nil & given==.nil & personality=="rexx" then given=.UmiProvision~new           /* dev68: the message slot needs its library */
  if given\==.nil then do
    if given~hasLibraries | given~heap>0 | (handler\==.nil & personality=="rexx") then do        /* dev66: a composed template, or the reason there is none */
      why=self~shape(given, handler\==.nil)
      if why\=="" then return .UmiResult~new("REFUSED", "", why, "", gen, 0)
    end
    else profile=.nil
    slots=given~slotList
  end
  else profile=.nil
  if personality=="ga" then do
    if slots~items>0 then return .UmiResult~new("REFUSED", "", "the GA personality takes no provision slots: its slots are in the job (GADR)", "", gen, 0)
    if self~class~gaFitness(entry)=="" then return .UmiResult~new("REFUSED", "", "entry" entry "is not a built-in GA fitness function ("self~GA_BUILTINS")", "", gen, 0)
    return self~gaRun(entry, job, step, attempt, args~string, deadlineMs)
  end
  if personality=="python" then do
    /* dev38: Python: the job's source as sent, ChatGPT's guest calls main(arg, slots); an entry other than main gets
       a main that calls it.  The argument goes as its bytes. */
    if entry~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")>0 then
      return .UmiResult~new("REFUSED", "", "entry" entry "is not a Python function name", "", gen, 0)
    program=loaded[sha]
    if entry\=="main" then program=program || "0a"x || "def main(a, s):" || "0a"x || "    return" entry"(a, s)" || "0a"x
    argument=args~string
  end
  else if personality=="crexx" then do
    /* dev43: main with no argument runs the module's main program.  dev46: anything else is a typed call, whose
       argument is the CRXARG02 frame .CrexxCall builds for the procedure named by the entry; checked here, whole,
       before anything boots.  Slots (dev6's CRXSLOT1) are not taken yet. */
    if slots~items>0 then return .UmiResult~new("REFUSED", "", "the cREXX personality takes no provision slots yet", "", gen, 0)
    program=loaded[sha]; argument=args~string; crexxRet=""
    if entry\=="main" | argument\=="" then do
      why=crexxCheck(argument, entry)
      if why~word(1)\=="OK" then return .UmiResult~new("REFUSED", "", "cREXX typed call:" why, "", gen, 0)
      crexxRet=why~word(2)
    end
  end
  else if personality=="rust" then do
    /* dev39: Rust: no job code runs; the source names the job, the argument goes as its bytes */
    program=entry; argument=args~string
  end
  else if personality=="java" then do
    /* dev36: Java: the program is "method arg" (Muse's guest: a static method, one int argument or none); the job's
       classes are input slots ahead of the provision's */
    a=args~string~strip
    if a\=="" & \datatype(a, "W") then return .UmiResult~new("REFUSED", "", "a Java job's argument is one whole number or none", "", gen, 0)
    if entry~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_")>0 then
      return .UmiResult~new("REFUSED", "", "entry" entry "is not a Java method name", "", gen, 0)
    cl=.array~new
    do k over jars[sha]; d=.directory~new; d["name"]=k[1]; d["kind"]="INPUT"; d["cap"]=k[2]~length; d["bytes"]=k[2]; cl~append(d); end
    if handler\==.nil then do c over .array~of("org/netrexx/umi/UmiService.class", "org/netrexx/umi/UmiServiceException.class")      /* dev69: the pinned ones of the bundle, unless the job brings its own */
      have=.false; do k over jars[sha]; if k[1]==c then have=.true; end; if have then iterate
      f=.UmiNativeHost~bankConfig("java")["bundle"]"/umi-classes/"c; b=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
      d=.directory~new; d["name"]=c; d["kind"]="INPUT"; d["cap"]=b~length; d["bytes"]=b; cl~append(d)
    end
    do s over slots; cl~append(s); end
    if cl~items>64 then return .UmiResult~new("REFUSED", "", cl~items "classes and slots: more than the 64 of the transport", "", gen, 0)
    slots=cl
    program=entry; if a\=="" then program=entry a
    argument=""
  end
  else do
  /* the program: line 1 dispatches to the entry routine (it takes the blank line the parent left for the main
     program, so error line numbers still match), then the package, then the .umifiles/.umilog adapter */
  src=loaded[sha]
  disp='.local["UMIFILES"]=.UmiNativeFiles~new; .local["UMILOG"]=.UmiNativeLog~new;' ,
       'parse arg umi_j "0a"x umi_s "0a"x umi_a; return' entry'(umi_a, umi_j, umi_s)'
  if src~left(1)=="0a"x then program=disp || src; else program=disp || "0a"x || src
  program=program || "0a"x || .UmiNativeHost~adapter
  if handler\==.nil then program=program~changeStr('.local["UMILOG"]=.UmiNativeLog~new;', '.local["UMILOG"]=.UmiNativeLog~new; .local["UMISERVICE"]=.UmiNativeMessages~new;', 1) || "0a"x || .resources~UmiMessageAdapter~makeString("L", "0a"x)
  argument=job || "0a"x || step || "0a"x || args~string
  end
  if personality\=="rexx" then if program~length>self~SRC_MAX | argument~length>self~ARG_MAX then
    return .UmiResult~new("REFUSED", "", "program" program~length "or argument" argument~length "bytes: more than 1 MiB (the" personality "guest)", "", gen, 0)
  frameMax=self~FRAME_MAX; more=0
  if personality=="rexx" then do                          /* dev70 */
    frameMax=self~WIDE_MAX; kept=0; room=self~SLOTS_MAX; big=.false
    if transport=="bank" then if var("PROFILE") then if profile\==.nil then big=profile["heap"]>0
    if big then room=2*room
    do s over slots; if s["kind"]\=="INPUT" then kept+=s["cap"]; end
    if kept>room then return .UmiResult~new("REFUSED", "", "WORK and OUTPUT slots of" kept "bytes together: this guest has" room, "", gen, 0)
    if kept>self~SLOTS_MAX then more=16                   /* they lie in its built-in heap, which UmiProfile counted as unused */
  end
  inv+=1; g=gen; i=inv
  /* dev35: over the banks each invocation boots its own guest: one fresh identity serves as the boot generation, the
     header's sequence, generation and invocation, and the frame's generation and invocation, as in ChatGPT's driver */
  if transport=="bank" then do; g=gen*1000000+inv; i=g; end
  req=.mutablebuffer~new
  req~append("UMIIN001", le(g, 8), le(i, 8), le(utcMicros(), 8), le(program~length, 4), le(argument~length, 4), le(slots~items, 4), le(0, 4))
  req~append(program, argument)
  do s over slots
    k=wordpos(s["kind"], "INPUT WORK OUTPUT")
    req~append(le(k, 4), le(s["name"]~length, 4), le(s["cap"], 4), le(s["bytes"]~length, 4), s["name"], s["bytes"])
  end
  if req~length>=frameMax then return .UmiResult~new("REFUSED", "", "program" program~length", argument" argument~length "and slots make a frame of" req~length "bytes: more than" frameMax, "", gen, 0)
  rq=dir"/nreq."g"."i; rs=dir"/nresp."g"."i; er=dir"/nerr."g"."i; rcf=dir"/nrc."g"."i; pf=dir"/npid."g"."i
  if transport=="bank" then do
    req~append("a5"x)                                    /* the bank frame's final byte (ChatGPT's dev38 entry) */
    lastFrame=req~string                                 /* dev39: what was sent, for a witness that answers about it */
    x=self~bankExchange(req~string, g, deadlineMs, g, handler, more)
    if x["status"]=="STOPPED" then return .UmiResult~new("STOPPED", "", "the µMI was stopped by its MI", "", g, i)
    if x["status"]=="DEADLINE" then do
      ignore=self~restart("deadline" deadlineMs "ms passed in invocation" i)
      return .UmiResult~new("DEADLINE", "", x["msg"], "", g, i)
    end
    if x["status"]=="REFUSED" then return self~refuse(x["msg"], g, i)
    call umiPublish er, x["log"]
    if x["rc"]\=="0" then do                    /* QEMU or the guest failed: its own last word, from the QEMU log */
      lw=x["log"]~strip("T", "0a"x); lw=lw~substr(lw~lastPos("0a"x)+1)~translate("  ", "0d0a"x)
      m=x["rc"]":" lw~substr(1, min(160, lw~length))
      lastLogs["JobErrors"]=x["log"]; ignore=self~restart(m)
      return .UmiResult~new("CRASHED", "", m, "", g, i)
    end
    r=self~judge(x["frame"], er, x["rc"], slots, g, i, x["t0"])
    call SysFileDelete er; call SysFileDelete x["frame"]
    if r~status\=="CRASHED" & r~status\=="REFUSED" then address system "rm -rf --" umiQuote(x["dir"])   /* kept after a fault, as evidence */
    return r
  end
  call umiPublish rq, req~string
  inner="echo $$ >" umiQuote(pf)"; " bankEnds(deadlineMs) umiQuote(elf) "<" umiQuote(rq) ">" umiQuote(rs) "2>" umiQuote(er)"; echo $? >" umiQuote(rcf".tmp")"; mv" umiQuote(rcf".tmp") umiQuote(rcf)
  call bankStart "setsid unshare -rn sh -c" umiQuote(inner)
  t0=time("E"); pid=0
  do forever
    if pid=0 then if SysFileExists(pf) then do; p=linein(pf); call stream pf, "c", "close"; if datatype(p, "W") then pid=p; end
    if SysFileExists(rcf) then leave
    if self~stopped then do; call bankKill bankPid(pid, pf); pid=0; return .UmiResult~new("STOPPED", "", "the µMI was stopped by its MI", "", g, i); end
    if (time("E")-t0)*1000>deadlineMs then do
      call bankKill bankPid(pid, pf)
      do 200 until SysFileExists(rcf); call SysSleep 0.01; end
      lastLogs["JobErrors"]=umiTail(er, 2000); pid=0
      ignore=self~restart("deadline" deadlineMs "ms passed in invocation" i)
      return .UmiResult~new("DEADLINE", "", "no reply within" deadlineMs "ms: the child's process group killed by the parent", "", g, i)
    end
    call SysSleep 0.005
  end
  pid=0
  rc=linein(rcf); call stream rcf, "c", "close"
  r=self~judge(rs, er, rc~strip, slots, g, i, t0)
  do f over .array~of(rq, rs, er, rcf, pf); call SysFileDelete f; end      /* the invocation's files go with it */
  return r

/* dev68: one message of the guest in the slot of the UP bank, and its answer in DOWN (mailbox ABI 2: headers at +0x3000, data
   at +0x4000, 4096 bytes each way; the sequence written last on both sides).  m is the header as read once; it is judged as
   hostile input: "" when served, else what was wrong, and the run is ended.
     operation 1  a request: "OP LENGTH" LF and its first bytes      2  its next bytes      3  the answer's next bytes
     operations 17, 18 and 19 (dev70, the wide slot): the same three, with their data at +0x100000, up to 1 MiB each way
     status    0  the answer: "LENGTH" LF and its first bytes, or, after 3, its next      1  send on      2  an error: its text
   A request of up to 1 MiB (wide: 32 MiB) goes in as many messages as it needs.  An error of the handler is an answer, not a breach. */
::constant SLOT_SIZE 4096
::constant WIDE_SLOT 1048576
::attribute messages get        /* dev71: how many messages the last run that asked its MI sent: a count for tests and logs */
::method message private
  expose personality messages
  use strict arg m, up, down, id, inv, sv, handler
  numeric digits 24
  k=ule(m, 1, 8); n=ule(m, 25, 4); op=ule(m, 29, 4)
  if k\=sv["seq"]+1 | ule(m, 9, 8)\=id | ule(m, 17, 8)\=inv | m~substr(33)\==copies("00"x, 8) then return "a message that is not the next one of this run"
  wide=op>16; size=self~SLOT_SIZE; at=16384; ask=.UmiHost~SVC_DATA_MAX; most=self~ANSWER_MAX
  /* dev71: the Java guest takes the wide slot too (Muse, Java µMI dev78); what it may ask and get in all stays 1 MiB and 8 MiB */
  if wide then do; if wordpos(personality, "rexx java")=0 then return "a message of no known kind"; op-=16; size=self~WIDE_SLOT; at=self~WIDE_SLOT; if personality=="rexx" then do; ask=self~ASK_MAX; most=ask; end; end
  messages=k
  if n>size then return "a message of" n "bytes"
  data=bankPeek(up, at, n)
  if data~length\=n then return "a message that cannot be read"
  status=0; ans=""
  select
    when op=1 then do
      if sv["op"]\=="" then return "a request inside a request"
      e=data~pos("0a"x); if e=0 | e>90 then return "a request without its first line"
      l=data~left(e-1); parse var l what want
      if l\==what want | \umiToken(what) | what~length>64 then return "a request without its first line"
      if wordpos(what, handler~umiOps)=0 then return "service operation" umiCut(what, 64) "is not offered"
      if \umiCanonical(want) then return "a request of no length"
      if want>ask then return "service data of" umiCut(want, 20) "bytes: more than" ask
      sv["op"]=what; sv["want"]=want; sv["in"]=.mutableBuffer~new(data~substr(e+1), want+1); sv["out"]=""; sv["at"]=1
    end
    when op=2 then do
      if sv["op"]=="" | n=0 then return "more of no request"
      sv["in"]~append(data)
    end
    when op=3 then do
      if sv["op"]\=="" | n\=0 | sv["at"]>sv["out"]~length then return "a question for more of no answer"
      ans=sv["out"]~substr(sv["at"], min(size, sv["out"]~length-sv["at"]+1)); sv["at"]+=ans~length
    end
    otherwise return "a message of no known kind"
  end
  if op<3 then do
    if sv["in"]~length>sv["want"] then return "a request longer than it said"
    if sv["in"]~length<sv["want"] then status=1
    else do
      r=self~handled(handler, sv["op"], sv["in"]~string, most); sv["op"]=""; sv["in"]=""
      if r[1] then do
        ans=r[2]~length"0a"x||r[2]
        if ans~length>size then do; sv["out"]=ans; sv["at"]=size+1; ans=ans~left(size); end
      end
      else do; status=2; ans=r[2]; end
    end
  end
  call bankPoke down, at, ans
  call bankPoke down, 12296, le(id, 8) || le(inv, 8) || le(ans~length, 4) || le(status, 4)
  sv["seq"]=k; call bankPoke down, 12288, le(k, 8)
  return ""
::method handled private
  use strict arg handler, op, data, most
  signal on syntax
  a=handler~umiService(op, data)~string
  if a~length>most then return .array~of(.false, "93.900 an answer of" a~length "bytes, more than" most)
  return .array~of(.true, a)
syntax:
  co=condition("O"); t=(co["CODE"] co["MESSAGE"]~string)~translate("  ", "0d0a"x)
  return .array~of(.false, t~substr(1, min(self~MSG_MAX, t~length)))

/* dev54: one UMIIN001 frame built by someone else (ChatGPT's cREXX grid adapter, grid_stdio_v2.py) through this
   parent's own bank transport to a fresh cREXX guest, and the guest's UMIOUT01 frame back as it wrote it.  The caller
   judges the answer (the adapter's decode_response_v2 does); this method checks only that it is a bank frame and
   that QEMU and the guest ended as a served invocation does.  Returns a directory: status OK (reply: the bytes),
   REFUSED, DEADLINE, STOPPED or CRASHED, and msg.  The frame goes through unchanged; the bank id is its generation. */
::method exchangeFrame
  expose transport personality
  use strict arg frame, deadlineMs
  numeric digits 24
  r=.directory~new; r["reply"]=""; r["msg"]=""
  if transport\=="bank" | personality\=="crexx" then do; r["status"]="REFUSED"; r["msg"]="exchangeFrame is for the cREXX personality over the banks"; return r; end
  if \umiCanonical(deadlineMs) | deadlineMs=0 then do; r["status"]="REFUSED"; r["msg"]="bad deadline"; return r; end
  if frame~length<45 | frame~left(8)\=="UMIIN001" | frame~right(1)\=="a5"x then do
    r["status"]="REFUSED"; r["msg"]="not a UMIIN001 bank frame ending a5"; return r
  end
  /* the bank id is the frame's own generation and the run header carries its own invocation, as ChatGPT's qualify.py
     does; the guest refuses (exit 35) a frame whose generation or invocation differ from the header's (dev54's first
     tries used a sequence of its own, then generation = invocation, and were refused) */
  g=c2d(reverse(frame~substr(9, 8))); i=c2d(reverse(frame~substr(17, 8)))
  if g=0 | i=0 then do; r["status"]="REFUSED"; r["msg"]="the frame's generation or invocation is 0"; return r; end
  x=self~bankExchange(frame, g, deadlineMs, i)
  r["status"]=x["status"]; if x~hasIndex("msg") then r["msg"]=x["msg"]
  if x["status"]\=="OK" then return r
  if x["rc"]\=="0" then do
    lw=x["log"]~strip("T", "0a"x); lw=lw~substr(lw~lastPos("0a"x)+1)~translate("  ", "0d0a"x)
    r["status"]="CRASHED"; r["msg"]=x["rc"]":" lw~left(min(160, lw~length)); return r
  end
  f=x["frame"]; r["reply"]=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
  address system "rm -rf --" umiQuote(x["dir"])
  return r

/* dev35: one invocation through a fresh QEMU guest and its own DOWN/UP banks (ChatGPT's dev38 commissioning layout:
   boot UMIBNK01 at DOWN+0, readiness UMIBRD01 at UP+0, run header at +0x1000 with its sequence word written last,
   UMIWIRE1 envelope at +0x2000, the frame in bulk at +0x200000), flag 0: the guest exits as soon as it has answered.
   DOWN is read back before the sequence word goes in.  UP is read only after QEMU has exited, once, bounds first. */
::constant BANK 16777216
::constant BULK 2097152
::method bankExchange private
  expose bank dir pid profile personality
  use strict arg frame, id, deadlineMs, inv=(id), handler=.nil, more=0
  /* dev54: id is the generation (the bank's, and the frame's); inv the frame's invocation.  run's frames have inv = id,
     so for them nothing changes; a frame built elsewhere (exchangeFrame) has its own, which the guest checks against
     the run header's and answers with: the header, the sequence words and the UP header carry the frame's inv. */
  numeric digits 24
  x=.directory~new; x["t0"]=time("E")
  most=self~FRAME_MAX; if personality=="rexx" then most=self~WIDE_MAX
  if frame~length>most then do; x["status"]="REFUSED"; x["msg"]="frame of" frame~length "bytes: more than" most; return x; end
  bd=dir"/bank."id; x["dir"]=bd
  address system "umask 077; rm -rf --" umiQuote(bd) "&& mkdir --" umiQuote(bd) "&& truncate -s" self~BANK umiQuote(bd"/down.bin") umiQuote(bd"/up.bin")
  down=bd"/down.bin"; up=bd"/up.bin"
  hold=bank["hold"]                                      /* dev38: 1 = the guest holds its answer until the ACK */
  call bankPoke down, 0, "UMIBNK01" || le(id, 8) || le(self~BANK, 8) || le(hold, 8)
  ram=bank["ram"]; need=ram+.UmiProfile~OVERHEAD; image=bank["bundle"]"/guest-ram-preloaded.bin"
  if var("PROFILE") then if profile\==.nil then do; ram=profile["ram"]; need=profile["need"]+more; image=profile["file"]; end      /* dev66 */
  cmd=umiQuote(bank["qemu"])
  if bank["firmware"]\=="" then cmd=cmd "-L" umiQuote(bank["firmware"])
  cmd=cmd "-machine pc,accel="bank["accel"]",memory-backend=ram -m" ram"M,slots=2,maxmem=2G -smp 1 -nodefaults -display none -no-reboot -nic none" ,
    "-object memory-backend-file,id=ram,size="ram"M,mem-path="image",share=off,prealloc=off,readonly=on,rom=off" ,
    "-object memory-backend-file,id=down,mem-path="down",size=16M,share=on,readonly=on,rom=on -device pc-dimm,id=d0,memdev=down,addr=0x100000000" ,
    "-object memory-backend-file,id=up,mem-path="up",size=16M,share=on -device pc-dimm,id=d1,memdev=up,addr=0x101000000" ,
    "-device isa-debug-exit,iobase=0xf4,iosize=0x04 -serial none -monitor none"
  if bank["cpu"]\=="" then cmd=cmd "-cpu" bank["cpu"]          /* dev38: Python needs RDRAND */
  if bank["boot"]=="rom" then cmd=cmd "-bios" umiQuote(bank["rom"]) "-global apic-common.vapic=off"
  else cmd=cmd "-kernel" umiQuote(bank["bundle"]"/preload-jump.elf")
  pf=bd"/qemu.pid"; ef=bd"/exit"; lg=bd"/qemu.log"; sf=bd"/slot"
  gs=.UmiNativeHost~guestSlots
  /* dev66: and the memory for it.  What a guest may write must be there; it waits for it as for a slot.
     Two parents can see the same free memory at once: this keeps a host from being filled by guests that wait their turn,
     it is not a reservation. */
  tm=time("E")
  do forever
    free=.UmiProfile~available
    if free<0 | free>=need then leave
    if self~stopped then do; x["status"]="STOPPED"; return x; end
    if time("E")-tm>gs["wait"] then do; x["status"]="DEADLINE"; x["msg"]="no memory within" gs["wait"] "s for a guest that may need" need "MiB:" free "MiB are free"; return x; end
    call SysSleep 0.25
  end
  take=slotTake(gs, sf)                      /* dev40: one of N slot locks first, held on fd 9 by this shell and QEMU */
  if take\=="" then phase="slot"; else phase="ready"
  inner="echo $$ >" umiQuote(pf)";" take bankEnds(deadlineMs, handler\==.nil) cmd ">" umiQuote(lg) "2>&1; echo $? >" umiQuote(ef".tmp")"; mv" umiQuote(ef".tmp") umiQuote(ef)
  call bankStart "setsid sh -c" umiQuote(inner)
  pid=0; ts=time("E")
  sv=.directory~new; sv["seq"]=0; sv["op"]=""; sv["want"]=0; sv["in"]=""; sv["out"]=""; sv["busy"]=-1      /* dev68 */
  do forever
    if pid=0 then if SysFileExists(pf) then do; p=linein(pf); call stream pf, "c", "close"; if datatype(p, "W") then pid=p; end
    if SysFileExists(ef) then leave
    if self~stopped then do; call bankKill bankPid(pid, pf); pid=0; x["status"]="STOPPED"; return x; end
    if phase=="slot" then do
      if SysFileExists(sf) then do
        k=linein(sf); call stream sf, "c", "close"
        x["slot"]=k; x["slotWait"]=format(time("E")-ts, , 3); x["t0"]=time("E"); phase="ready"   /* the deadline starts now */
      end
      else if time("E")-ts>gs["wait"] then do
        call bankKill bankPid(pid, pf); pid=0
        x["status"]="DEADLINE"; x["msg"]="no guest slot within" gs["wait"] "s: all" gs["n"] "slots in" gs["dir"] "were held"; return x
      end
      call SysSleep 0.01; iterate
    end
    if (time("E")-x["t0"])*1000>deadlineMs then do
      call bankKill bankPid(pid, pf); pid=0
      x["status"]="DEADLINE"; x["msg"]="no answer within" deadlineMs "ms ("phase"): the QEMU guest's process group killed by the parent"; return x
    end
    if phase=="ready" then if bankPeek(up, 0, 24)=="UMIBRD01" || le(id, 8) || le(1, 8) then do
      /* the guest is waiting: the frame, its envelope, the header's fields; read back; the sequence word last */
      call bankPoke down, self~BULK, frame
      env="UMIWIRE1" || le(frame~length, 4) || le(0, 4)
      call bankPoke down, 8192, env
      hdr=le(id, 8) || le(inv, 8) || le(16, 4) || copies("00"x, 36)
      call bankPoke down, 4104, hdr
      if bankPeek(down, self~BULK, frame~length)\==frame | bankPeek(down, 8192, 16)\==env | bankPeek(down, 4104, 56)\==hdr then do
        call bankKill bankPid(pid, pf); pid=0; x["status"]="REFUSED"; x["msg"]="DOWN did not read back as written: not published"; return x
      end
      /* dev69: the Java guest sends a message only where its MI says beforehand that it answers: this run's names in the slot of DOWN, sequence 0 */
      if handler\==.nil & personality=="java" then call bankPoke down, 12296, le(id, 8) || le(inv, 8) || le(0, 4) || le(17, 4)   /* dev71: 17 says that the wide slot is served (Muse, dev78) */
      call bankPoke down, 4096, le(inv, 8)
      phase="answer"
    end
    /* dev38: a holding guest has published its answer (a hint, not yet read): the ACK lets it finalise and exit; the
       answer is read only after QEMU has exited, as for any other guest */
    if handler\==.nil then if phase=="answer" then do          /* dev68: a message in the slot? */
      m=bankPeek(up, 12288, 40)
      if m~length=40 then if ule(m, 1, 8)\=sv["seq"] then do
        th=time("E"); why=self~message(m, up, down, id, inv, sv, handler); x["t0"]+=time("E")-th
        if why\=="" then do; call bankKill bankPid(pid, pf); pid=0; x["status"]="REFUSED"; x["msg"]=why; return x; end
        sv["busy"]=time("E"); iterate
      end
      if sv["busy"]>=0 then if time("E")-sv["busy"]<0.05 then do; call SysSleep 0.0005; iterate; end    /* more is likely */
    end
    if hold=1 then if phase=="answer" then if bankPeek(up, 4096, 8)==le(inv, 8) then do
      call bankPoke down, 20480, le(inv, 8); phase="acked"
    end
    call SysSleep 0.01
  end
  pid=0
  st=linein(ef); call stream ef, "c", "close"; st=st~strip
  x["log"]=umiTail(lg, 4000)
  /* QEMU's isa-debug-exit gives (code<<1)|1: 33 is the guest's success exit; anything else is a fault */
  if st\=="33" then do
    x["status"]="OK"; x["rc"]="QEMU exit" st; x["frame"]=bd"/none"
    /* dev38: what the guest's exit says (QEMU's isa-debug-exit gives code*2+1).  49: the Python guest refused its clock
       or entropy at boot (it fails closed when TSC calibration is disturbed, e.g. by busy guests on a loaded host,
       Muse's finding); CRASHED like any fault, so UmiJobs runs the item again on a fresh guest. */
    if st=="49" then x["rc"]="QEMU exit 49 (the guest refused its clock or entropy at boot)"
    if st=="45" then x["rc"]="QEMU exit 45 (the guest could not set up: its memory record, its slots or its heap)"      /* dev67 */
    if personality=="rexx" then do                        /* dev70 */
      if st=="47" then x["rc"]="QEMU exit 47 (the result is over 14 MiB, or an output slot is not as given)"
      if st=="49" then x["rc"]="QEMU exit 49 (result, logs and output slots together are over the 14 MiB of the UP bank)"
    end
    if st=="35" then x["rc"]="QEMU exit 35 (the guest refused the request or the job)"
    return x
  end
  if phase=="ready" | phase=="slot" then do; x["status"]="REFUSED"; x["msg"]="the guest exited 33 without saying it was ready"; return x; end
  if hold=1 & phase\=="acked" then do; x["status"]="REFUSED"; x["msg"]="the guest exited 33 before it was acknowledged"; return x; end
  h=bankPeek(up, 4096, 64)
  /* dev45: the refusal names the bytes, so the guest's owner can diagnose it from the report alone */
  w=le(inv, 8) || le(id, 8) || le(inv, 8) || le(16, 4) || copies("00"x, 36)
  if h\==w then do; x["status"]="REFUSED"; x["msg"]="UP run header is not this invocation's: first 28 bytes" h~left(28)~c2x", want" w~left(28)~c2x; return x; end
  e=bankPeek(up, 8192, 16); n=c2d(reverse(e~substr(9, 4)))
  if e~left(8)\=="UMIWIRE1" | e~right(4)\==le(0, 4) | n<64 | n>most then do; x["status"]="REFUSED"; x["msg"]="UP envelope is not UMIWIRE1 with 64 B to" most "bytes"; return x; end
  call umiPublish bd"/frame", bankPeek(up, self~BULK, n)                      /* the one snapshot, then judged */
  x["status"]="OK"; x["rc"]="0"; x["frame"]=bd"/frame"
  return x

/* the response, read as hostile input: one snapshot; exact header, sizes and identity; every approved output in
   order and within its capacity; exact EOF.  A child that exits other than 0 is CRASHED whatever it wrote. */
/* dev41: the GA µMI over the mailbox ABI 2 banks (umi_abi2_witness dev4's layout) with ABI 1 text envelopes, as the GA
   package's own parent drives it: boot line "UMI ABI2 BOOT v=1 gen=1" at DOWN+0; readiness "UMI ABI2 READY gen=1" and
   the personality line at UP+0; the job (a GADR slot directory, built by the caller, e.g. GaJob~blob) in Bulk IN at
   +0x200000, the run envelope at +0x2000, the run header at +0x1000 with the sequence word written last; the completion
   header at UP+0x1000, the response envelope at UP+0x2000, the output in Bulk OUT at UP+0x200000.
   dev42: the guest is resident, as its design intends: one guest per µMI generation takes invocations 1, 2, 3 ...
   Between invocations it is frozen (SIGSTOP, every thread seen stopped): it busy-waits on DOWN (PAUSE), so an idle
   guest would otherwise burn a whole CPU, and a frozen one cannot write UP while the parent reads it.  The parent
   knows when it froze it, so a frozen guest is never mistaken for a hung one; the guest's TSC stamps are per
   invocation, so the jump across a freeze does not enter them.  The CPU slot (dev40) is held by a helper for the
   boot and each invocation only, not by a frozen guest.  Anything other than an OK answer or the guest's own refusal
   ends the guest (the next invocation boots a fresh one).  GRID_UMI_RESIDENT=0: a fresh guest per invocation (dev41).
   A job the guest refuses (GA REFUSED ...) is the job's own error, like a Python exception. */
::method gaRun private
  expose bank dir pid gen inv lastLogs lastOut ga
  use strict arg entry, job, step, attempt, blob, deadlineMs
  numeric digits 24
  inv+=1; g=gen*1000000+inv; i=g
  if blob~length=0 | blob~length>self~BANK-self~BULK then return .UmiResult~new("REFUSED", "", "a GA job of" blob~length "bytes: not 1 to 14 MiB", "", g, i)
  if \var("GA") then ga=.nil
  if ga\==.nil then if ga["gen"]\=gen then do; call gaEnd ga["pid"], ga["bd"]"/exit", ga["bd"]; ga=.nil; end   /* a restart ended it */
  nl="0a"x
  gs=.UmiNativeHost~guestSlots
  hp=slotAcquire(gs, dir, self)                  /* dev40's CPU slot, for this invocation (and a boot) only */
  if hp=="STOPPED" then return .UmiResult~new("STOPPED", "", "the µMI was stopped by its MI", "", g, i)
  if hp=="TIMEOUT" then return .UmiResult~new("DEADLINE", "", "no guest slot within" gs["wait"] "s: all" gs["n"] "slots in" gs["dir"] "were held", "", g, i)
  t0=time("E"); why=""; tick=0
  if ga==.nil then do                            /* boot a guest */
    bd=dir"/bank."g
    address system "umask 077; rm -rf --" umiQuote(bd) "&& mkdir --" umiQuote(bd) "&& truncate -s" self~BANK umiQuote(bd"/down.bin") umiQuote(bd"/up.bin")
    call bankPoke bd"/down.bin", 0, "UMI ABI2 BOOT v=1 gen=1" || nl
    cmd=umiQuote(bank["qemu"]) "-machine pc,accel="bank["accel"]",memory-backend=ram -m 32M,slots=2,maxmem=1G -smp 1 -nodefaults -display none -no-reboot -nic none" ,
      "-object memory-backend-file,id=ram,size=32M,mem-path="bank["bundle"]"/preload.bin,share=off,prealloc=off,readonly=on,rom=off" ,
      "-object memory-backend-file,id=down,mem-path="bd"/down.bin,size=16M,share=on,readonly=on,rom=on -device pc-dimm,id=d0,memdev=down,addr=0x100000000" ,
      "-object memory-backend-file,id=up,mem-path="bd"/up.bin,size=16M,share=on -device pc-dimm,id=d1,memdev=up,addr=0x101000000" ,
      "-bios" umiQuote(bank["rom"]) "-global apic-common.vapic=off -serial file:"bd"/serial.log -monitor none -pidfile" umiQuote(bd"/qemu.self.pid")
    pf=bd"/qemu.pid"; ef=bd"/exit"
    me=SysQueryProcess("PID")                    /* dev68: a resident guest ends with its parent */
    inner="echo $$ >" umiQuote(pf)"; ( while kill -0" me "2>/dev/null; do sleep 1; done; kill -9 -- -$$ ) & w=$!;" cmd ">" umiQuote(bd"/qemu.log") "2>&1; r=$?; kill $w; echo $r >" umiQuote(ef".tmp")"; mv" umiQuote(ef".tmp") umiQuote(ef)
    call bankStart "setsid sh -c" umiQuote(inner)
    ga=.directory~new; ga["bd"]=bd; ga["gen"]=gen; ga["pid"]=0; ga["q"]=0; ga["inv"]=0; ga["boots"]=1
    do forever                                   /* readiness at UP+0 */
      if ga["pid"]=0 then if SysFileExists(pf) then do; p=linein(pf); call stream pf, "c", "close"; if datatype(p, "W") then do; ga["pid"]=p; pid=p; end; end
      if SysFileExists(ef) then do; why="QEMU exited" gaLast(bd"/qemu.log") "before it was ready"; leave; end
      if self~stopped then do; call gaEnd bankPid(ga["pid"], pf), ef, bd; ga=.nil; call slotRelease hp; return .UmiResult~new("STOPPED", "", "the µMI was stopped by its MI", "", g, i); end
      if (time("E")-t0)*1000>deadlineMs then do; why="no readiness within" deadlineMs "ms"; leave; end
      if bankPeek(bd"/up.bin", 0, 47)=="UMI ABI2 READY gen=1"nl"personality=rexxos_umi_ga " then leave
      tick+=1; if tick//20=0 then if gaConsole(bd"/serial.log")~pos("GA FAULT")>0 then do; why=gaFault(bd); leave; end
      call SysSleep 0.001
    end
    if why=="" then do
      qf=bd"/qemu.self.pid"
      do 200 until SysFileExists(qf); call SysSleep 0.005; end
      if SysFileExists(qf) then do; q=linein(qf); call stream qf, "c", "close"; if datatype(q, "W") then ga["q"]=q; end
      if ga["q"]<2 then why="QEMU wrote no pidfile"
    end
  end
  else do                                        /* thaw the resident guest */
    bd=ga["bd"]; pid=ga["pid"]
    if SysKill(ga["q"], 18)\=0 then why="the resident guest's QEMU is gone"
  end
  bd=ga["bd"]; down=bd"/down.bin"; up=bd"/up.bin"; ef=bd"/exit"
  k=ga["inv"]+1
  if why=="" then do                             /* publish invocation k: Bulk IN, envelope, header, read back, sequence last */
    env="v=1"nl"gen=1"nl"inv="k||nl"op=RUN"nl"pkg_sha256="self~class~gaFitness(entry)||nl"entry="entry||nl"job="job||nl ,
        || "step="step||nl"attempt="attempt||nl"args_off=0"nl"args_len="blob~length||nl"args_sha256="umiSha(blob)||nl ,
        || "deadline_ms="deadlineMs||nl"keys="nl
    hdr=le(1, 8) || le(k, 8) || le(env~length, 4) || le(0, 4)
    call bankPoke down, self~BULK, blob
    call bankPoke down, 8192, env
    call bankPoke down, 4104, hdr
    if bankPeek(down, self~BULK, blob~length)\==blob | bankPeek(down, 8192, env~length)\==env | bankPeek(down, 4104, 24)\==hdr then why="DOWN did not read back as written: not published"
    else call bankPoke down, 4096, le(k, 8)
  end
  if why=="" then do forever                     /* the completion's sequence word, written last */
    if bankPeek(up, 4096, 8)==le(k, 8) then leave
    if SysFileExists(ef) then do; why="QEMU exited" gaLast(bd"/qemu.log") "before the completion"; leave; end
    if self~stopped then do; call gaEnd ga["pid"], ef, bd; ga=.nil; call slotRelease hp; return .UmiResult~new("STOPPED", "", "the µMI was stopped by its MI", "", g, i); end
    if (time("E")-t0)*1000>deadlineMs then do
      call gaEnd ga["pid"], ef, bd; ga=.nil; call slotRelease hp
      ignore=self~restart("deadline" deadlineMs "ms passed in invocation" i)
      return .UmiResult~new("DEADLINE", "", "no completion within" deadlineMs "ms: the QEMU guest's process group killed by the parent", "", g, i)
    end
    tick+=1; if tick//20=0 then if gaConsole(bd"/serial.log")~pos("GA FAULT")>0 then do; why=gaFault(bd); leave; end
    call SysSleep 0.001
  end
  /* dev48: the guest prints its console line just after it publishes the completion (ga_guest.asm); under KVM the
     parent saw the completion and froze the guest before the line was out (Tom's KVM run, umikvm5).  Wait for it,
     at most half a second: it is diagnostics, so its absence delays nothing else. */
  if why=="" then do w=1 to 250
    if gaConsole(bd"/serial.log")~pos("GA RUN inv="k" ")>0 then leave
    call SysSleep 0.002
  end
  if why=="" then if \gaFreeze(ga["q"]) then why="the guest could not be frozen to read its completion"
  call slotRelease hp
  con=gaConsole(bd"/serial.log")
  con=con~substr(max(1, con~pos("GA RUN inv="k" "))); lastLogs["JobOutput"]=con~substr(1, min(con~length, 4096)); lastLogs["JobErrors"]=""
  if why\=="" then do
    call gaEnd ga["pid"], ef, bd; ga=.nil
    ignore=self~restart(why)
    return .UmiResult~new("CRASHED", "", why, "", g, i)
  end
  d=bankPeek(up, 2048, 1024); lastLogs["Diagnostics"]=d~left(max(0, d~pos("0a"x)-1))     /* dev48: UP+0x800, the guest's clock line */
  r=self~gaJudge(up, k, g, i, t0)               /* the guest is frozen: UP cannot change while it is read */
  if r~status\=="OK" & r~status\=="REXX_ERROR" then ga=.nil      /* refused: the restart has already killed its group */
  else if value("GRID_UMI_RESIDENT",,"ENVIRONMENT")\=="0" then ga["inv"]=k                  /* stays, frozen */
  else do; call gaEnd ga["pid"], ef, bd; ga=.nil; address system "rm -rf --" umiQuote(bd); end
  return r
::method gaDiagnostics unguarded               /* dev48: the GA guest's diagnostics line (UP+0x800) for the last invocation */
  expose lastLogs
  d=lastLogs["Diagnostics"]; if d==.nil then return ""
  return d
::method gaBoots unguarded                     /* dev42: invocations served by the resident guest so far (0: none) */
  expose ga
  if \var("GA") then return 0
  if ga==.nil then return 0
  return ga["inv"]

/* dev41: the completion, judged from one read of each region after the guest has gone */
::method gaJudge private
  use strict arg up, k, g, i, t0
  numeric digits 24
  h=bankPeek(up, 4096, 32)
  if ule(h, 1, 8)\=k | ule(h, 9, 8)\=1 | ule(h, 17, 8)\=k then return self~refuse("UP completion header is not generation 1 invocation" k, g, i)
  n=ule(h, 25, 4)
  if ule(h, 29, 4)\=0 then return self~refuse("UP completion header has a nonzero reserved word", g, i)
  if n<1 | n>4096 then return self~refuse("response envelope of" n "bytes: not 1 to 4096", g, i)
  t=bankPeek(up, 8192, n)
  if t~right(1)\=="0a"x then return self~refuse("response envelope does not end with LF", g, i)
  if t~verify(xrange("20"x, "7e"x) || "0a"x)>0 then return self~refuse("response envelope holds a byte that is not printable ASCII or LF", g, i)
  e=.directory~new
  do line over t~left(n-1)~makeArray("0a"x)
    parse var line key "=" v
    if pos("=", line)=0 | key=="" then return self~refuse("response envelope line" umiCut(line, 40) "is not key=value", g, i)
    if wordpos(key, "v gen inv status code msg out_off out_len out_sha256 steps")=0 then return self~refuse("response envelope key" umiCut(key, 32) "is not one of ABI 1's", g, i)
    if e~hasIndex(key) then return self~refuse("response envelope key" key "appears twice", g, i)
    e[key]=v
  end
  do key over .array~of("v", "gen", "inv", "status", "msg", "out_off", "out_len", "steps")
    if \e~hasIndex(key) then return self~refuse("response envelope has no" key, g, i)
  end
  if e["v"]\=="1" | e["gen"]\=="1" | e["inv"]\==k then return self~refuse("response envelope is not v=1 gen=1 inv="k, g, i)
  if \umiCanonical(e["out_off"]) | \umiCanonical(e["out_len"]) | \umiCanonical(e["steps"]) then return self~refuse("response out_off, out_len or steps is not a canonical number", g, i)
  if e["out_off"]\=0 then return self~refuse("response out_off is" e["out_off"]", not 0", g, i)
  ol=e["out_len"]
  if ol>self~BANK-self~BULK then return self~refuse("response out_len" ol "is beyond Bulk OUT", g, i)
  if e["status"]=="REFUSED" then do
    if ol\=0 | e["steps"]\=0 then return self~refuse("a refused GA job declared output or steps", g, i)
    if e["msg"]~left(11)\=="GA REFUSED " then return self~refuse("a refusal whose message is not GA REFUSED ...", g, i)
    if bankPeek(up, self~BULK, 64)\==copies("00"x, 64) then return self~refuse("a refused GA job left bytes in Bulk OUT", g, i)
    return .UmiResult~new("REXX_ERROR", "", e["msg"], "", g, i, umiSha(""), time("E")-t0, 0)
  end
  if e["status"]\=="OK" then return self~refuse("response status" umiCut(e["status"], 16) "is not OK or REFUSED", g, i)
  if ol<16 then return self~refuse("a completed GA job returned" ol "bytes: shorter than its slot directory", g, i)
  out=bankPeek(up, self~BULK, ol)
  if out~left(4)\=="GADR" | ule(out, 5, 2)\=1 then return self~refuse("GA output does not start with a GADR version 1 directory", g, i)
  cnt=ule(out, 7, 2)
  if cnt<1 | cnt>16 | ule(out, 9, 8)\=ol | 16+24*cnt>ol then return self~refuse("GA output directory: count" cnt", total" ule(out, 9, 8) "for" ol "bytes", g, i)
  do m=0 to cnt-1
    a=17+24*m; id=ule(out, a, 4); fl=ule(out, a+4, 4); off=ule(out, a+8, 8); len=ule(out, a+16, 8)
    if wordpos(d2x(id), "101 102 104 106")=0 | fl\=0 | off<16+24*cnt | off+len>ol | len=0 then return self~refuse("GA output directory entry" m+1 "is out of bounds or unknown", g, i)
  end
  return .UmiResult~new("OK", "", e["msg"], out, g, i, umiSha(out), time("E")-t0, e["steps"])

::method judge private
  expose lastOut lastLogs personality crexxRet
  use strict arg rs, er, rc, slots, g, i, t0
  numeric digits 24
  lastOut=.directory~new; lastLogs=.directory~new
  lastLogs["JobErrors"]=umiTail(er, self~LOG_MAX)
  if rc\=="0" then do
    m="the native child exited" rc "(20/21 malformed request, 22 initialisation, 23 invalid result, 24 transport; else a fault)"
    ignore=self~restart(m)
    return .UmiResult~new("CRASHED", "", m, "", g, i)
  end
  size=stream(rs, "c", "query size"); if \datatype(size, "W") then size=0
  if size<64 then return self~refuse("response of" size "bytes: shorter than its header", g, i)
  if size>64+self~RESULT_MAX+2*self~LOG_MAX+slots~items*(16+16777216) then return self~refuse("response of" size "bytes: larger than the transport allows", g, i)
  d=charin(rs, 1, size); call stream rs, "c", "close"            /* the one snapshot */
  if d~left(8)\=="UMIOUT01" then return self~refuse("response magic is not UMIOUT01", g, i)
  rg=ule(d, 9, 8); ri=ule(d, 17, 8); api=sle(d, 25, 4); prc=sle(d, 29, 4)
  n=ule(d, 33, 4); ne=ule(d, 37, 4); no=ule(d, 41, 4); ns=ule(d, 45, 4); od=ule(d, 49, 8); ed=ule(d, 57, 8)
  if rg\=g | ri\=i then return self~refuse("response is for generation" rg "invocation" ri", awaited" g i, g, i)
  if n>self~RESULT_MAX | no>self~LOG_MAX | ns>self~LOG_MAX then return self~refuse("response result or log longer than the transport allows", g, i)
  outs=.array~new; do k=1 to slots~items; if slots[k]["kind"]=="OUTPUT" then outs~append(k); end
  want=0; if api=0 then want=outs~items
  if ne\=want then return self~refuse("response exports" ne "outputs, awaited" want, g, i)
  if api\=0 & n\=0 then return self~refuse("a failed job returned a result", g, i)
  at=65
  if at+n+no+ns-1>size then return self~refuse("response shorter than its declared result and logs", g, i)
  res=d~substr(at, n); at+=n
  sout=d~substr(at, no); at+=no
  serr=d~substr(at, ns); at+=ns
  do k over outs~section(1, want)
    if at+15>size then return self~refuse("response ends inside an output descriptor", g, i)
    ix=ule(d, at, 4); pr=ule(d, at+4, 4); ln=ule(d, at+8, 4); rv=ule(d, at+12, 4); at+=16
    s=slots[k]
    if ix\=k-1 | (pr\=0 & pr\=1) | rv\=0 | ln>s["cap"] | (pr=0 & ln\=0) then return self~refuse("output descriptor for" s["name"] "is not the one awaited, or over its capacity", g, i)
    if at+ln-1>size then return self~refuse("response ends inside output" s["name"], g, i)
    if pr=1 then lastOut[s["name"]]=d~substr(at, ln)
    at+=ln
  end
  if at\=size+1 then return self~refuse("response has" size+1-at "bytes after its last output", g, i)
  lastLogs["JobOutput"]=sout; lastLogs["JobErrors"]=serr
  lastLogs["dropped"]=od ed
  if api=0 & personality=="crexx" then if var("CREXXRET") then if crexxRet\=="" then do   /* dev46: a typed answer */
    numeric digits 24
    if res~length<16 | res~left(8)\=="CRXRES02" then return self~refuse("typed cREXX answer is not CRXRES02", g, i)
    ty=ule(res, 9, 4); ln=ule(res, 13, 4)
    if res~length\=16+ln then return self~refuse("typed cREXX answer of" res~length "bytes declares a value of" ln, g, i)
    if crexxRet==".int" then do
      if ty\=1 | ln\=8 then return self~refuse("typed cREXX answer is not the .int its signature returns", g, i)
      v=ule(res, 17, 8); if v>=2**63 then v=v-2**64
      res=v
    end
    else do
      if ty\=2 | ln>65536 then return self~refuse("typed cREXX answer is not the .string its signature returns", g, i)
      res=res~substr(17)
    end
  end
  /* dev71: the Java guest (dev78 and before) answers 0 with no error code when an exception leaves the job, and writes "UNCAUGHT class"
     as the last line of its log.  That was handed on as OK with the result 0.  It is the job's error. */
  if api=0 & personality=="java" & res=="0" then do
    last=sout~strip("T", "0a"x); last=last~substr(last~lastPos("0a"x)+1)
    if last~left(9)=="UNCAUGHT " & last~words=2 then do; api=-40; serr="uncaught exception" last~word(2)~translate(".", "/")~left(200)~strip; end
  end
  if api=0 then return .UmiResult~new("OK", "", "program rc" prc, res, g, i, umiSha(res), time("E")-t0, 0)
  msg=serr~strip("T", "0a"x); msg=msg~substr(msg~lastPos("0a"x)+1)
  msg=msg~translate("  ", "0d0a"x); msg=msg~substr(1, min(self~MSG_MAX, msg~length))
  code=abs(api)                    /* the API gives the major code; the guest's error line names the minor */
  if personality=="java" then code=""           /* dev71: an exception; its class is in the message */
  if personality=="python" then code=""         /* dev38: a Python exception: its text is the message */
  if personality=="crexx" then do               /* dev43: the VM could not load or run the module: no result */
    code=""; if msg=="" then msg="the cREXX VM did not load or run the module (API status" api")"
  end
  parse var msg "Error" ec ":" .
  ec=ec~strip; parse var ec en "." em
  if en==code & datatype(em, "W") then code=ec
  return .UmiResult~new("REXX_ERROR", code, msg, "", g, i, umiSha(""), time("E")-t0, 0)
::method refuse private
  use strict arg why, g, i
  ignore=self~restart("protocol broken:" why)
  return .UmiResult~new("REFUSED", "", why, "", g, i, umiSha(""), 0, 0)

/* an approved output of the last invocation; absent is "" */
::method collect
  expose lastOut provision
  use strict arg name
  if \var("PROVISION") then raise syntax 93.900 array("µMI collect: no provision")
  if provision~kindOf(name)\=="OUTPUT" then raise syntax 93.900 array("µMI collect:" umiCut(name, 64) "is not an output slot of the provision")
  b=lastOut[name]; if b==.nil then return ""
  return b
/* the last invocation's job output and errors (the child's stdout and stderr); this transport has no runtime rings */
::method logs unguarded
  expose lastLogs gen
  use strict arg g=(self~gen)
  d=.directory~new
  do n over .UmiLogRing~names
    r=.directory~new; r["total"]=0; r["lost"]=0; r["torn"]=""; r["text"]=""
    if n~left(3)=="Job" then do; t=lastLogs[n]; if t\==.nil then r["text"]=t; end
    else r["torn"]="native commissioning transport v1 has no" n "ring"
    d[n]=r
  end
  return d

/* .umifiles and .umilog for a job in the native guest: the slots are its streams, by logical name */
::method adapter class
  return .resources~UmiNativeAdapter~makeString("L", "0a"x)

::routine le                  /* little-endian, n bytes; a negative number as two's complement */
  use strict arg v, n
  numeric digits 24
  return reverse(d2c(v, n))
::routine ule                 /* unsigned little-endian */
  use strict arg d, at, n
  numeric digits 24
  return c2d(reverse(d~substr(at, n)))
::routine sle                 /* signed little-endian */
  use strict arg d, at, n
  numeric digits 24
  return c2d(reverse(d~substr(at, n)), n)
::routine umiJar           /* dev36: UMIJAR1 to an array of (name, bytes); dev37: at most 60 classes (the transport takes
                             64 slots), names X.class where X may hold '$' (Java's nested classes) */
  use strict arg s
  if s~left(8)\=="UMIJAR1"||"0a"x then raise syntax 93.900 array("µMI LOAD: a Java job's code is a UMIJAR1 bundle")
  out=.array~new; at=9
  do while at<=s~length
    nl=s~pos("0a"x, at); if nl=0 then raise syntax 93.900 array("µMI LOAD: UMIJAR1 torn at" at)
    n=s~substr(at, nl-at); at=nl+1
    nl=s~pos("0a"x, at); if nl=0 then raise syntax 93.900 array("µMI LOAD: UMIJAR1 torn at" at)
    len=s~substr(at, nl-at); at=nl+1
    if \umiSlotPath(n~changestr("$", "_")) | n~right(6)\==".class" | \umiCanonical(len) | len=0 | at+len-1>s~length then raise syntax 93.900 array("µMI LOAD: UMIJAR1 entry" umiCut(n, 64) "is not name.class with its bytes")
    b=s~substr(at, len); at+=len
    if b~left(4)\=="cafebabe"x then raise syntax 93.900 array("µMI LOAD:" n "is not a class file")
    out~append(.array~of(n, b))
    if out~items>60 then raise syntax 93.900 array("µMI LOAD: more than 60 classes")
  end
  if out~items=0 then raise syntax 93.900 array("µMI LOAD: UMIJAR1 with no class")
  return out
::routine umiJarOf public     /* dev36: the bundle from (name, bytes) pairs */
  use strict arg pairs
  t=.mutablebuffer~new("UMIJAR1"||"0a"x)
  do p over pairs; t~append(p[1], "0a"x, p[2]~length, "0a"x, p[2]); end
  return t~string
::routine fileSha
  use strict arg f
  b=charin(f, 1, stream(f, "c", "query size")); call stream f, "c", "close"
  return umiSha(b)
::routine bankPoke
  use strict arg f, off, b
  s=.stream~new(f)
  if s~open("write")\=="READY:" then raise syntax 93.900 array("µMI bank: cannot write" f)
  if s~charout(b, off+1)\=0 then raise syntax 93.900 array("µMI bank: short write" f)
  s~close
::routine bankPeek
  use strict arg f, off, n
  if n=0 then return ""
  s=.stream~new(f)
  if s~open("read shared")\=="READY:" then return ""
  b=s~charin(off+1, n); s~close
  return b
/* dev68: a child gets none of this parent's open files: a guest that held a parent's listening socket kept its port taken
   after the parent had died.  (Lock 9 is opened later, by the child's own shell.) */
::routine bankStart
  use strict arg cmd
  address system "bash -c" umiQuote("for f in /proc/$$/fd/*; do f=${f##*/}; [ $f -gt 2 ] && eval ""exec $f>&-""; done; exec" cmd) "</dev/null >/dev/null 2>&1 &"
/* dev68: and it ends by itself 30 seconds after its time, should the parent have died; until then the parent does it */
::routine bankEnds
  use strict arg ms, messages=.false              /* the time the MI takes to answer a message is not the guest's */
  return "timeout --foreground -s KILL" (ms+999)%1000+30+messages*3600
/* dev68: the group to end.  A parent told to stop in the first moments has started the shell and not yet read its number:
   it waits for the number, or the guest would live on with nobody to end it. */
::routine bankPid
  use strict arg pid, pf
  if datatype(pid, "W") then if pid>1 then return pid
  do 1000
    if SysFileExists(pf) then do
      p=linein(pf); call stream pf, "c", "close"
      if datatype(p, "W") then return p
    end
    call SysSleep 0.005
  end
  return 0
::routine bankKill
  use strict arg pid
  if datatype(pid, "W") then if pid>1 then do; ignore=SysKill(-pid, 9); ignore=SysKill(pid, 9); end
::routine gaEnd               /* dev41: QEMU killed by its own pid (-pidfile); its shell, still alive, records its exit
                                 once the kernel has reaped it, so UP is read only when no vCPU can write it; then the
                                 whole group.  Without the pidfile (QEMU not started yet) the group alone. */
  use strict arg pid, ef, bd
  qf=bd"/qemu.self.pid"
  if SysFileExists(qf) then do
    q=linein(qf); call stream qf, "c", "close"
    if datatype(q, "W") then if q>1 then do
      ignore=SysKill(q, 9)
      do 500 until SysFileExists(ef); call SysSleep 0.002; end
    end
  end
  call bankKill pid
::routine gaConsole           /* dev41: the guest's serial console (at most 64 KiB); "" when absent */
  use strict arg f
  if \SysFileExists(f) then return ""
  s=.stream~new(f); ignore=s~open("read shared"); n=s~chars; d=s~charin(1, min(n, 65536)); ignore=s~close
  if d==.nil then return ""
  return d~changeStr("0d"x, "")
::routine gaLast              /* dev41: QEMU's exit and last log line */
  use strict arg lg
  if \SysFileExists(lg) then return ""
  t=charin(lg, 1, min(chars(lg), 4000)); call stream lg, "c", "close"
  t=t~strip("T", "0a"x); return "("t~substr(t~lastPos("0a"x)+1)~left(120)")"
::routine gaFault             /* dev42: the console's GA FAULT line */
  use strict arg bd
  c=gaConsole(bd"/serial.log")
  return c~substr(c~pos("GA FAULT"))~translate(" ", "0a"x)~strip~left(160)
::routine gaFreeze            /* dev42: SIGSTOP QEMU and wait until every thread is seen stopped (1 = frozen) */
  use strict arg q
  if SysKill(q, 19)\=0 then return 0
  do 500
    call SysFileTree "/proc/"q"/task/*", "t.", "DO"
    if t.0=0 then return 0
    all=1
    do n=1 to t.0
      st="/proc/"q"/task/"filespec("name", t.n)"/stat"
      f=.stream~new(st); if f~open("read")\=="READY:" then iterate   /* gone: not running either */
      d=f~linein; ignore=f~close                       /* /proc files have no size: linein, not charin */
      parse var d . ") " state .
      if state\=="T" & state\=="t" then do; all=0; leave; end
    end
    if all then return 1
    call SysSleep 0.002
  end
  return 0
::routine slotAcquire         /* dev42: a helper holds one of N slot locks (fd 9) until released or this parent dies */
  use strict arg gs, dir, host
  if gs["n"]=0 then return ""
  f=dir"/slot.helper."random(1, 999999)"."time("L")~changeStr(":", "")~changeStr(".", "")
  hp=f".pid"; sf=f".slot"
  call SysFileDelete hp; call SysFileDelete sf
  me=SysQueryProcess("PID")
  inner="echo $$ >" umiQuote(hp)";" slotTake(gs, sf) "while kill -0" me "2>/dev/null; do sleep 1; done"
  call bankStart "setsid sh -c" umiQuote(inner)
  ts=time("E"); p=0
  do forever
    if p=0 then if SysFileExists(hp) then do; p=linein(hp); call stream hp, "c", "close"; if \datatype(p, "W") then p=0; end
    if p>0 then if SysFileExists(sf) then do; call SysFileDelete hp; call SysFileDelete sf; return p; end
    if host~stopped then do; call bankKill bankPid(p, hp); return "STOPPED"; end
    if time("E")-ts>gs["wait"] then do; call bankKill bankPid(p, hp); return "TIMEOUT"; end
    call SysSleep 0.005
  end
::routine slotRelease
  use strict arg hp
  if hp\=="" then call bankKill hp
::routine slotTake            /* dev40: the shell that takes one of N slot locks (fd 9) and names it in sf; "" = no limit */
  use strict arg gs, sf
  if gs["n"]=0 then return ""
  return "s=0; while [ $s = 0 ]; do for i in" sequence(gs["n"]) "; do exec 9>" || umiQuote(gs["dir"])"/slot.$i;" ,
         "if flock -n 9; then s=$i; break; fi; exec 9>&-; done; [ $s = 0 ] && sleep 0.02; done; echo $s >" umiQuote(sf)";"
::routine sequence            /* dev40: "1 2 ... n" for the slot loop */
  use strict arg n
  r=""; do i=1 to n; r=r i; end
  return r~strip
::routine utcMicros           /* UTC Unix microseconds for the transport's anchor */
  numeric digits 24
  return .DateTime~new~toTimezone(0)~fullDate - .DateTime~new(1970, 1, 1)~fullDate   /* fullDate: microseconds */
::requires "UmiHost.cls"
::requires "UmiJson.cls"                  /* dev47: jsonUtf8 for the .string preflight */
::requires "UmiProvision.cls"
::requires "UmiProfile.cls"               /* dev66: heap size and injected libraries */
::requires "rxunixsys" library

::resource UmiNativeAdapter
::class UmiNativeFiles public
::method read
  use strict arg name
  s=.stream~new(name); n=s~chars; d=""
  if n>0 then d=s~charin(1, n)
  s~close
  return d
::method size
  use strict arg name
  s=.stream~new(name); n=s~chars; s~close
  return n
::method write
  use strict arg name, data
  s=.stream~new(name); s~open('write replace')
  if s~charout(data)<>0 then do; s~close; raise syntax 93.900 array('slot' name 'refused the write'); end
  s~close
::method append
  use strict arg name, data
  s=.stream~new(name)
  if s~charout(data)<>0 then do; s~close; raise syntax 93.900 array('slot' name 'refused the write'); end
  s~close
::class UmiNativeLog public
::method event
  use strict arg text
  .error~lineout('EVENT' text)
::method error
  use strict arg text
  .error~lineout('ERROR' text)
::END

/* dev68: added for a run whose MI answers messages: .umiservice~call(op, data), as in the stand-in guest */
::resource UmiMessageAdapter
::routine UmiSlot external 'LIBRARY umimessage UmiSlot'
::class UmiNativeMessages public
::method call
  use strict arg op, data=''
  data=data~string; head=op data~length'0a'x; n=min(1048576-head~length, data~length); at=n+1
  r=UmiSlot(17, head||data~left(n))
  do while r~left(1)=='01'x
    n=min(1048576, data~length-at+1); r=UmiSlot(18, data~substr(at, n)); at+=n
  end
  if r~left(1)=='02'x then raise syntax 93.900 array('service' op':' r~substr(5))
  e=r~pos('0a'x, 5); want=r~substr(5, e-5)
  if r~length-e=want then return r~substr(e+1)
  b=.mutableBuffer~new(r~substr(e+1), want)
  do while b~length<want; r=UmiSlot(19, ''); b~append(r~substr(5)); end
  return b~string
::END

/* dev46: a cREXX typed call's argument frame, checked whole against the entry: "OK <return type>" or the reason.
   CRXARG02 (ChatGPT's crexx_wire.py): magic, uint32 descriptor length, uint32 argument count, the descriptor, then per
   argument uint32 type (1 .int, 2 .string), uint32 length and the bytes; an .int is 8 bytes, a .string at most 64 KiB,
   the frame at most 128 KiB, at most 16 arguments, the descriptor ASCII and at most 256 bytes. */
::routine crexxCheck
  use strict arg f, entry
  numeric digits 24
  if f~length<16 | f~left(8)\=="CRXARG02" then return "the argument is not a CRXARG02 frame (build it with .CrexxCall)"
  if f~length>131072 then return "the frame is over 128 KiB"
  dl=ule(f, 9, 4); n=ule(f, 13, 4)
  if dl<1 | dl>256 | 16+dl>f~length then return "the descriptor length" dl "is not 1 to 256 within the frame"
  d=f~substr(17, dl)
  why=crexxSignature(d); if why~word(1)\=="OK" then return why
  parse var d . "|" name "|" ret "|" list
  if name\==entry then return "the descriptor names" name", the entry" entry
  types=why~subword(3)
  if n\=words(types) then return "the frame carries" n "arguments, the descriptor" words(types)
  at=17+dl
  do k=1 to n
    if at+7>f~length then return "the frame ends inside argument" k
    ty=ule(f, at, 4); ln=ule(f, at+4, 4); at+=8
    if word(types, k)==".int" then do; if ty\=1 | ln\=8 then return "argument" k "is not the .int its descriptor says"; end
    else if ty\=2 | ln>65536 then return "argument" k "is not the .string its descriptor says, or over 64 KiB"
    else if \jsonUtf8(f~substr(at, ln)) then return "argument" k "is not UTF-8 text (a cREXX .string is; dev47, agreed with ChatGPT REQ-00012313)"
    if at+ln-1>f~length then return "the frame ends inside argument" k
    at+=ln
  end
  if at\=f~length+1 then return "the frame has" f~length+1-at "bytes after its last argument"
  return "OK" ret

/* "OK <return type> <argument types>" for a well-formed rxsig1 descriptor, or the reason */
::routine crexxSignature public
  use strict arg d
  if d~length<1 | d~length>256 | d~verify(xrange("20"x, "7e"x))>0 then return "the descriptor is not 1 to 256 printable ASCII bytes"
  parse var d tag "|" name "|" ret "|" list
  if tag\=="rxsig1" | d~countStr("|")\=3 then return "the descriptor is not rxsig1|name|type|arguments"
  if \crexxName(name) | name~pos(".")=0 then return "the procedure name" name "is not module.procedure"
  if ret\==".int" & ret\==".string" then return "the return type" ret "is not .int or .string"
  types=""
  if list\=="" then do while list\==""
    parse var list a "," list
    parse var a an "=" at
    if \crexxName(an) | an~pos(".")>0 | (at\==".int" & at\==".string") then return "the argument" a "is not name=.int or name=.string"
    types=types at
    if words(types)>16 then return "more than 16 arguments"
  end
  return "OK" ret types
::routine crexxName
  use strict arg n
  if n=="" then return .false
  do part over n~makeArray(".")
    if part=="" then return .false
    if part~left(1)~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_")>0 then return .false
    if part~verify("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789")>0 then return .false
  end
  return .true

/* dev46: builds the argument of a cREXX typed call.
     c=.CrexxCall~new("rxsig1|umitask.multiply|.int|a=.int,b=.int")
     r=host~run(pk, c~procedure, job, step, attempt, c~int(7)~int(9)~blob, deadline)    -- r~output is "63"
   .int takes a whole number in signed 64 bits; .string takes bytes (at most 64 KiB). */
::class CrexxCall public
::attribute descriptor get
::attribute procedure get
::attribute returns get
::method init
  expose descriptor procedure returns types values
  use strict arg descriptor
  why=crexxSignature(descriptor)
  if why~word(1)\=="OK" then raise syntax 93.900 array("CrexxCall:" why)
  parse var descriptor . "|" procedure "|" returns "|" .
  types=why~subword(3); values=.array~new
::method int
  expose types values
  use strict arg v
  numeric digits 24
  k=values~items/2+1
  if word(types, k)\==".int" then raise syntax 93.900 array("CrexxCall: argument" k "is" word(types, k)", not .int")
  if \datatype(v, "W") then raise syntax 93.900 array("CrexxCall: argument" k "is not a whole number")
  if v< -(2**63) | v>=2**63 then raise syntax 93.900 array("CrexxCall: argument" k "is outside signed 64 bits")
  if v<0 then v=v+2**64
  values~append(1); values~append(le(v, 8))
  return self
::method string
  expose types values
  use strict arg v
  k=values~items/2+1
  if word(types, k)\==".string" then raise syntax 93.900 array("CrexxCall: argument" k "is" word(types, k)", not .string")
  if v~length>65536 then raise syntax 93.900 array("CrexxCall: argument" k "is over 64 KiB")
  if \jsonUtf8(v) then raise syntax 93.900 array("CrexxCall: argument" k "is not UTF-8 text (a cREXX .string is)")
  values~append(2); values~append(v)
  return self
::method blob
  expose descriptor types values
  n=words(types)
  if values~items/2\=n then raise syntax 93.900 array("CrexxCall: the descriptor takes" n "arguments," values~items/2 "given")
  b=.mutableBuffer~new("CRXARG02" || le(descriptor~length, 4) || le(n, 4) || descriptor)
  do k=1 to values~items by 2
    b~append(le(values[k], 4), le(values[k+1]~length, 4), values[k+1])
  end
  if b~length>131072 then raise syntax 93.900 array("CrexxCall: the frame is over 128 KiB")
  return b~string
