/* S370Configuration.cls - the object that says what a machine is made of and what each device is connected to; it builds the machine.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 27 December 2026.

     c=.S370Configuration~new("TK5"); c~processor["version"]="FD"
     c~add("disk","0390","volume=tk5res.390")
     c~add("display","00C0-00C7","model=3279-S3G connect=tn3270:3270")
     m=c~build

   The same as text, one thing a line, read by S370Configuration~read(path) and written by asText:
     machine TK5
     processor version=FD serial=000611 model=3033
     absent BE
     processor paths=tk5.paths      stored operations, made by tools/learn.rex; without them the machine does the same, slower
     folder dasd=../dasd
     disk 0390 volume=tk5res.390
     display 00C0-00C7 model=3279-S3G connect=tn3270:3270

   New kinds of device and connection join by S370Configuration~device(kind,class) and ~scheme(name,class). */
::options digits 20
::class S370Configuration public
::constant module_version "0.4-dev23"
::constant module_lastChanged "2026-12-28"
::attribute name
::attribute processor get
::attribute folders get
::attribute entries get
::attribute base
::method activate class
  expose kinds schemes
  kinds=.directory~new; schemes=.directory~new
  kinds["disk"]=.S370DiskMaker; kinds["console"]=.S370Console; kinds["display"]=.S370Display; kinds["printer"]=.S370Printer; kinds["punch"]=.S370Punch
  kinds["reader"]=.S370Reader; kinds["tape"]=.S370Tape; kinds["line"]=.S370Line; kinds["lan"]=.S370Lan; kinds["offload"]=.S370Offload
  schemes["operator"]=.S370OperatorConnection; schemes["panel"]=.S370PanelConnection; schemes["tn3270"]=.S370TN3270Connection; schemes["spool"]=.S370SpoolConnection
  schemes["cards"]=.S370CardsConnection; schemes["deck"]=.S370DeckConnection; schemes["tapes"]=.S370TapesConnection; schemes["vnet"]=.S370VnetConnection; schemes["services"]=.S370ServicesConnection
::method device class; expose kinds; use arg kind,class; if arg()>1 then kinds[kind]=class; return kinds[kind]
::method scheme class; expose schemes; use arg name,class; if arg()>1 then schemes[name]=class; return schemes[name]
::method noEngine class                                    /* who wants the speed must be told how to get it; who said step is not told anything */
  h=.context~package~name; h=h~left(h~length-length("src/S370Configuration.cls"))
  return "no block engine: every instruction is done in ooRexx, with the same results but about 13 times slower. To build it (g++ and the headers of ooRexx, OOREXX_HOME):" -
    "sh" h"native/build.sh FOLDER   then put FOLDER into LD_LIBRARY_PATH. S370_BLOCKS=0 says that it is meant so."
::method init
  expose processor folders entries absent
  use arg name="S370"
  self~name=name; self~base="."; processor=.directory~new; folders=.directory~new; entries=.directory~new; absent=""
  processor["version"]="FD"; processor["serial"]="000611"; processor["model"]="4361"
::method absent; expose absent; use arg codes=""; absent=(absent codes)~strip; return absent
::method read class
  use arg path
  c=self~new; c~base=path~left(max(1,path~lastpos("/")-1)); if path~pos("/")=0 then c~base="."
  f=.stream~new(path); if f~query("exists")=="" then raise syntax 40.900 array("no configuration" path)
  do line over f~arrayin
    line=line~strip; if line="" | line~left(1)="#" then iterate; parse var line kind rest
    select case kind
      when "machine" then c~name=rest
      when "processor" then c~processor~putAll(self~options(rest))
      when "folder" then c~folders~putAll(self~options(rest))
      when "absent" then c~absent(rest)
      otherwise parse var rest numbers rest; c~add(kind,numbers,rest)
    end
  end
  f~close; return c
::method options class                                     /* key=value; a value with blanks stands in quotes */
  use arg s
  d=.directory~new
  do while s\=""
    parse var s k "=" s; if s~left(1)='"' then parse var s '"' v '"' s; else parse var s v s; d[k~strip]=v; end
  return d
::method add                                               /* numbers: 0390, or 00C0-00C7 */
  expose entries
  use arg kind,numbers,options=""
  if self~class~device(kind)==.nil then raise syntax 40.900 array("unknown device kind" kind)
  parse var numbers from "-" to; if to="" then to=from
  do n=x2d(from) to x2d(to); d=options; if \d~isA(.directory) then d=self~class~options(options); d=d~copy; d["kind"]=kind; entries[d2x(n,4)]=d; end
  return self
::method remove; expose entries; use arg number; entries~remove(number~right(4,0)); return self
::method connect; expose entries; use arg number,where; entries[number~right(4,0)]["connect"]=where; return self
::method in; use arg folder; if folder\="" & folder\="." then self~folders["dasd"]=folder; return self                  /* with the volumes from there */
::method offline                                           /* without terminals from outside: for tests, and for two machines at once */
  expose entries
  use arg schemes="tn3270"
  do n over entries~allIndexes; if entries[n]["connect"]\==.nil then if wordpos(entries[n]["connect"]~makearray(":")[1],schemes)>0 then entries[n]~remove("connect"); end; return self
::method path                                              /* a file name: in its folder, and that from where the configuration stands */
  expose folders
  use arg name,folder=""
  if name~left(1)="/" then return name; f=folders[folder]; if f\==.nil then name=f"/"name; if name~left(1)="/" then return name; return self~base"/"name
::method place                                             /* the same, or the folder itself */
  use arg name,folder; if name\="" then return self~path(name,folder); f=self~folders[folder]; if f==.nil then return self~base; return self~path(f)
::method check                                             /* what is wrong with it, as lines; none is good */
  expose entries processor
  bad=.array~new; if \(processor["version"]processor["serial"]processor["model"])~datatype("X") | (processor["version"]processor["serial"]processor["model"])~length\=12 then bad~append("processor: version, serial and model are 2, 6 and 4 hexadecimal digits")
  do n over entries~allIndexes~sort
    d=entries[n]; if d["kind"]="disk" then if d["volume"]==.nil then bad~append(n": a disk needs volume="); else if .stream~new(self~path(d["volume"],"dasd"))~query("exists")=="" then bad~append(n": no volume" d["volume"])
    if d["connect"]\==.nil then do; parse value d["connect"] with s ":"; if self~class~scheme(s)==.nil then bad~append(n": unknown connection" s); end
  end
  if processor["engine"]\==.nil then if wordpos(processor["engine"],"step block")=0 then bad~append("processor: engine is step or block")
  return bad
::method advice                                            /* what will work but surprise: the machine is built all the same */
  expose entries
  say=.array~new
  do n over entries~allIndexes~sort; k=entries[n]["kind"]; if entries[n]["connect"]==.nil then if wordpos(k,"printer punch console")>0 then say~append(n": this" k "is connected to nothing and will ask for the operator; MVS keeps what it has for it in its buffers"); end
  return say
::method build
  expose entries processor absent
  bad=self~check; if bad~items>0 then raise syntax 40.900 array("the configuration cannot be built:" bad~makestring("L","; "))
  known=processor["paths"]; if known\==.nil then do; known=.S370Paths~load(self~path(known)); known~install; end        /* stored operations: before the processor is made */
  m=.S370Machine~new; m~configuration=self; if known\==.nil then m~cpu~paths=known; m~cpu~identify(x2c(processor["version"]processor["serial"]processor["model"]"0000")); if absent\="" then m~cpu~absent(absent)
  if known==.nil & processor["engine"]\="step" & value("S370_BLOCKS",,"ENVIRONMENT")\=0 then if \m~cpu~useBlocks then .S370Notice~warn(self~class~noEngine)                /* blocks of instructions in one call, where native/ was built; engine=step or S370_BLOCKS=0: every one in ooRexx */
  do f over .array~of("operator","spool","cards","tapes"); if self~folders[f]\==.nil then call SysMkDir self~path(self~folders[f]); end
  open=.directory~new
  do n over entries~allIndexes~sort
    d=entries[n]~copy; d["configuration"]=self; dev=m~attach(n,self~class~device(d["kind"])~new(d))
    if d["connect"]==.nil then iterate
    parse value d["connect"] with s ":" rest; key=d["connect"]; if s="panel" & rest="" then key=key n; c=open[key]
    if c==.nil then do; if wordpos(s,"operator spool cards tapes")>0 then rest=self~place(rest,s); if s="deck" then do; o=""; do x over rest~makearray(","); o=o","self~path(x,s); end; rest=o~substr(2); end
      if d["replies"]\==.nil then d["replies"]=self~path(d["replies"]); c=self~class~scheme(s)~new(rest,d); open[key]=c; m~connections~append(c); end
    c~attach(dev)
  end
  return m
::method asText
  expose entries processor folders absent
  o=.array~of("machine" self~name,"processor"self~line(processor,"")); if absent\="" then o~append("absent" absent)
  if folders~items>0 then o~append("folder"self~line(folders,"")); do n over entries~allIndexes~sort; o~append(entries[n]["kind"] n||self~line(entries[n],"kind")); end
  return o~makestring("L","0a"x)"0a"x
::method line private; use arg d,not; o=""; do k over d~allIndexes~sort; if k=not then iterate; v=d[k]; if v~pos(" ")>0 then v='"'v'"'; o=o k"="v; end; return o
::class S370DiskMaker public                               /* a disk needs its volume open */
::method new class; use arg o; v=.S370Volume~new(o["configuration"]~path(o["volume"],"dasd")); if o["changes"]\==.nil then v~lay(o["configuration"]~path(o["changes"])); return .S370Disk~new(v)
::requires "S370Machine.cls"
::requires "S370Notice.cls"
::requires "S370Dasd.cls"
::requires "S370Connections.cls"
::requires "S370Lan.cls"
::requires "S370Paths.cls"
::requires "S370Offload.cls"
