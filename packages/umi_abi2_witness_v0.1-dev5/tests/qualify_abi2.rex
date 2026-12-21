/* qualify_abi2.rex WORKDIR -- the parent side of the µMI mailbox ABI 2 witness, in QEMU.
   Architecture: Tom Dyer (the mailbox is the way in, 13 Dec 2026).  ABI 2 banks: ChatGPT (REQ-00011611).
   Witness and this harness: Claude (Opus 5.5), grid chat, 13 Dec 2026.  Not the parent MI; a qualification.
   It checks, with QEMU 8.2 and pc-dimm memory:
     1. DOWN (parent to guest) is mapped to the guest as ROM: memory-backend-file share=on,readonly=on,rom=on (QEMU 8.2
        refuses rom=on without readonly=on: QEMU itself opens DOWN read-only).  The guest reads the
        boot descriptor; its write to DOWN does not land, in the guest or in the file.
     2. the parent's live updates to DOWN reach the running guest (a run header written after boot, seq written last).
     3. UP (guest to parent): share=on, guest-writable; the parent opens it read-only and reads each record once.
     4. the reverse service flow: the guest's request in UP, the parent's answer in DOWN.
   Where QEMU actually puts the banks is printed: pc-dimm memory lives above 4 GiB on the pc machine, so the GPAs
   are 0x100000000 (DOWN) and 0x101000000 (UP), not ChatGPT's candidates 0x20000000 / 0x21000000. */
parse arg work .
numeric digits 20
if work=="" then do; say "usage: rexx qualify_abi2.rex WORKDIR"; exit 2; end
here=filespec("location", .context~package~name)
elf=here"../build/abi2.elf"
if \SysFileExists(elf) then do; say "FAIL no witness ELF: run tests/build_abi2.sh"; exit 1; end
call SysMkDir work
down=work"/down.bin"; up=work"/up.bin"; serial=work"/serial.log"; qerr=work"/qemu.err"
MB16=16*1048576
call makeFile down, MB16; call makeFile up, MB16
boot="UMI ABI2 BOOT v=1 gen=1"||"0a"x||"filler-for-the-guest-write-probe"
call poke down, 0, boot
pass=0; fail=0
/* dev2: UMI_BOOT=bios boots the witness with Muse's µMI BIOS (UMI_BIOS, the ROM) from a preloaded guest RAM template
   (UMI_PRELOAD: the witness placed at 4 MiB, its entry at 0x400010), private copy-on-write; no SeaBIOS, no -kernel */
qemu=value("UMI_QEMU",,"ENVIRONMENT"); if qemu=="" then qemu="qemu-system-x86_64"
mode=value("UMI_BOOT",,"ENVIRONMENT")
if mode=="bios" then do
  bios=value("UMI_BIOS",,"ENVIRONMENT"); pre=value("UMI_PRELOAD",,"ENVIRONMENT")
  if \SysFileExists(bios) | \SysFileExists(pre) then do; say "FAIL UMI_BOOT=bios needs UMI_BIOS and UMI_PRELOAD"; exit 1; end
  ram="-object memory-backend-file,id=ram0,mem-path="pre",size=32M,share=off -machine memory-backend=ram0"
  load="-bios" bios "-global apic-common.vapic=off"      /* no kvmvapic option ROM either */
end
else do; ram=""; load="-kernel" elf; end
cmd=qemu "-machine pc,accel=tcg -m 32M,slots=2,maxmem=1G -smp 1 -nodefaults -display none -no-reboot -nic none" ram ,
    "-object memory-backend-file,id=down,mem-path="down",size=16M,share=on,readonly=on,rom=on" ,
    "-device pc-dimm,id=d0,memdev=down,addr=0x100000000" ,
    "-object memory-backend-file,id=up,mem-path="up",size=16M,share=on" ,
    "-device pc-dimm,id=d1,memdev=up,addr=0x101000000" ,
    load "-serial file:"serial "-monitor none"
say "QEMU:" cmd
address system cmd ">/dev/null 2>"qerr" & echo $! >"work"/qemu.pid"
call SysSleep 0.3
pid=linein(work"/qemu.pid"); call stream work"/qemu.pid", "c", "close"
signal on syntax name broken
if \SysIsFileDirectory("/proc/"pid) then do; call check 0, "QEMU did not start"; signal finish; end
/* 1. boot descriptor read; the guest's write to DOWN did not land */
call waitSerial "ABI2 PASS DOWN WRITE BY GUEST DID NOT LAND", 30
call check pos("ABI2 PASS DOWN BOOT DESCRIPTOR READ", slurp(serial))>0, "the guest read the boot descriptor the parent wrote in DOWN"
call check pos("ABI2 PASS DOWN WRITE BY GUEST DID NOT LAND", slurp(serial))>0, "the guest's write to DOWN did not land in the guest (DOWN is ROM to it)"
call check peek(down, 0, length(boot))==boot, "and DOWN's file is byte for byte what the parent wrote"
/* 2. UP readiness, read once, read-only */
ready=waitUp(up, 0, "UMI ABI2 READY gen=1"||"0a"x, 30)
call check ready, "the guest's readiness arrived in UP (parent reads UP from a read-only handle)"
/* 3. a run published live: envelope first, header with seq last */
env="v=1"||"0a"x||"gen=1"||"0a"x||"inv=1"||"0a"x||"op=RUN"||"0a"x||"entry=WITNESS"||"0a"x
call poke down, x2d(2000), env
call poke down, x2d(1000)+24, u32(length(env))
call poke down, x2d(1000)+8, u64(1)||u64(1)
call poke down, x2d(1000), u64(1)                    /* written last */
done=0
do 600 until done
  h=peekOnce(up, x2d(1000), 32)
  done=(le(substr(h, 1, 8))=1)
  if \done then call SysSleep 0.05
end
call check done, "the guest saw the run the parent published after boot, and answered with its done seq in UP"
if done then do
  gotCrc=le(peekOnce(up, x2d(2000), 4))
  call check gotCrc=crc32(env), "its reply in UP is the CRC of the envelope the parent wrote ("d2x(gotCrc, 8)")"
end
/* 4. reverse service flow: request in UP, answer in DOWN */
req=0
do 600 until req
  h=peekOnce(up, x2d(3000), 32); req=(le(substr(h, 1, 8))=1)
  if \req then call SysSleep 0.05
end
call check req, "the guest's service request arrived in UP"
if req then do
  n=le(substr(h, 25, 4)); q=peekOnce(up, x2d(4000), n)
  ans="ANSWER" q
  call poke down, x2d(4000), ans
  call poke down, x2d(3000)+24, u32(length(ans))
  call poke down, x2d(3000), u64(1)
end
call waitSerial "ABI2 DONE", 30
call check pos("ABI2 PASS SERVICE REQUEST UP, ANSWER DOWN", slurp(serial))>0, "the guest read the parent's service answer from DOWN"
call check pos("ABI2 FAIL", slurp(serial))=0, "the guest reported no failure"
if SysIsFileDirectory("/proc/"pid) then do        /* how QEMU itself holds DOWN: read-only */
  address system "for f in /proc/"pid"/fd/*; do case $(readlink $f) in *down.bin) grep '^flags' /proc/"pid"/fdinfo/${f##*/};; esac; done" with output stem fl.
  ok=0; do i=1 to fl.0; parse var fl.i . v .; if right(v, 1)=="0" then ok=1; end      /* O_ACCMODE 0 = O_RDONLY */
  call check ok & fl.0>0, "QEMU itself holds DOWN read-only (fdinfo flags" fl.1~word(2)")"
end
finish:
address system "kill" pid "2>/dev/null"
say "-- guest serial:"; do l over slurp(serial)~makeArray("0a"x); if l~strip\=="" then say "   " l~strip; end
e=slurp(qerr); if e~strip\=="" then say "-- qemu stderr:" e~strip
say "RESULT pass="pass "fail="fail
exit fail>0
broken:
  call check 0, "harness error" condition("O")["CODE"] condition("O")["MESSAGE"] "line" sigl
  signal finish

check: procedure expose pass fail
  use arg ok, what
  if ok then do; pass+=1; say "PASS" what; end; else do; fail+=1; say "FAIL" what; end
  return
makeFile: procedure
  use arg f, n
  address system "rm -f '"f"'; truncate -s" n "'"f"'"
  return
poke: procedure                          /* the parent writes DOWN: at an offset, without truncating */
  use arg f, off, bytes
  s=.stream~new(f); ignore=s~open("write"); ignore=s~charout(bytes, off+1); ignore=s~close
  return
peek: procedure
  use arg f, off, n
  s=.stream~new(f); ignore=s~open("read"); d=s~charin(off+1, n); ignore=s~close
  return d
peekOnce: procedure                      /* UP: a fresh read-only handle, one read, a private copy */
  use arg f, off, n
  s=.stream~new(f); ignore=s~open("read shared"); d=s~charin(off+1, n); ignore=s~close
  return d
waitUp: procedure
  use arg f, off, want, secs
  do secs*20; if peekOnce(f, off, length(want))==want then return .true; call SysSleep 0.05; end
  return .false
waitSerial: procedure expose serial
  use arg text, secs
  do secs*20; if pos(text, slurp(serial))>0 then return; if pos("ABI2 FAIL", slurp(serial))>0 then return; call SysSleep 0.05; end
  return
slurp: procedure
  use arg f
  if \SysFileExists(f) then return ""
  s=.stream~new(f); ignore=s~open("read shared"); d=s~charin(1, s~chars); ignore=s~close
  return d
u64: procedure
  return reverse(x2c(d2x(arg(1), 16)))
u32: procedure
  return reverse(x2c(d2x(arg(1), 8)))
le: procedure
  numeric digits 30
  return c2d(reverse(arg(1)))
crc32: procedure
  numeric digits 20
  use arg s
  x=x2d("FFFFFFFF")
  do i=1 to length(s)
    x=bitxor(x2c(d2x(x, 8)), x2c(d2x(c2d(substr(s, i, 1)), 8))); x=c2d(x)
    do 8
      if x//2=1 then x=c2d(bitxor(x2c(d2x(x%2, 8)), x2c("EDB88320"))); else x=x%2
    end
  end
  return c2d(bitxor(x2c(d2x(x, 8)), x2c("FFFFFFFF")))
