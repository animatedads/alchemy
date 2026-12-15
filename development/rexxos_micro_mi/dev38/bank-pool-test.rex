/* Architecture Tom Dyer. Implementation ChatGPT.
   Commissioning only: one native guest per invocation, directional banks.
   Usage: rexx bank-pool-test.rex ELF NEW_WORKDIR [RAM_MiB] [kvm|tcg] [QEMU] [anonymous|preloaded] [BIOS|-]
   Requires new bank ELF with optional completion hold. No Python at execution.
   Host shell: directory/sparse file provisioning, digest checks, QEMU lifecycle and PSS evidence. */
numeric digits 30
parse arg elf work ram accel qemu backing bios .
if ram='' then ram=32
if accel='' then accel='kvm'
if qemu='' then qemu='qemu-system-x86_64'
if backing='' then backing='anonymous'
if bios='' then bios='-'
if backing\=='anonymous' & backing\=='preloaded' then exit 2
if elf='' | work='' then exit 2
if datatype(ram,'W')=0 then exit 2
if ram<32 | ram>1024 | (accel\=='kvm' & accel\=='tcg') then exit 2
ram=ram+0
do path over .array~of(elf,work,qemu,bios)
  if verify(path,'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/._-')\=0 then exit 2
end
if left(work,1)\=='/' | left(elf,1)\=='/' | left(qemu,1)=='-' then exit 2
if \SysFileExists(elf) then exit 2
if bios\=='-' then if left(bios,1)\=='/' | \SysIsFileDirectory(bios) then exit 2
bundle=filespec('location',elf)
boot=elf; extra=''; machine='pc,accel='accel
firmware=''; if bios\=='-' then firmware='-L 'bios
if backing=='preloaded' then do
  if filespec('name',elf)\=='guest.elf' then exit 2
  call verifyBundle bundle,ram
  boot=bundle'preload-jump.elf'
  template=bundle'guest-ram-preloaded.bin'
  machine=machine',memory-backend=ram'
  extra='-object memory-backend-file,id=ram,size='ram'M,mem-path='template',share=off,prealloc=off,readonly=on,rom=off'
end
/* Refuse existing directory; only public fixtures here. */
address system 'umask 077; mkdir --' work
if rc\=0 then exit 2
bank=16*1048576
bulk=2*1048576
h=4096
e=8192
lf='0a'x
/* Eight jobs, four independent guests per wave. */
do wave=1 to 2
  if backing=='preloaded' then call verifyBundle bundle,ram
  children=.array~new
  do i=1 to 4
    g=(wave-1)*4+i
    dir=work'/'g
    address system 'umask 077; mkdir --' dir
    if rc\=0 then call fail 'mkdir' dir
    down=dir'/down.bin'; up=dir'/up.bin'
    call makeBank down,bank
    call makeBank up,bank
    call poke down,0,'UMIBNK01'||le(g,8)||le(bank,8)||le(1,8)
    j=.directory~new
    j['dir']=dir; j['gen']=g; j['down']=down; j['up']=up
    children~append(j)
    cmd=qemu firmware '-machine' machine '-m' ram'M,slots=2,maxmem=2G -smp 1 -nodefaults -display none -no-reboot -nic none' extra,
      '-object memory-backend-file,id=down,mem-path='down',size=16M,share=on,readonly=on,rom=on',
      '-device pc-dimm,id=d0,memdev=down,addr=0x100000000',
      '-object memory-backend-file,id=up,mem-path='up',size=16M,share=on',
      '-device pc-dimm,id=d1,memdev=up,addr=0x101000000',
      '-device isa-debug-exit,iobase=0xf4,iosize=0x04 -kernel' boot '-serial none -monitor none'
    /* Wrapper waits for this exact child; status is published after exit/reap. */
    launch='printf "%s\n" "$" >'dir'/qemu.pid; exec 'cmd
    address system '( timeout --kill-after=5s 180s sh -c '||"'"||launch||"'"||'; s=$?; printf "%s\n" "$s" >'dir'/exit.tmp; mv --' dir'/exit.tmp' dir'/exit ) </dev/null >'dir'/qemu.log 2>&1 &'
    if rc\=0 then call fail 'launch' dir
  end
  do j over children
    call waitReady j
  end
  say 'WAVE' wave '4/4 WAITING'
  call snapshot children,'waiting'
  do i=1 to 4
    j=children[i]; g=j['gen']
    slots=.array~new
    select
      when i=1 then do
        a=7+4*(wave-1); src='use arg n; return n*n'; expect=a*a
      end
      when i=2 then do
        a=10*wave; src='use arg n; s=0; do i=1 to n; s=s+i; end; return s'; expect=a*(a+1)/2
      end
      when i=3 then do
        a='[1,2,3]'; if wave=2 then a='[1,2,3,4,5]'
        src='use arg text'||lf||'j=.json~new'||lf||'return j~fromJSON(text)~items'||lf||"::requires 'json.cls'"||lf
        expect=3+2*(wave-1)
      end
      otherwise do
        a='XYZ'; input='abc'
        if wave=2 then do; a='DEF'; input='uvw'; end
        src="use arg a"||lf||"s=.stream~new('input/data')"||lf||"x=s~charin(1,3)"||lf||"s~close"||lf||,
          "w=.stream~new('work/temp')"||lf||"w~charout(x||a)"||lf||"w~close"||lf||,
          "w=.stream~new('work/temp')"||lf||"z=w~charin(1,6)"||lf||"w~close"||lf||,
          "o=.stream~new('output/result')"||lf||"o~charout(z)"||lf||"o~close"||lf||"say 'JOB LOG'"||lf||"return 42"
        slots~append(.array~of(1,'input/data',3,input))
        slots~append(.array~of(2,'work/temp',64,''))
        slots~append(.array~of(3,'output/result',64,''))
        slots~append(.array~of(3,'output/absent',64,''))
        j['output']=input||a; expect=42
      end
    end
    j['expect']=expect; j['kind']=i
    call submit j,src,a,slots
  end
  do j over children
    call waitDone j
  end
  call snapshot children,'completed-held'
  do j over children
    call poke j['down'],20480,le(j['gen'],8)
  end
  do j over children
    call collect j
  end
  if backing=='preloaded' then call verifyBundle bundle,ram
  say 'WAVE' wave '4/4 PASS'
  children=.array~new
end
say 'PASS 8/8 real Rexx jobs through DOWN/UP banks'
exit 0

makeBank: procedure
  use arg f,n
  /* Fresh files in mode-0700 generation dirs: no materialising 32 MiB
     of zero-filled mailbox pages per worker just to provision capacity. */
  if SysFileExists(f) then call fail 'bank already exists' f
  address system 'umask 077; truncate -s' n '--' f
  if rc\=0 then call fail 'sparse bank allocation' f
  return
poke: procedure
  use arg f,off,b
  s=.stream~new(f)
  if s~open('write')\=='READY:' then call fail 'open DOWN' f
  if s~charout(b,off+1)\=0 then call fail 'write DOWN' f
  call s~close
  return
peek: procedure
  use arg f,off,n
  if n=0 then return ''
  s=.stream~new(f)
  if s~open('read shared')\=='READY:' then call fail 'open UP' f
  b=s~charin(off+1,n)
  call s~close
  if length(b)\=n then call fail 'short UP read' f
  return b
le: procedure
  numeric digits 30
  use arg n,w
  return reverse(x2c(d2x(n,w*2)))
num: procedure
  numeric digits 30
  return c2d(reverse(arg(1)))
waitReady: procedure
  use arg j
  do 1800
    if SysFileExists(j['dir']'/exit') then call fail 'guest exited before READY' j['dir']
    b=peek(j['up'],0,24)
    if b=='UMIBRD01'||le(j['gen'],8)||le(1,8) then return
    call SysSleep .05
  end
  call fail 'READY timeout' j['dir']
submit: procedure
  use arg j,src,a,slots
  g=j['gen']; d=j['down']
  /* Fixed UTC zero for these date-independent commissioning fixtures. */
  b='UMIIN001'||le(g,8)||le(g,8)||le(0,8)||le(length(src),4)||le(length(a),4)||le(slots~items,4)||le(0,4)||src||a
  do slot over slots
    b=b||le(slot[1],4)||le(length(slot[2]),4)||le(slot[3],4)||le(length(slot[4]),4)||slot[2]||slot[4]
  end
  b=b||'a5'x
  if length(b)>8388608 then call fail 'frame too large'
  call poke d,2097152,b
  call poke d,8192,'UMIWIRE1'||le(length(b),4)||le(0,4)
  call poke d,4104,le(g,8)||le(g,8)||le(16,4)||copies('00'x,36)
  /* Read back immutable request bytes before final publication. */
  if peek(d,2097152,length(b))\==b then call fail 'DOWN payload readback'
  if peek(d,8192,16)\=='UMIWIRE1'||le(length(b),4)||le(0,4) then call fail 'DOWN envelope readback'
  if peek(d,4096,64)\==le(0,8)||le(g,8)||le(g,8)||le(16,4)||copies('00'x,36) then call fail 'DOWN header readback'
  call poke d,4096,le(g,8)
  return
waitDone: procedure
  use arg j
  do 1800
    if SysFileExists(j['dir']'/exit') then call fail 'guest exited before completion hold' j['dir']
    if peek(j['up'],4096,8)==le(j['gen'],8) then return
    call SysSleep .05
  end
  call fail 'completion hold timeout' j['dir']
snapshot: procedure
  numeric digits 30
  use arg children,phase
  total=0
  do j over children
    dir=j['dir']
    if SysFileExists(dir'/exit') then call fail 'guest exited before PSS sample' dir
    pid=linein(dir'/qemu.pid'); call stream dir'/qemu.pid','c','close'
    if datatype(pid,'W')=0 then call fail 'invalid QEMU pid' dir
    if pid<2 | verify(pid,'0123456789')\=0 then call fail 'invalid QEMU pid' dir
    f=dir'/'phase'.smaps'
    /* Snapshot the exact child launched by the timeout wrapper; sample only,
       not a kernel accounting total. Full maps include the two banks. */
    address system 'cat /proc/'pid'/smaps >'f
    if rc\=0 then call fail 'smaps sample' dir
    address system "awk '/^Pss:/ { s += $2 } END { print s+0 }'" f with output stem pss.
    if rc\=0 | pss.0\=1 then call fail 'PSS sum' dir
    if datatype(pss.1,'W')=0 then call fail 'PSS value' dir
    if pss.1<=0 then call fail 'empty PSS' dir
    total+=pss.1
  end
  say 'PHASE' phase 'QEMU total PSS MiB='format(total/1024,,2)
  return
verifyBundle: procedure
  use arg bundle,ram
  if \SysFileExists(bundle'bank-profile.txt') | \SysFileExists(bundle'bank-artifacts.sha256') then call fail 'missing bank bundle'
  address system 'cd' bundle '&& sha256sum -c --strict bank-artifacts.sha256'
  if rc\=0 then call fail 'bank bundle digest'
  f=bundle'bank-profile.txt'
  tag=linein(f); size=linein(f); heap=linein(f); call stream f,'c','close'
  if tag\=='UMIBUNDLE1' | size\==ram||'' then call fail 'bank bundle RAM mismatch'
  if datatype(heap,'W')=0 then call fail 'bank bundle heap'
  return
collect: procedure
  use arg j
  f=j['dir']'/exit'
  do 1800 until SysFileExists(f)
    call SysSleep .05
  end
  if \SysFileExists(f) then call fail 'completion timeout' j['dir']
  status=linein(f); call stream f,'c','close'
  if status\=='33' then call fail 'QEMU exit' status j['dir']
  /* Exact child has exited: no writer remains; snapshot bounded UP data. */
  g=j['gen']; u=j['up']
  h=peek(u,4096,64)
  if h\==le(g,8)||le(g,8)||le(g,8)||le(16,4)||copies('00'x,36) then call fail 'UP header' j['dir']
  e=peek(u,8192,16); n=num(substr(e,9,4))
  if left(e,8)\=='UMIWIRE1' | right(e,4)\==le(0,4) | n<64 | n>8388608 then call fail 'UP envelope' j['dir']
  b=peek(u,2097152,n)
  expected=j['expect']||''
  if left(b,24)\=='UMIOUT01'||le(g,8)||le(g,8) then call fail 'response identity' j['dir']
  if num(substr(b,25,4))\=0 | num(substr(b,29,4))\=j['expect'] then call fail 'response status' j['dir']
  rlen=num(substr(b,33,4)); count=num(substr(b,37,4)); outlen=num(substr(b,41,4)); errlen=num(substr(b,45,4))
  if rlen\=length(expected) | errlen\=0 | substr(b,49,16)\==copies('00'x,16) then call fail 'response lengths' j['dir']
  if j['kind']=4 then do
    log='JOB LOG'||'0a'x
    export=le(2,4)||le(1,4)||le(6,4)||le(0,4)||j['output']||le(3,4)||le(0,4)||le(0,4)||le(0,4)
    if count\=2 | outlen\=length(log) then call fail 'slot lengths'
  end
  else do
    log=''; export=''
    if count\=0 | outlen\=0 then call fail 'unexpected outputs'
  end
  if substr(b,65)\==expected||log||export then call fail 'result/log/export mismatch' j['dir']
  say '  uMI' g 'result='expected
  return
fail:
  say 'FAIL' arg(1) arg(2)
  /* The per-child timeout bounds remaining guest lifetime; retain all banks
     and never reuse them. No PID-based kill race in this witness. */
  exit 1
