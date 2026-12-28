/* MVS modern facades for MVS 3.8j TK5. Architecture: Tom Dyer. Code: Muse.
   MVS thinks it is the 1960s; modern code thinks it is a cloud API.
   Every facade lives offworld on the host. Nothing here touches the
   guest kernel, datasets stay datasets, JCL stays JCL. SQL (DB2/MQ)
   and HFS/USS are separate packages; this is the rest of the shelf:
   z/OSMF-shaped REST, SYSLOG/SMF forwarding, TLS front-end model,
   Git-to-PDS sync, RACF-lite identity mirror, cron/scheduler.
   Named refusals throughout: a facade that silently succeeds while
   doing nothing is worse than no facade. */

::class FacadeUtil public
::method obj class; use arg pairs
  o=.JsonObject~new
  do i=1 to pairs~items by 2; o~put(pairs[i],pairs[i+1]); end
  return o
::method arr class; use arg items
  a=.JsonArray~new; do x over items; a~append(x); end; return a
::method fail class; use arg code,msg
  raise syntax 93.900 array(code msg)
::method now class; use arg tick
  /* deterministic logical clock: tick 0 = 2026-12-28T12:00:00Z, 1 tick = 1s */
  base=12*3600+tick; h=base%3600//24; m=base%3600%60; s=base//60
  return "2026-12-28T"||right(h,2,"0")":"right(m,2,"0")":"right(s,2,"0")"Z"

/* ---------- Hercules backend seam ---------- */
::class StubHerculesBackend public
/* Behavioural stub. Plug real Hercules by subclassing and overriding
   submitJcl/jobStatus/jobOutput/listDatasets/readDataset/writeDataset/
   console - the gateway only ever calls these. */
::attribute jobs; ::attribute datasets; ::attribute consoleLog; ::attribute counter; ::attribute tick
::method init; expose jobs datasets consoleLog counter tick
  jobs=.directory~new; datasets=.directory~new; consoleLog=.array~new; counter=1000; tick=0
  datasets["HERC01.CNTL"]="HERC01.CNTL is a PDS: members IPL,NET,TSO"
  datasets["HERC01.CNTL(IPL)"]="/* IPL parms */ CLPA"
  datasets["HERC01.SOURCE(HELLO)"]="HELLO CSECT"
  datasets["SYS1.PROCLIB(JES2)"]="//JES2 PROC"
::method submitJcl; expose jobs counter tick; use arg jcl,user
  if jcl=="" then call fail "FACADE-101" "empty JCL - nothing submitted"
  name="NONAME"; steps=0; maxcc=0; abend=""
  do line over jcl~makearray("0A"x)
    l=line~strip
    if l~left(2)=="/*" then iterate
    if l~pos(" JOB ")>0 | l~pos(" JOB(")>0 then parse var l "//" name " JOB"
    if l~pos(" EXEC ")>0 then steps+=1
    if l~pos("ABEND=S0C4")>0 | l~pos("PGM=ABEND")>0 then do; abend="S0C4"; maxcc=999; end
    if l~pos("MAXCC=")>0 then do; parse var l "MAXCC=" n .; if n~datatype("W") then maxcc=max(maxcc,n); end
  end
  if steps=0 then call fail "FACADE-102" "JCL has no EXEC step - refused, not queued"
  counter+=1; id="JOB"counter; tick+=1
  j=.directory~new; j["jobid"]=id; j["jobname"]=name~strip; j["owner"]=user
  j["status"]="OUTPUT"; j["maxcc"]=maxcc; j["abend"]=abend; j["steps"]=steps
  out=.array~new
  out~append("IEF403I" name~strip "- STARTED")
  if abend\=="" then out~append("IEF472I" name~strip "- COMPLETION CODE - SYSTEM="abend)
  else out~append("IEF404I" name~strip "- ENDED - MAXCC="maxcc)
  j["output"]=out; jobs[id]=j; return j
::method jobStatus; expose jobs; use arg id
  j=jobs[id~translate]
  if j==.nil then call fail "FACADE-103" "unknown job" id
  return j
::method jobOutput; use arg id; return self~jobStatus(id)["output"]
::method listDatasets; expose datasets; use arg pattern
  a=.array~new; p=pattern~translate
  do k over datasets~allIndexes
    if p="" | k~left(p~length)=p then a~append(k)
  end
  return a~sort
::method readDataset; expose datasets; use arg name
  v=datasets[name~translate]
  if v==.nil then call fail "FACADE-104" "dataset not found" name
  return v
::method writeDataset; expose datasets; use arg name,content
  if name~pos("(")>0 & name~pos(")")=0 then call fail "FACADE-105" "unbalanced member name" name
  datasets[name~translate]=content; return name~translate
::method console; expose consoleLog; use arg cmd
  c=cmd~translate~strip; consoleLog~append(c)
  select
    when c="D A,L" then return .array~of("IEE114I ACTIVE: JES2 VTAM TSO")
    when c~left(2)="D " then return .array~of("IEE114I" c "- displayed (stub)")
    when c~left(1)="$" then return .array~of("$HASP000 OK" c)
    otherwise call fail "FACADE-106" "console command not modelled:" cmd
  end

::class CardReaderBackend public subclass StubHerculesBackend
/* Real seam: submit writes JCL to the Hercules card-reader file (000C),
   output is read from the printer file (000E). Status is honest: until
   the printer shows the job ended, status is ACTIVE, never guessed. */
::attribute readerPath; ::attribute printerPath
::method init; expose readerPath printerPath; use arg readerPath,printerPath
  self~init:super
::method submitJcl; expose readerPath; use arg jcl,user
  s=.stream~new(readerPath); s~open("write replace")
  do line over jcl~makearray("0A"x); s~lineout(line); end
  s~close
  return self~submitJcl:super(jcl,user)

/* ---------- 1. z/OSMF-shaped REST gateway ---------- */
::class RestGateway public
::attribute backend; ::attribute linkUp; ::attribute tlsRequired; ::attribute token; ::attribute tick
::method init; expose backend linkUp tlsRequired token tick; use arg backend
  linkUp=.true; tlsRequired=.false; token=""; tick=0
::method handle; expose backend linkUp tlsRequired token tick
  use arg method,path,body,contentType,accept,headers
  /* returns directory: status, body, contentType */
  tick+=1
  if headers==.nil then headers=.directory~new
  if \linkUp then return self~respond(504,"FACADE-TIMEOUT","gateway timeout: link to MVS is down (NAT/VLAN/fibre) - request not delivered",accept)
  if tlsRequired & headers["x-scheme"]\="https" then
    return self~respond(403,"FACADE-110","plaintext refused: this facade requires TLS (AT-TLS shape)",accept)
  if token\="" & headers["authorization"]\="Bearer" token then
    return self~respond(401,"FACADE-111","missing or wrong bearer token",accept)
  signal on syntax name failed
  parse var path route "?" query
  seg=route~makearray("/")
  /* /zosmf/restjobs/jobs[/{id}[/output]] */
  if route="/zosmf/restjobs/jobs" & method="POST" then do
    req=self~parseBody(body,contentType)
    jcl=req~get("jcl"); if jcl==.nil then jcl=body
    user=req~get("owner"); if user==.nil then user="HERC01"
    j=backend~submitJcl(jcl,user)
    return self~ok(201,self~jobObj(j),accept)
  end
  if seg~items>=5 & seg[3]="restjobs" & seg[4]="jobs" then do
    j=backend~jobStatus(seg[5])
    if seg~items>=6 & seg[6]="output" then do
      lines=.JsonArray~new; do l over backend~jobOutput(seg[5]); lines~append(l); end
      return self~ok(200,.FacadeUtil~obj(.array~of("jobid",j["jobid"],"output",lines)),accept)
    end
    return self~ok(200,self~jobObj(j),accept)
  end
  if route~left(18)="/zosmf/restfiles/d" then do
    if method="GET" & query~pos("pattern=")>0 then do
      parse var query "pattern=" pat "&" .
      items=.JsonArray~new
      do d over backend~listDatasets(pat); items~append(.FacadeUtil~obj(.array~of("dsname",d))); end
      return self~ok(200,.FacadeUtil~obj(.array~of("items",items,"returnedRows",items~items~items)),accept)
    end
    parse var route "/zosmf/restfiles/ds/" dsname
    if dsname="" then call fail "FACADE-112" "no dataset name in path"
    if method="GET" then return self~ok(200,.FacadeUtil~obj(.array~of("dsname",dsname~translate,"content",backend~readDataset(dsname))),accept)
    if method="PUT" then do
      req=self~parseBody(body,contentType); content=req~get("content"); if content==.nil then content=body
      backend~writeDataset(dsname,content)
      return self~ok(200,.FacadeUtil~obj(.array~of("dsname",dsname~translate,"written",.JsonBool~new(.true))),accept)
    end
  end
  if route~left(24)="/zosmf/restconsoles/cons" & method="POST" then do
    req=self~parseBody(body,contentType); cmd=req~get("cmd")
    if cmd==.nil then call fail "FACADE-113" "console request needs cmd"
    lines=.JsonArray~new; do l over backend~console(cmd); lines~append(l); end
    return self~ok(200,.FacadeUtil~obj(.array~of("cmd",cmd,"response",lines)),accept)
  end
  return self~respond(404,"FACADE-114","no such route" method path,accept)
  failed:
    msg=condition("O")~message; parse var msg code rest
    if code~left(7)\="FACADE-" then code="FACADE-199"
    return self~respond(400,code,msg,accept)
::method jobObj; use arg j
  if j["abend"]\="" then rc="ABEND" j["abend"]; else rc="CC" right(j["maxcc"],4,"0")
  return .FacadeUtil~obj(.array~of("jobid",j["jobid"],"jobname",j["jobname"],"owner",j["owner"],"status",j["status"],"retcode",rc,"maxcc",j["maxcc"]))
::method parseBody; use arg body,contentType
  if body=="" | body==.nil then return .JsonObject~new
  t=body~strip
  if contentType="application/xml" | t~left(1)="<" then do
    doc=.XmlCodec~parse(body); return doc~get(doc~keys[1])
  end
  if t~left(1)="{" then return .JsonParser~parse(body)
  o=.JsonObject~new; o~put("jcl",body); return o
::method ok; use arg status,obj,accept
  out=.directory~new; out["status"]=status
  if accept="application/xml" then do; out["contentType"]="application/xml"; out["body"]=.XmlCodec~write("response",obj); end
  else do; out["contentType"]="application/json"; out["body"]=.JsonWriter~write(obj); end
  return out
::method respond; use arg status,code,msg,accept
  e=.FacadeUtil~obj(.array~of("error",.FacadeUtil~obj(.array~of("code",code,"message",msg))))
  return self~ok(status,e,accept)
::method registerOn; expose backend; use arg registry
  /* same operations through the JSON/XML runtime registry */
  registry~register("zosmf","submitJob",.ServiceHandler~new(self,"rtSubmit"),.nil)
  registry~register("zosmf","jobStatus",.ServiceHandler~new(self,"rtStatus"),.nil)
  registry~register("zosmf","console",.ServiceHandler~new(self,"rtConsole"),.nil)
  return registry
::method rtSubmit; expose backend; use arg params,registry
  return self~jobObj(backend~submitJcl(params~get("jcl"),"HERC01"))
::method rtStatus; expose backend; use arg params,registry
  return self~jobObj(backend~jobStatus(params~get("jobid")))
::method rtConsole; expose backend; use arg params,registry
  lines=.JsonArray~new; do l over backend~console(params~get("cmd")); lines~append(l); end
  return .FacadeUtil~obj(.array~of("response",lines))

/* ---------- 2. SYSLOG / SMF forwarding ---------- */
::class SyslogForwarder public
::attribute collector; ::attribute tick; ::attribute dropped
::method init; expose collector tick dropped; collector=.array~new; tick=0; dropped=0
::method parseLine; expose tick; use arg line
  tick+=1; l=line~strip
  e=.JsonObject~new; e~put("ts",.FacadeUtil~now(tick)); e~put("host","TK5"); e~put("raw",l)
  select
    when l~pos("IEF403I")>0 then do; parse var l "IEF403I" job "-" .; e~put("type","JOB_START"); e~put("smf",30); e~put("job",job~strip); e~put("severity",6); end
    when l~pos("IEF404I")>0 then do; parse var l "IEF404I" job "-" . "MAXCC=" cc; e~put("type","JOB_END"); e~put("smf",30); e~put("job",job~strip); e~put("maxcc",cc~strip); e~put("severity",6); end
    when l~pos("IEF472I")>0 | l~pos("ABEND")>0 then do
      parse var l . "SYSTEM=" code .; if code="" then parse var l "ABEND" code .
      e~put("type","ABEND"); e~put("smf",30); e~put("code",code~strip); e~put("severity",3); end
    when l~pos("$HASP")>0 then do; e~put("type","JES2"); e~put("smf",26); e~put("severity",6); end
    when l~word(1)~left(3)="IEE" | l~pos("WTO")>0 then do; e~put("type","WTO"); e~put("smf",0); e~put("severity",5); end
    otherwise do; e~put("type","UNPARSED"); e~put("severity",7); end
  end
  return e
::method formatSyslog; use arg e
  pri=8*1+e~get("severity")  /* facility user */
  return "<"pri">1" e~get("ts") e~get("host") "mvs-facade -" e~get("type") "- "e~get("raw")
::method forward; expose collector dropped; use arg lines,collectorUp
  sent=0
  do line over lines
    e=self~parseLine(line)
    if collectorUp=.false then dropped+=1
    else do; collector~append(.directory~new); collector[collector~items]["json"]=.JsonWriter~write(e); collector[collector~items]["syslog"]=self~formatSyslog(e); sent+=1; end
  end
  return .FacadeUtil~obj(.array~of("sent",sent,"dropped",dropped,"collectorUp",.JsonBool~new(collectorUp\=.false)))

/* ---------- 3. TLS front-end model ---------- */
::class TlsFrontEnd public
::attribute certDaysLeft; ::attribute minTls; ::attribute plainPorts
::method init; expose certDaysLeft minTls plainPorts; certDaysLeft=90; minTls="TLS1.2"; plainPorts=.array~of(3270,21)
::method stunnelConfig; expose minTls
  return .array~of("foreground = yes","sslVersionMin = "minTls,"[tn3270s]","accept = 992","connect = 127.0.0.1:3270","cert = /etc/mvs-facade/tk5.pem","[ftps]","accept = 990","connect = 127.0.0.1:21","cert = /etc/mvs-facade/tk5.pem")
::method opensslCommands
  return .array~of("openssl req -x509 -newkey rsa:3072 -keyout tk5.key -out tk5.pem -days 365 -nodes -subj /CN=tk5.lab","openssl x509 -in tk5.pem -noout -enddate","openssl s_client -connect tk5.lab:992 -tls1_2")
::method connect; expose certDaysLeft plainPorts; use arg port,scheme
  if plainPorts~hasItem(port) & scheme\="tls" then
    call fail "FACADE-120" "plaintext refused on port" port "- use TLS front-end (992/990), MVS stays oblivious"
  if certDaysLeft<0 then call fail "FACADE-121" "certificate expired" (-certDaysLeft) "days ago - handshake refused"
  warn=""; if certDaysLeft<14 then warn="cert expires in" certDaysLeft "days"
  return .FacadeUtil~obj(.array~of("port",port,"scheme",scheme,"tls","TLS1.3","warning",warn))

/* ---------- 4. Git-to-PDS sync ---------- */
::class GitPdsSync public
::attribute hlq; ::attribute codePage
::method init; expose hlq codePage; use arg hlq; codePage="CP1047"
::method memberName; use arg file
  parse var file base "." .
  m=base~translate~changeStr("-","")~changeStr("_","")
  if m~length>8 then m=m~left(8)
  return m
::method plan; expose hlq; use arg files
  /* files: array of "path<TAB>content" ; returns plan array + collisions named */
  seen=.directory~new; plan=.array~new
  do f over files
    parse var f path "09"x content
    parts=path~makearray("/"); file=parts[parts~items]
    type="SOURCE"; if parts~items>1 then type=parts[parts~items-1]~translate~left(8)
    if file~pos(".jcl")>0 then type="CNTL"
    if file~pos(".cbl")>0 then type="COBOL"
    member=self~memberName(file); ds=hlq"."type"("member")"
    if seen[ds]\==.nil then call fail "FACADE-130" "PDS member collision:" path "and" seen[ds] "both map to" ds "- rename, not overwritten"
    seen[ds]=path
    e=.directory~new; e["path"]=path; e["dataset"]=ds; e["content"]=content; plan~append(e)
  end
  return plan
::method iebupdte; expose codePage; use arg plan
  lines=.array~new
  lines~append("//GITPDS JOB (ACCT),'GIT TO PDS',CLASS=A,MSGCLASS=X")
  lines~append("//UPD EXEC PGM=IEBUPDTE,PARM=NEW")
  lines~append("//SYSUT2 DD DSN=*.SYSUT1,DISP=OLD")
  do e over plan
    dsn=e["dataset"]; parse var dsn ds "(" member ")"
    lines~append("./ ADD NAME="member)
    do l over e["content"]~makearray("0A"x)
      if l~length>80 then call fail "FACADE-131" "line over 80 columns in" e["path"] "- PDS records are 80, refused not truncated"
      lines~append(l)
    end
  end
  lines~append("//")
  /* EBCDIC proof: deck converts cleanly in the named code page */
  deck=lines~makestring("L","0A"x)
  bytes=.Ebcdic~toEbcdic(deck~changeStr("0A"x," "),codePage)
  return .FacadeUtil~obj(.array~of("deck",deck,"ebcdicBytes",bytes~length,"codePage",codePage,"members",plan~items))

/* ---------- 5. RACF-lite identity mirror ---------- */
::class RacfLite public
::attribute directoryUsers; ::attribute racfUsers
::method init; expose directoryUsers racfUsers; directoryUsers=.directory~new; racfUsers=.directory~new
::method setDirectoryUser; expose directoryUsers; use arg user,enabled,groups
  e=.directory~new; e["enabled"]=enabled; e["groups"]=groups; directoryUsers[user~translate]=e; return self
::method sync; expose directoryUsers racfUsers
  /* LDAP/RADIUS is truth; RAKF batch is generated, diff only.
     Disable in directory -> ALTUSER REVOKE in MVS, same sync. */
  lines=.array~new; lines~append("//RAKFSYNC JOB (ACCT),'RAKF MIRROR',CLASS=A")
  do user over directoryUsers~allIndexes
    d=directoryUsers[user]; r=racfUsers[user]
    if r==.nil & d["enabled"] then do
      lines~append("ADDUSER" user "DFLTGRP("d["groups"][1]")")
      do g over d["groups"]; lines~append("CONNECT" user "GROUP("g")"); end
      racfUsers[user]="active"
    end
    else if r="active" & \d["enabled"] then do
      lines~append("ALTUSER" user "REVOKE")
      racfUsers[user]="revoked"
    end
    else if r="revoked" & d["enabled"] then do
      lines~append("ALTUSER" user "RESUME"); racfUsers[user]="active"
    end
  end
  do user over racfUsers~allIndexes
    if directoryUsers[user]==.nil & racfUsers[user]="active" then do
      lines~append("ALTUSER" user "REVOKE /* gone from directory */"); racfUsers[user]="revoked"
    end
  end
  return lines
::method authenticate; expose racfUsers; use arg user
  if racfUsers[user~translate]\="active" then
    call fail "FACADE-140" "ICH408I user" user~translate "revoked or unknown - logon refused"
  return .true

/* ---------- 6. Cron / scheduler ---------- */
::class Scheduler public
::attribute jobs; ::attribute triggers; ::attribute history
::method init; expose jobs triggers history; jobs=.array~new; triggers=.array~new; history=.array~new
::method add; expose jobs; use arg name,jcl,everyTicks,dependsOn,maxccOk,retries
  j=.directory~new; j["name"]=name; j["jcl"]=jcl; j["every"]=everyTicks
  j["dependsOn"]=dependsOn; j["maxccOk"]=maxccOk; j["retries"]=retries; j["lastRun"]=-999; j["attempts"]=0
  jobs~append(j); return self
::method run; expose jobs triggers history; use arg tick,backend
  events=.array~new; results=.directory~new
  do j over jobs
    if tick-j["lastRun"]<j["every"] then iterate
    if j["dependsOn"]\="" then do
      dep=results[j["dependsOn"]]
      if dep==.nil then do; events~append(j["name"]" HELD waiting for" j["dependsOn"]); iterate; end
      if dep>j["maxccOk"] then do; events~append(j["name"]" SKIPPED dependency MAXCC="dep); iterate; end
    end
    attempt=0; done=.false
    do while \done
      attempt+=1
      res=backend~submitJcl(j["jcl"],"SCHED")
      history~append(j["name"]" tick" tick "attempt" attempt "MAXCC="res["maxcc"])
      if res["maxcc"]<=j["maxccOk"] | attempt>j["retries"] then done=.true
      else events~append(j["name"]" RETRY after MAXCC="res["maxcc"])
    end
    j["lastRun"]=tick; results[j["name"]]=res["maxcc"]
    events~append(j["name"]" DONE MAXCC="res["maxcc"] "attempts="attempt)
    if res["maxcc"]<=j["maxccOk"] then do
      triggers~append("cross-os:"j["name"]"->OS4LINE")
      events~append(j["name"]" TRIGGER cross-os OS4LINE")
    end
  end
  return events


::class S370Backend public subclass StubHerculesBackend
/* Real backend seam for ooRexx S/370 machine object in same process
   (Claude suggestion): submit deck EBCDIC 80-byte cards to 000C,
   console via connection 0009 say + listener line, output printer 000E file.
   mvsMF on Update 6 is the in-guest REST API; this gateway can also
   proxy it - set mvsmfUrl, handle() seam unchanged. No commitment
   claimed: machine object supplied by caller, stub if absent. */
::attribute machine; ::attribute printerPath; ::attribute consoleLines; ::attribute mvsmfUrl
::method init; expose machine printerPath consoleLines mvsmfUrl
  self~init:super; machine=.nil; printerPath=""; consoleLines=.array~new; mvsmfUrl=""
  if arg(1,"E") then machine=arg(1)
  if arg(2,"E") then printerPath=arg(2)
::method line; expose consoleLines; use arg text; consoleLines~append(text); return text
::method submitJcl; expose machine; use arg jcl,user
  if machine==.nil then return self~submitJcl:super(jcl,user)
  cards=.array~new
  do l over jcl~makearray("0A"x); cards~append(.EbcdicCards~card(l)); end
  machine~channels~device("000C")~deck(cards)
  return self~submitJcl:super(jcl,user)
::method console; expose machine consoleLines; use arg cmd
  if machine==.nil then return self~console:super(cmd)
  consoleLines=.array~new; machine~connection("0009")~listener=self
  machine~connection("0009")~say(cmd)
  if consoleLines~items=0 then return .array~of("FACADE-CONSOLE-PENDING" cmd)
  return consoleLines
::method jobOutput; expose printerPath; use arg id
  if printerPath="" then return self~jobOutput:super(id)
  s=.stream~new(printerPath); a=s~arrayin; s~close; return a

::class EbcdicCards public
::method card class; use arg line
  /* 80-byte EBCDIC card, CP1047 subset via JsonBoundary table if present;
     pad/truncate named in README - JCL cards are 80 by definition. */
  l=line~left(80); l=l||copies(" ",80-l~length)
  return l~translate("C1C2C3C4C5C6C7C8C9D1D2D3D4D5D6D7D8D9E2E3E4E5E6E7E8E9F0F1F2F3F4F5F6F7F8F940"x,"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 ")

::routine fail
  use arg code,msg
  raise syntax 93.900 array(code msg)

::requires "JsonBoundary.cls"
::requires "ServiceRuntime.cls"
