/* S370State.cls - the whole machine to a file and back: IBM4361_STATE/4. It reads IBM4361_STATE/3 as well.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026. It follows IBM4361_STATE/2 (code: ChatGPT) and ASM_MACHINE_STATE/1:
   a contract with a version and a digest, not an object dump. Volumes are named, not copied; the tracks the guest has written are in it.
   A record is  NAME LENGTH line-end BYTES line-end.
   /4 adds what the other side of a device must remember (connection.DEVICE): a panel that is switched on, half a printed line, commands typed ahead.
   It is given back only to a connection of the same kind. In a state of /3 every panel is off: say switchOn, and its session goes on. */
::options digits 20
::class S370State public
::constant module_version "0.4-dev20"
::constant module_lastChanged "2026-12-28"
::method save class
  use arg machine,path
  b=.mutablebuffer~new; cpu=machine~cpu
  self~put(b,"cpu",self~pack(cpu~state)); mem=cpu~memory; zero=copies("00"x,2048)
  do i=0 to 8191; s=mem~substr(i*2048+1,2048); if s\==zero then self~put(b,"mem."i,s); end
  self~put(b,"channels",self~pack(machine~channels~state))
  do n over machine~channels~numbers
    d=machine~channels~device(n); self~put(b,"device."n,self~pack(d~state))
    if d~isA(.S370Disk) then do t over d~volume~changed~allIndexes~sort; self~put(b,"track."n"."t,self~packTrack(d~volume~changed[t])); end
  end
  do c over machine~connections; k=c~keep; if k~string\=="" & c~devices~items>0 then self~put(b,"connection."c~devices[1]~number,c~class~id||"0a"x||k); end
  body=b~string; call SysFileDelete path; f=.stream~new(path); f~open("write replace")
  f~charout("IBM4361_STATE/4" body~length crc32(body)||"0a"x); f~charout(body); f~close; return body~length
::method load class                                        /* machine: configured with the same devices and volumes */
  use arg machine,path,changed=""                          /* "changed": devices may have been plugged in or pulled out since */
  f=.stream~new(path); f~open("read binary"); all=f~charin(1,f~chars); f~close; e=all~pos("0a"x); parse value all~left(e-1) with schema size sum .
  if schema\=="IBM4361_STATE/3" & schema\=="IBM4361_STATE/4" then raise syntax 40.900 array("not a machine state" path)
  body=all~substr(e+1); drop all; if body~length\=size | crc32(body)\==sum then raise syntax 40.900 array("the machine state is damaged" path)
  do n over machine~channels~numbers; d=machine~channels~device(n); if d~isA(.S370Disk) then d~volume~forget; end      /* all changed tracks are in the state */
  cpu=machine~cpu; cpu~reset; cpu~load(0,copies("00"x,16777216)); p=1; seen=.directory~new; gone=.directory~new
  do while p<=size
    e=body~pos("0a"x,p); parse value body~substr(p,e-p) with name len; s=body~substr(e+1,len); p=e+len+2
    parse var name kind "." a "." t
    select case kind
      when "cpu" then image=self~unpack(s)
      when "mem" then cpu~load(a*2048,s)
      when "channels" then machine~channels~restore(self~unpack(s))
      when "device" then do; d=machine~channels~device(a); if d==.nil & changed\=="" then do; gone[a]=1; iterate; end; if d==.nil then raise syntax 40.900 array("the state has a device this machine has not" a); d~restore(self~unpack(s)); seen[a]=1; end
      when "track" then if gone[a]==.nil then machine~channels~device(a)~volume~changed[t]=self~unpackTrack(s)
      when "connection" then do; c=.nil; d=machine~channels~device(a); if d\==.nil then c=d~connection; parse var s sort "0a"x rest; if c\==.nil then if c~class~id==sort then c~resume(rest); end
      otherwise raise syntax 40.900 array("unknown record in the machine state" name)
    end
  end
  do n over machine~channels~numbers; if seen[n]==.nil & changed=="" then raise syntax 40.900 array("this machine has a device the state has not" n); machine~channels~device(n)~settled; end
  do n over gone~allIndexes~sort; machine~channels~work~remove(n); say "pulled out since the machine was saved:" n; end; do n over machine~channels~numbers; if seen[n]==.nil then say "plugged in since the machine was saved:" n; end
  cpu~restore(image); return machine
/* a sysplex: the machines, each to PATH.N, and what they share to PATH. A disk that several have is in each of them, the same everywhere */
::method savePlex class
  use arg plex,path
  body=self~pack(plex~state); do m over plex~members; self~save(m~machine,path"."m~number); end
  call SysFileDelete path; f=.stream~new(path); f~open("write replace"); f~charout("IBM4361_SYSPLEX/1" body~length crc32(body)||"0a"x); f~charout(body); f~close
::method loadPlex class                                    /* PLEX: the same machines have joined it, in the same order */
  use arg plex,path,changed=""
  f=.stream~new(path); f~open("read binary"); all=f~charin(1,f~chars); f~close; e=all~pos("0a"x); parse value all~left(e-1) with schema size sum .; body=all~substr(e+1)
  if schema\=="IBM4361_SYSPLEX/1" then raise syntax 40.900 array("not a frozen sysplex:" path); if body~length\=size | crc32(body)\==sum then raise syntax 40.900 array("the frozen sysplex is damaged:" path)
  do m over plex~members; self~load(m~machine,path"."m~number,changed); end; plex~restore(self~unpack(body)); return plex
/* a directory of strings, numbers, arrays and queues of strings, and directories of such */
::method pack class
  use arg d
  out=""; do k over d~allIndexes~sort
    v=d[k]
    select
      when v==.nil then out=out||self~item(k,"N","")
      when v~isA(.directory) then out=out||self~item(k,"D",self~pack(v))
      when v~isA(.queue) then out=out||self~item(k,"Q",self~list(v))
      when v~isA(.array) then out=out||self~item(k,"A",self~list(v))
      otherwise out=out||self~item(k,"S",v~string)
    end
  end
  return out
::method list class private; use arg v; o=""; do x over v; o=o||x~string~length||":"||x; end; return o
::method item class private; use arg k,t,v; return k v~length t||"0a"x||v||"0a"x
::method unpack class
  use arg s
  d=.directory~new; p=1
  do while p<=s~length
    e=s~pos("0a"x,p); h=s~substr(p,e-p); t=h~word(h~words); len=h~word(h~words-1); k=h~subword(1,h~words-2); v=s~substr(e+1,len); p=e+len+2
    select case t
      when "N" then nop
      when "D" then d[k]=self~unpack(v)
      when "A" then d[k]=self~unlist(v,.array~new)
      when "Q" then d[k]=self~unlist(v,.queue~new)
      otherwise d[k]=v
    end
  end
  return d
::method unlist class private; use arg s,a; p=1; do while p<=s~length; e=s~pos(":",p); n=s~substr(p,e-p); a~append(s~substr(e+1,n)); p=e+1+n; end; return a
::method packTrack class; use arg t; return .S370Volume~packTrack(t)
::method unpackTrack class; use arg s; return .S370Volume~unpackTrack(s)
::method put class private; use arg b,name,s; b~append(name s~length||"0a"x); b~append(s); b~append("0a"x)
/* a digest that shows damage; the estate's crypto package replaces it when the file leaves this machine */
::requires "S370Machine.cls"
::requires "S370Dasd.cls"
