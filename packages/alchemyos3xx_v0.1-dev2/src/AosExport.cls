/* AosExport.cls - the built system as volumes for Hercules: for those who run MVS 3.8j there and not on the 4361 of this estate.
   A volume without a layer is copied as TK5 has it. A volume with a layer is written anew in the same format (CKD_C370), every changed track laid in, tracks plain.
   The folder OUT gets   dasd/   the volumes      alchemyos3xx.cnf   a configuration for Hercules 3.13 and later
   Nothing in OUT may be published: it is TK5 with the overlays in it.
   Architecture: Tom Dyer. Code: Claude (Fable 5.2), 31 December 2026. */
::options digits 20
::class AosExport public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::constant VOLUMES "0390 tk5res.390|0391 tk5cat.391|0392 tk5dlb.392|0380 int001.380|0190 tso001.190|0191 tso002.191|0192 tso003.192|0248 page00.248|0249 spool0.249|0290 work01.290|0291 work02.291|0292 work03.292|0293 work04.293|0298 tk5001.298|0299 tk5002.299"
::method init; expose build original; use arg build,original
::method all                                               /* answers the lines of the configuration */
  expose build original
  use arg out,port=3270,reader=3505
  call SysMkDir out; call SysMkDir out"/dasd"; c=.array~new
  c~append("# AlchemyOS3xx on Hercules. Made by AosExport.cls; start in this folder:   hercules -f alchemyos3xx.cnf      then:   ipl 390")
  do l over .array~of("CPUSERIAL 000611","CPUMODEL 3033","MAINSIZE 16","XPNDSIZE 0","NUMCPU 1","ARCHMODE S/370","OSTAILOR QUIET","TZOFFSET +0000","CNSLPORT" port,"HTTPPORT" port+1,"0009 3215-C / noprompt"); c~append(l); end
  c~append("000C 3505 127.0.0.1:"reader "sockdev ascii trunc eof"); c~append("000D 3525 pch00d.txt ascii"); c~append("000E 1403 prt00e.txt"); c~append("000F 1403 prt00f.txt"); c~append("0002 3211 prt002.txt"); c~append("030E 1403 prt30e.txt"); c~append("010C 3505 * eof"); c~append("010D 3525 pch10d.txt ascii")
  c~append("00C0.8 3270"); c~append("03C0.8 3270"); c~append("0480 3420 *")
  do v over self~VOLUMES~makearray("|"); parse var v unit name; to=out"/dasd/"name; layer=build~layerOf(unit)
    if .stream~new(layer)~query("exists")=="" then do; address system "cp '"original"/"name"' '"to"'"; if rc\=0 then build~wrong("cannot copy" name); build~note(name": as TK5 has it"); end
    else build~note(name":" self~volume(build~path("volumes/"name),layer,to) "changed tracks laid in")
    f=.stream~new(to); f~open("read binary shared"); type="33"f~charin(17,1)~c2x; f~close; c~append(unit type "dasd/"name)
  end
  f=.stream~new(out"/alchemyos3xx.cnf"); f~open("write replace"); f~arrayout(c); f~close; return c
/* one volume: the image with plain tracks, the layer, the new image. The class of the emulator reads the layer, and refuses it when it was made on other tracks */
::method volume
  use arg from,layer,to
  v=.S370Volume~new(from); v~lay(layer); changed=v~changed; heads=v~heads; group=.directory~new; do t over changed~allIndexes; group[t%256]=1; end
  f=.stream~new(from); f~open("read binary shared"); h=f~charin(1,1024); n1=self~le(h,517,4); l1=f~charin(1025,n1*4); form=h~subchar(557); none="00000000"x||form||"00"x||form||"00"x
  o=.stream~new(to); o~open("write replace"); o~charout(h||copies("00"x,n1*4)); at=1024+n1*4; first=.mutablebuffer~new
  do g=0 to n1-1; a=self~le(l1,g*4+1,4)
    if a=0 & group[g]==.nil then do; first~append("00000000"x); iterate; end
    if a=0 then table=copies(none,256); else table=f~charin(a+1,2048)
    here=at; at=at+2048; body=.mutablebuffer~new; new=.mutablebuffer~new
    do i=0 to 255; t=g*256+i; e=table~substr(i*8+1,8)
      if changed[t]\==.nil then do; s="00"x||d2c(t%heads,2)||d2c(t//heads,2); do r over changed[t]; s=s||r[1]||r[2]||r[3]; end; s=s||copies("FF"x,8); end
      else do; p=self~le(e,1,4); len=self~le(e,5,2); if p=0 | len<6 then do; new~append(e); iterate; end; s=f~charin(p+1,len); end
      new~append(self~el(at,4)||self~el(s~length,2)||self~el(s~length,2)); body~append(s); at=at+s~length
    end
    o~charout(new~string); o~charout(body~string); first~append(self~el(here,4))
  end
  /* the second header: no longer open, its size, all of it used, no free space */
  o~charout(bitand(h~subchar(516),"7F"x),516); o~charout(self~el(at,4)||self~el(at,4)||copies("00"x,20),525); o~charout(first~string,1025); o~close; f~close; return changed~items
::method le private; use arg s,p,n; return s~substr(p,n)~reverse~c2d
::method el private; use arg v,n; return d2c(v,n)~reverse
::requires "S370Dasd.cls"
