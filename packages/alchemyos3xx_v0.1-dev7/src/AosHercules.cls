/* AosHercules.cls - the witness: the same system on Hercules, and the same tables typed there.
   It stands where AosBuild.cls stands for AosZos.cls and AosDeck.cls: a console, a card reader, a printer and a clock. Only that all of it is a Hercules
   that this class starts in the folder OUT:
     commands go to the HTTP port of Hercules (one above that of the terminals), because without a panel Hercules 3.13 reads nothing else;   the console is OUT/hercules.log;   cards go to the socket of its reader;   the printout is OUT/prt00e.txt
   What is of the 4361 only is left out: the TCP services of overlay 20 (their device is not in Hercules), so the answer at IEA101A is the plain one.
   Architecture: Tom Dyer. Code: Claude (Fable 5.2), 31 December 2026. */
::options digits 20
::class AosHercules public subclass AosBuild
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-31"
::constant READER 3505
::attribute out get
::method place; expose out said at ready rules count running; use arg out; said=.array~new; at=0; ready=.false; rules=.array~new; count=0; running=.false; self~port=3275
/* the things AosZos.cls asks the machine */
::method machine; return self
::method cpu; return self
::method now; return time("F")*10                            /* the clock on the wall, in the units of the clock of MVS */
::method ic; expose count; count=count+1; return count       /* never still: Hercules does not say how many instructions it ran */
::method close; expose running; if \running then return; running=.false; self~command("quit"); call SysSleep 3
::method wrong; use arg text; self~close; self~wrong:super(text)   /* a Hercules that is left running keeps the ports, and the next one comes up without its reader */
::method free private                                      /* nobody may answer at our ports before we start */
  do p over .array~of(self~port, self~port+1, self~READER)
    s=.socket~new; busy=s~connect(.inetaddress~new("127.0.0.1",p))>=0; s~close; if busy then self~wrong("port" p "is in use, perhaps by a Hercules that still runs: stop it first")
  end
::method write; expose out; use arg name,lines; f=.stream~new(out"/"name); f~open("write replace"); f~arrayout(lines); f~close
::method command                                           /* a line as at the panel of Hercules; "/" before it: for the console of MVS */
  use arg text; x=""; do i=1 to text~length; c=text~subchar(i); if c~datatype("A") then x=x||c; else x=x"%"c~c2x; end
  s=.socket~new; if s~connect(.inetaddress~new("127.0.0.1",self~port+1))<0 then self~wrong("Hercules does not answer at its HTTP port"); s~send("GET /cgi-bin/tasks/syslog?command=" || x || " HTTP/1.0" ||"0d0a0d0a"x); do 50; r=s~recv(65536); if r=="" | r==.nil then leave; end; s~close
::method export; expose out; use arg original; if .stream~new(out"/alchemyos3xx.cnf")~query("exists")\=="" then return; self~note("making the volumes for Hercules in" out); .AosExport~new(self,original)~all(out,self~port,self~READER)
::method load                                              /* Hercules, the load from 0390, and the answers of the operator until MVS is complete */
  expose out ready rules running
  self~free
  do l over .stream~new(self~path("replies.txt"))~arrayin; if l="" | l~left(1)=="#" then iterate; parse var l id answer; answer=answer~strip; if answer=="(enter)" | answer~pos(",75")>0 then answer=""; rules~append(.array~of(id,answer)); end
  address system "cd '"out"' && : >hercules.log && rm -f prt00e.txt && (HERCULES_RC=/dev/null nohup hercules -d -f alchemyos3xx.cnf >hercules.log 2>&1 </dev/null &)"
  call SysSleep 3; running=.true; self~command("ipl 390"); t=time("F"); self~note("Hercules loads from 0390")
  do until ready; self~go(1); if (time("F")-t)%1000000>900 then self~wrong("MVS is not complete after 15 minutes, see" out"/hercules.log"); end
  self~go(100); self~note("MVS is complete after" (time("F")-t)%1000000 "s")
::method poll private                                      /* what the log has that is new, line by line */
  expose out said at ready rules rest
  if \var("REST") then rest=""; f=.stream~new(out"/hercules.log"); if f~open("read binary shared")\=="READY:" then return; n=f~chars; if n<=at then do; f~close; return; end
  new=rest||f~charin(at+1,n-at); f~close; at=n; k=new~lastPos("0a"x); if k=0 then do; rest=new; return; end; rest=new~substr(k+1)
  do l over new~left(k-1)~makearray("0a"x); l=l~strip("T","0d"x)~strip("T"); said~append(l); if l~pos("system initialization complete")>0 then ready=.true
    do r over rules; if r[1]\=="" then if l~pos(r[1])>0 then do; self~command("/"r[2]); self~note("operator:" r[1] "->" r[2]); r[1]=""; end; end
    if l~pos("HHCCF044E")>0 then self~wrong("Hercules did not get a device:" l)
    if l~pos("HHCCP011I")>0 | l~pos("disabled wait")>0 then self~wrong("Hercules: the machine stopped:" l); end
::method heard; expose said; return said
::method said; expose said; use arg text; do l over said; if l~pos(text)>0 then return .true; end; return .false
::method go; use arg n; do n; call SysSleep 0.1; self~poll; end
::method save
::method say; use arg command; self~command("/"command); self~go(10)
::method submit                                            /* as in AosBuild.cls: cards without the JOB statement, answers what the job printed */
  expose out said
  use arg name,lines,limit=6000,worst=0
  card=self~card; if card~items=0 then self~wrong("no JOB statement"); p=out"/prt00e.txt"; f=.stream~new(p); was=0; if f~query("exists")\=="" then was=f~query("size"); x=.array~new; x~append("//"name~left(8) card[1]~subword(2)); do i=2 to card~items; x~append(card[i]); end
  do l over lines; if l~length>80 then self~wrong("longer than a card:" l); x~append(l); end; if lines~lastItem\=="//" then x~append("//")
  said~empty; self~note("job" name", " x~items "cards"); s=.socket~new; if s~connect(.inetaddress~new("127.0.0.1",self~READER))<0 then self~wrong("the reader of Hercules does not answer"); s~send(x~makestring("L","0a"x)"0a"x); s~close; n=0; t=time("F")
  do forever; self~go(1); n=n+1; if self~said("$HASP395" name~left(8)) | self~said("$HASP395" name" ") then leave; if self~said("IEF452I" name) | self~said("IEFC452I" name) then if worst=="ANY" then leave; else self~wrong("JCL error in job" name", see prt00e.txt"); if n>limit then self~wrong("job" name "does not end"); end
  do 600 until self~said("$HASP250" name); self~go(1); end; self~go(10); f=.stream~new(p); f~open("read binary shared"); text=f~charin(was+1,f~query("size")-was); f~close
  if worst=="ANY" then return text
  bad=.array~new; do l over text~makearray("0a"x); parse var l "IEF142I" job step . "COND CODE" code .; if code\="" then do; self~note(l~substr(l~pos("IEF142I")+8)~space); if code~datatype("W") then if code>worst then bad~append(l~strip); end; if l~pos("IEF450I")>0 | l~pos("IEF272I")>0 then bad~append(l~strip); end
  self~note("job" name "ended after" (time("F")-t)%1000000 "s"); if bad~items>0 then do; do l over bad; self~log~log(.Log~WARN,l); end; self~wrong("job" name "did not go well, see prt00e.txt"); end; return text
::requires "AosBuild.cls"
::requires "AosExport.cls"
::requires "socket.cls"
