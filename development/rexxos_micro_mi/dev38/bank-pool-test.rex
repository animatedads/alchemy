/* Architecture Tom Dyer. Implementation ChatGPT.
   Commissioning only: one native guest per invocation, directional banks.
   Usage: rexx bank-pool-test.rex ELF NEW_WORKDIR [RAM_MiB] [kvm|tcg] [QEMU]
   No Python at job execution. QEMU lifecycle alone uses the host shell. */
numeric digits 30
parse arg elf work ram accel qemu .
if ram='' then ram=32
if accel='' then accel='kvm'
if qemu='' then qemu='qemu-system-x86_64'
if elf='' | work='' then exit 2
if datatype(ram,'W')=0 then exit 2
if ram<32 | ram>1024 | (accel\=='kvm' & accel\=='tcg') then exit 2
do path over .array~of(elf,work,qemu)
  if verify(path,'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789/._-')\=0 then exit 2
end
if left(work,1)\=='/' | left(elf,1)\=='/' then exit 2
if \SysFileExists(elf) then exit 2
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
  children=.array~new
  do i=1 to 4
    g=(wave-1)*4+i
    dir=work'/'g
    address system 'umask 077; mkdir --' dir
    if rc\=0 then call fail 'mkdir' dir
    down=dir'/down.bin'; up=dir'/up.bin'
    call makeBank down,bank
    call makeBank up,bank
    call poke down,0,'UMIBNK01'||le(g,8)||le(bank,8)
    j=.directory~new
    j['dir']=dir; j['gen']=g; j['down']=down; j['up']=up
    children~append(j)
    cmd=qemu '-machine pc,accel='accel '-m' ram'M,slots=2,maxmem=2G -smp 1 -nodefaults -display none -no-reboot -nic none',
      '-object memory-backend-file,id=down,mem-path='down',size=16M,share=on,readonly=on,rom=on',
      '-device pc-dimm,id=d0,memdev=down,addr=0x100000000',
      '-object memory-backend-file,id=up,mem-path='up',size=16M,share=on',
      '-device pc-dimm,id=d1,memdev=up,addr=0x101000000',
      '-device isa-debug-exit,iobase=0xf4,iosize=0x04 -kernel' elf '-serial none -monitor none'
    /* Wrapper waits for this exact child; status is published after exit/reap. */
    address system '( 'cmd' & p=$!; printf "%s\n" "$p" >'dir'/pid; wait "$p"; s=$?; printf "%s\n" "$s" >'dir'/exit.tmp; mv --' dir'/exit.tmp' dir'/exit ) </dev/null >'dir'/qemu.log 2>&1 &'
    if rc\=0 then call fail 'launch' dir
  end
  do j over children
    call waitReady j
  end
  say 'WAVE' wave '4/4 WAITING'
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
    call collect j
  end
  say 'WAVE' wave '4/4 PASS'
  children=.array~new
end
say 'PASS 8/8 real Rexx jobs through DOWN/UP banks'
exit 0

makeBank: procedure
  use arg f,n
  s=.stream~new(f)
  if s~open('write')\=='READY:' then call fail 'open' f
  z=copies('00'x,1048576)
  do n/1048576
    if s~charout(z)\=0 then call fail 'write' f
  end
  call s~close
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
  call poke d,4096,le(g,8)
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
  /* On failure, stop children owned by this run; never reuse their banks. */
  if symbol('CHILDREN')='VAR' then do j over children
    dir=j['dir']
    if \SysFileExists(dir'/exit') & SysFileExists(dir'/pid') then do
      p=linein(dir'/pid'); call stream dir'/pid','c','close'
      if datatype(p,'W') then if p>1 then call SysKill p,9
    end
  end
  exit 1
