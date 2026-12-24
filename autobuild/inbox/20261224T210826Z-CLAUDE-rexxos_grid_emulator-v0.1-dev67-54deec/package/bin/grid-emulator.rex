/* grid-emulator.rex SCENARIO [--quiet] -- run a scenario on the grid emulator; exit 0 when every expectation holds.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9-10 Dec 2026.  rexxos_grid_emulator v0.1-dev9 (resident services: Claude (Fable 5.2)).
   dev4 job errors (Cornerman chat): a job that raises is a JOB ERROR, not a dead MI.  "JOB ERROR" is an implicit
   EXPECT-NOT unless the scenario EXPECTs it; then a job stopped by its error is reported STOPPED and not counted.

   Scenario lines (# starts a comment; words are blank-separated):
     MU name location              an MU emulator; location like uk-london (zone = the first two letters)
     MI name mu                    an MI emulator in that MU
     LINK mu-a mu-b                an upstream link between two MUs
     CONTROL mu port               the MU's control socket on 127.0.0.1:port (rexx gridctl.rex port STATUS)
     STORAGE mu                    dev6: the Storage Fabric node of the MU's site
     WITNESS mu                    dev16: the MU votes in the quorum though it hosts no MI
     STAY seconds                  dev17: the run does not end before this (for clients attached from outside)
     JOB id location classfile class datafile label parts rows [noref] [client=MU] [grant=A.cls,B.cls] [umi|umi=ms] [umiwidth=N]
       [umiprovide=FILE]  (dev32: injected libraries and file slots for the job's µMIs; one provision per MI)
                                   submit from that location: a label from the label table (ANY, UK-RESIDENT, FVEY,
                                   EU-RESIDENT, or one a LABEL line adds); datafile - for none.
     LABEL name zone zone ...      dev20: a residency label and the zones (two-letter site prefixes) it is lawful in
                                   client=MU: the submitter waits at that MU instead (so a bulldozer at the
                                   job's site does not take the observer with it).  dev6: a class with a run
                                   method is a durable job: run(sf) gets the Storage Fabric; rows is passed to init
                                   grant=: the packages the job requires that may run outside the MI security
                                   manager; with a list, any other required package refuses the job
     SERVICE id location classfile class requestfile label [client=MU] [grant=A.cls,B.cls] [replies]
                                   dev9: a resident service (handle, effects, state), live and backup in two lawful
                                   sites, called by the name SVC.id.  The runner's client sends the request file's
                                   lines in order as requests r1, r2, ..., each again every 2 s until answered.
                                   replies (dev19): every reply goes to the log (else only UNCERTAIN, journal, every 50th)
     AT id.P1 rN:phase command     dev9: inside the service's live MI at request rN: received, intent, executed,
                                   committed or replied
     AFTER seconds PROBE-CALL id mu   dev9: one request to the service from a client at that MU
     AT part step command          when the part reports that step; @live = the MI that reported it, @site its site
     AT part step:phase command    dev6: fired inside the live MI at that call of a durable part, at phase intent
                                   (DELTA about to go), commit (ACK in, COMMIT not sent), write (one of two PUTs
                                   sent) or stored (two sites hold it, not yet done); step ?lo-hi is random in that
                                   range and phase ? a random phase (seed GRID_SEED, logged)
                                   FREEZE mi seconds thaws by itself after that many seconds
     AFTER seconds command         seconds after the jobs are submitted
     COMBINE name job job rate [location]  one report over two jobs, the second scaled by rate, made at
                                   location (default uk-london); UK-derived sums may be combined only in the UK
     EXPECT text                   a log line must contain the text
     EXPECT-NOT text               no log line may contain the text
                                   (JOB ERROR is an EXPECT-NOT by default, unless an EXPECT names it)
     TIMEOUT seconds
     MODE processes [noshell] [memory MB]   each MI its own OS process (put it before the MI lines)
   Commands: KILL mi, FREEZE mi [s], THAW mi, REVIVE mi, CUT a b, HEAL a b, DELAY a b ms, DROP a b pct, STATUS,
   dev6: KILL SITE site [s] (the bulldozer: every MU, MI, storage node, queue and link at the site at once;
   rebuilt empty after s seconds), REVIVE SITE site */
parse arg scn opts
if scn=="" then do; say "usage: rexx grid-emulator.rex SCENARIO [--quiet]"; exit 2; end
numeric digits 40
quiet=(pos("--quiet", opts)>0)
seed=value("GRID_SEED",,"ENVIRONMENT"); if \datatype(seed, "W") then seed=random(1, 99999)
ignore=random(1, 2, seed)
here=filespec("L", scn)
provider=gridInstallCrypto()
ignore=gridSerializeResolver()     /* dev8: an ooRexx defect, see GridResolver.cls (the driver's segfault) */
logFile=value("GRID_EVENTS",,"ENVIRONMENT")
grid=.Grid~new(logFile, provider, quiet)
/* dev13: the clock.  GRID_CLOCK=VIRTUAL: virtual time and a deterministic scheduler (threads mode only);
   GRID_INPUTS=file journals the inputs from outside; GRID_REPLAY=file applies a journal's inputs again */
ck=value("GRID_CLOCK",,"ENVIRONMENT")~strip~upper; if ck=="" then ck="REAL"
gate=(value("GRID_GATE",,"ENVIRONMENT")=="1")   /* dev14: run only as far as STEP commands say */
if gate & ck\=="VIRTUAL" then do; say "GRID_GATE=1 needs GRID_CLOCK=VIRTUAL"; exit 2; end
grid~useClock(ck, seed, value("GRID_INPUTS",,"ENVIRONMENT"), value("GRID_REPLAY",,"ENVIRONMENT"), gate)
grid~say("GRID", "", "scenario" filespec("N", scn)", crypto provider" provider)
svcs=.array~new
mis=.array~new; jobs=.array~new; ats=.array~new; afters=.array~new; expects=.array~new; nots=.array~new
ons=.array~new; logAt=1          /* dev30: ON HELD part command */
/* dev30: the outside world's services that take ONCE effects keep their ledgers here (GridOutside); every MI process
   inherits it.  A fresh folder for each run. */
od=value("GRID_WORK",,"ENVIRONMENT"); if od=="" then od=value("TMPDIR",,"ENVIRONMENT"); if od=="" then od="/tmp"
od=od"/grid-emu.outside."SysQueryProcess("PID")
call SysFileTree od"/*", "of.", "FO"; do i=1 to of.0; call SysFileDelete of.i; end
call SysMkDir od; call value "GRID_OUTSIDE", od, "ENVIRONMENT"
combine=""; timeout=300; stay=0
/* dev20: LABEL lines first, wherever they stand, so the table is in GRID_LABELS before any MI process starts */
s=.stream~new(scn); s~open("read")
do while s~lines>0
  parse value s~linein~strip with kw rest
  if kw~upper=="LABEL" then do; lb=.GridLabels~define(rest~word(1), rest~subword(2)); grid~say("GRID", "", "LABEL" lb "lawful in" .GridLabels~zones(lb)); end
end
s~close
call value "GRID_LABELS", .GridLabels~envText, "ENVIRONMENT"
/* dev31: a syntax error in the runner (a scenario naming a file that is not there, say) stops the grid and exits 2.
   Before, the error ended the main program but the grid's threads kept the process alive: a test run hung. */
signal on syntax name broken
s=.stream~new(scn); s~open("read")
do while s~lines>0
  line=s~linein~strip; if line=="" | line~left(1)=="#" then iterate
  parse var line kw rest; kw=kw~upper
  select
    when kw=="LABEL" then nop                               /* dev20: read above */
    when kw=="MODE" then do
      parse lower var rest md opt
      if md=="processes" then do
        mem=512; if wordpos("memory", opt)>0 then mem=word(opt, wordpos("memory", opt)+1)
        parse source . . me
        pdir=value("GRID_WORK",,"ENVIRONMENT"); if pdir=="" then pdir=value("TMPDIR",,"ENVIRONMENT"); if pdir=="" then pdir="/tmp"
        pdir=pdir"/grid-emu."date("S")time("S")random(1000,9999)
        call SysMkDir pdir
        if wordpos("tcp", opt)>0 then call value "GRID_QF_CARRIER", "tcp", "ENVIRONMENT"      /* dev22: MODE processes tcp */
        call value "XTP_ROUTE_FILE", pdir"/xtp.routes.tsv", "ENVIRONMENT"                   /* dev22: the run's one route file */
        grid~processMode(pdir, value("GRID_REXX",,"ENVIRONMENT"), filespec("L", me)"mi-process.rex", wordpos("noshell", opt)>0, mem)
      end
    end
    when kw=="MU" then do; parse var rest n loc .; grid~addMu(n, loc~lower); end
    when kw=="MI" then do
      parse var rest n mu opts
      /* dev50: "MI name MU runner=NAME": in process mode the MU starts this MI with the command in GRID_MI_RUNNER_NAME
         (a cREXX MI, say) in place of "rexx bin/mi-process.rex": the same arguments, environment and spawn */
      /* dev58: "carrier=C": this MI speaks carrier C (tcp or xtp-udp) to its MU, whatever the grid's carrier; its MU
         listens on C for it and forwards its traffic as for any MI (a NetRexx MI over TCP beside cREXX MIs over XTP) */
      do o over opts~space~makeArray(" ")
        parse var o ok "=" ov
        select
          when ok=="runner" & ov\=="" & gridUnitName(ov) then do
            if value("GRID_MI_RUNNER_"ov~upper,,"ENVIRONMENT")=="" then do; say "GRID SCENARIO FAIL: MI" n "names runner" ov", and GRID_MI_RUNNER_"ov~upper "holds no command"; exit 2; end
            grid~runnerOf(n, ov)
          end
          when ok=="carrier" then do
            ov=ov~lower
            if wordpos(ov, "tcp xtp-udp")=0 then do; say "GRID SCENARIO FAIL: MI" n": carrier="ov "is not tcp or xtp-udp"; exit 2; end
            if wordpos(.GridQf~carrier, "tcp xtp-udp")=0 then do; say "GRID SCENARIO FAIL: MI" n": a carrier per MI needs the grid's carrier to be tcp or xtp-udp, not" .GridQf~carrier; exit 2; end
            grid~carrierOf(n, ov)
          end
          otherwise do; say "GRID SCENARIO FAIL: MI" n": option" o "is not runner=NAME or carrier=tcp|xtp-udp"; exit 2; end
        end
      end
      mis~append(grid~addMi(n, mu))
    end
    when kw=="LINK" then do; parse var rest a z .; grid~link(a, z); end
    when kw=="CONTROL" then do; parse var rest mu port .; grid~serve(mu, port); end
    when kw=="STORAGE" then do; parse var rest mu .; ignore=grid~addStorage(mu); end
    when kw=="WITNESS" then do; parse var rest mu .; grid~witness(mu); end      /* dev16: a voting MU with no MI */
    when kw=="STAY" then do; stay=rest~word(1); end           /* dev17: the grid stays up at least this many seconds */
    when kw=="JOB" then do
      parse var rest id loc cf cn df label parts rows flags
      if \.GridLabels~known(label) then do; say "JOB" id": label" label "is not in the label table (LABEL name zones)"; exit 2; end
      j=.directory~new; j["noref"]=(wordpos("noref", flags~lower)>0); j["id"]=id; j["loc"]=loc~lower; j["label"]=label~upper; j["parts"]=parts; j["rows"]=rows
      j["client"]=""; j["grant"]=""; j["umi"]=0; j["umiDeadline"]=30000; j["umiWidth"]=1
      do w over flags~makeArray(" ")
        if w~lower=="umi" then j["umi"]=1                                   /* dev25: run it in each MI's µMI */
        if w~lower~left(4)=="umi=" then do; j["umi"]=1; j["umiDeadline"]=w~substr(5); end   /* umi=ms: deadline per message */
        if w~lower~left(9)=="umiwidth=" then do; j["umi"]=1; j["umiWidth"]=w~substr(10); end  /* dev27: waves of N steps */
        if w~lower~left(7)=="client=" then j["client"]=w~substr(8)
        if w~lower~left(6)=="grant=" then j["grant"]=w~substr(7)
        if w~lower~left(11)=="umiprovide=" then do; j["umi"]=1; j["umiProvide"]=gridProvisionText(here, w~substr(12)); end   /* dev32 */
      end
      j["src"]=readAll(here||cf); j["class"]=cn
      if df=="-" then j["data"]=""; else do; d=readAll(here||df); j["data"]=substr(d, pos("0a"x, d)+1); end
      if j["umiProvide"]\==.nil then do
        /* dev32: a job that needs injected libraries is never compiled here (ooRexx loads a package's libraries when it
           compiles it).  Its reference run is in a µMI of the runner's own, given the same provision. */
        rp=.UmiPool~new("REF."id, 1, od"/ref."id); rp~provide(.UmiProvision~fromText(j["umiProvide"]))
        j["refJob"]=.UmiJob~new(rp, j["src"], cn, j["data"], rows, "REF."id, j["umiDeadline"])
        j["durable"]=(j["refJob"]~kind=="DURABLE")
      end
      else do
        jcls=.Package~new(cn, j["src"]~makeArray("0a"x))~findClass(cn)
        j["durable"]=0; if jcls\==.nil then j["durable"]=gridDurableClass(jcls)   /* a missing class is the MI's JOB ERROR to report */
      end
      j["seen"]=.directory~new; j["by"]=.directory~new; j["final"]=.directory~new; j["n"]=""
      jobs~append(j)
    end
    when kw=="SERVICE" then do
      parse var rest id loc cf cn rf label flags
      if \.GridLabels~known(label) then do; say "SERVICE" id": label" label "is not in the label table (LABEL name zones)"; exit 2; end
      v=.directory~new; v["id"]=id~upper; v["loc"]=loc~lower; v["label"]=label~upper; v["class"]=cn; v["src"]=readAll(here||cf)
      v["client"]=""; v["grant"]=""; v["show"]=0
      do w over flags~makeArray(" ")
        if w~lower=="replies" then v["show"]=1          /* dev19: every reply in the log, so EXPECT can name it */
        if w~lower~left(7)=="client=" then v["client"]=w~substr(8)
        if w~lower~left(6)=="grant=" then v["grant"]=w~substr(7)
      end
      v["reqs"]=.array~new
      do l over readAll(here||rf)~makeArray("0a"x); l=l~strip; if l\=="" & l~left(1)\=="#" then v["reqs"]~append(l); end
      v["next"]=1; v["sentAt"]=0; v["placed"]=0; v["replies"]=.directory~new; v["digests"]=.directory~new
      v["world"]=.directory~new; v["outage"]=""
      svcs~append(v)
    end
    when kw=="AT" then do
      parse var rest p st0 cmd
      parse var st0 st ":" phase
      if st~left(1)=="?" then do; parse var st "?" lo "-" hi; st=random(lo, hi); end
      if pos(":", st0)=0 then do
        ats~append(.array~of(p, st, cmd))
        if st0~left(1)=="?" then grid~say("GRID", "", "AT" p "step" st":" cmd "(random; GRID_SEED="seed")")
      end
      else do
        if phase=="?" then phase=word("intent commit write ack1 stored done", random(1, 6))
        grid~trap(p, st, phase, cmd)
        grid~say("GRID", "", "AT" p "call" st "phase" phase":" cmd "(trap set; GRID_SEED="seed")")
      end
    end
    when kw=="AFTER" then do; parse var rest sec cmd; afters~append(.array~of(sec, cmd)); end
    when kw=="ON" then do         /* dev30: ON HELD part command: when an MI says the part is HELD; @live is that MI */
      parse var rest ev op cmd
      if ev~upper\=="HELD" then grid~say("GRID", "", "scenario: ON knows HELD only:" line)
      else ons~append(.array~of(op, cmd))
    end
    when kw=="OUTSIDE" then do    /* dev30: OUTSIDE target CHECK: that service answers whether a key exists */
      parse upper var rest . ocaps                /* dev31: CHECK, FENCE, both or neither */
      parse var rest ot .
      if wordpos("CHECK", ocaps)>0 then do; call lineout od"/"ot".check", "check"; call lineout od"/"ot".check"; end
      if wordpos("FENCE", ocaps)>0 then do; call lineout od"/"ot".fence", "fence"; call lineout od"/"ot".fence"; end
      grid~say("GRID", "", "OUTSIDE" ot "takes ONCE effects; answers CHECK:" (wordpos("CHECK", ocaps)>0)"; refuses an older epoch (FENCE):" (wordpos("FENCE", ocaps)>0))
    end
    when kw=="COMBINE" then combine=rest
    when kw=="EXPECT" then expects~append(rest)
    when kw=="EXPECT-NOT" then nots~append(rest)
    when kw=="TIMEOUT" then do; timeout=rest~word(1); if datatype(value("GRID_TIMEOUT",,"ENVIRONMENT"), "W") then timeout=value("GRID_TIMEOUT",,"ENVIRONMENT"); end
    otherwise grid~say("GRID", "", "scenario: unknown line" line)
  end
end
s~close
jobErrorExpected=0
do e over expects; if pos("JOB ERROR", e)>0 then jobErrorExpected=1; end
if \jobErrorExpected then nots~append("JOB ERROR")
defaultNot=nots~items*(\jobErrorExpected)
if value("GRID_CONTROL_DIR",,"ENVIRONMENT")\=="" then grid~controlDir(value("GRID_CONTROL_DIR",,"ENVIRONMENT"))   /* dev14 */
if grid~virtual then do          /* dev13: the runner is a participant too, enrolled first */
  call gridEnrol "runner"; grid~schedule; call gridEnter "runner"
end
grid~ticker
/* dev6: SIGTERM or SIGINT (HALT) stops the grid: every thread's loop ends and every MI process group is killed.
   Without this a halted runner kept its threads (and its MI processes) running; an ooRexx process lives while its
   threads do. */
signal on halt name halted
do mi over mis; mi~start; end
if grid~mode=="processes" then call gridPause "runner", 6; else call gridPause "runner", 1.5   /* the MIs come up and see each other */
do j over jobs
  client="SUB."j["id"]; mu=grid~muAt(j["loc"]); if j["client"]\=="" then mu=j["client"]
  grid~addClient(client, mu); grid~publish("JOB."j["id"], client)
  placer=""
  do pass=1 to 3 while placer==""
    do u over grid~mis
      if \grid~lawful(j["label"], u) | \grid~isUp(u) then iterate
      if pass=1 & grid~site(u)\==j["loc"] then iterate
      if pass=2 & grid~zone(u)\==grid~zoneOfSite(j["loc"]) then iterate
      placer=u; leave
    end
  end
  m=.directory~new; m["type"]="SUBMIT"; m["job"]=j["id"]; m["src"]=j["src"]; m["className"]=j["class"]
  m["data"]=j["data"]; m["label"]=j["label"]; m["parts"]=j["parts"]; m["rows"]=j["rows"]; m["loc"]=j["loc"]
  m["durable"]=j["durable"]
  m["grant"]=j["grant"]
  m["umi"]=j["umi"]; m["umiDeadline"]=j["umiDeadline"]; m["umiWidth"]=j["umiWidth"]
  if j["umiProvide"]\==.nil then m["umiProvide"]=j["umiProvide"]          /* dev32 */
  grid~say(client, grid~zoneOfSite(j["loc"]), "SUBMIT" j["class"] "over" j["data"]~makeArray("0a"x)~items "rows as" j["label"] "in" j["parts"] "parts, from" j["loc"]", to placer" placer)
  ignore=grid~send(client, placer, m)
end
do v over svcs                     /* dev9: each service's client, and the outside world it acts on, at one MU */
  cli="CLI."v["id"]; mu=grid~muAt(v["loc"]); if v["client"]\=="" then mu=v["client"]
  grid~addClient(cli, mu); grid~addClient("WORLD."v["id"], mu); ignore=grid~publish("JOB."v["id"], cli)
  placer=""
  do pass=1 to 3 while placer==""
    do u over grid~mis
      if \grid~lawful(v["label"], u) | \grid~isUp(u) then iterate
      if pass=1 & grid~site(u)\==v["loc"] then iterate
      if pass=2 & grid~zone(u)\==grid~zoneOfSite(v["loc"]) then iterate
      placer=u; leave
    end
  end
  m=.directory~new; m["type"]="SUBMIT"; m["job"]=v["id"]; m["src"]=v["src"]; m["className"]=v["class"]
  m["data"]=""; m["label"]=v["label"]; m["parts"]=1; m["rows"]=""; m["loc"]=v["loc"]; m["durable"]=0; m["service"]=1; m["grant"]=v["grant"]
  grid~say(cli, grid~zone(cli), "SUBMIT service" v["class"] "as" v["label"]", name SVC."v["id"]", from" v["loc"]", to placer" placer";" v["reqs"]~items "requests to follow")
  ignore=grid~send(cli, placer, m)
end
t0=gridNowT(); lastDiag=t0
do until done | gridNowT()-t0>timeout
  if grid~mode=="processes" & gridNowT()-lastDiag>=10 then do; lastDiag=gridNowT(); grid~say("GRID", "", grid~diag); end
  done=1
  do i=1 to afters~items
    if afters[i]==.nil then iterate
    if gridNowT()-t0>=afters[i][1] then do
      if afters[i][2]~word(1)~upper=="PROBE-CALL" then call probeCall grid, svcs, afters[i][2]
      else call act afters[i][2], ""
      afters[i]=.nil
    end
  end
  if ons~items>0 then do          /* dev30: ON HELD */
    nl=grid~log~linesFrom(logAt); logAt=nl[2]
    do l over nl[1]
      who=l~substr(14, 9)~strip; text=l~substr(28)     /* label(12) who(9) zone(3) text: Grid~event */
      do i=1 to ons~items
        if ons[i]==.nil then iterate
        if text~word(1)=="HELD" & text~word(2)==ons[i][1] then do
          grid~say("GRID", "", "ON HELD" ons[i][1] "said by" who": operator command" ons[i][2]~changestr("@live", who))
          call act ons[i][2], who; ons[i]=.nil
        end
      end
    end
  end
  do j over jobs
    do forever
      m=grid~recv("SUB."j["id"]); if m==.nil then leave
      if m["type"]=="PLACED" then do; j["n"]=m["parts"]; iterate; end
      key=m["part"]; st=m["seq"]
      if m~hasIndex("error") then do                       /* dev4: the job raised in an MI; the job is over */
        if j["failed"]\==.nil then iterate
        j["failed"]=m["error"]; j["failedPart"]=key
        if jobErrorExpected then grid~say("SUB."j["id"], "", "STOPPED" j["id"] "by JOB ERROR in" m["error"])
        else grid~say("SUB."j["id"], "", "FAIL" j["id"] "JOB ERROR in" m["error"])
        iterate
      end
      if \j["seen"]~hasIndex(key) then j["seen"][key]=.directory~new
      if j["seen"][key]~hasIndex(st) then do
        if j["seen"][key][st]\==m["acc"] then grid~say("SUB."j["id"], "", "FAIL" key "step" st "came twice with different results")
        else grid~say("SUB."j["id"], "", key "step" st "again from" m["from"] "epoch" m["epoch"]", same result, kept once")
        iterate
      end
      j["seen"][key][st]=m["acc"]; j["by"][key st]=m["from"]
      if m~hasIndex("first") then if datatype(m["first"], "W") then do k=m["first"] to st-1   /* dev27: a wave's steps */
        if \j["seen"][key]~hasIndex(k) then do; j["seen"][key][k]="(in the wave to" st")"; j["by"][key k]=m["from"]; end
      end
      if grid~killedAt>0 & grid~killedAt\==j["timedKill"] & j["lastBy"]\==.nil & j["lastBy"]\==m["from"] then do
        numeric digits 24                    /* each bulldozer: from KILL SITE to the next call committed elsewhere */
        j["timedKill"]=grid~killedAt; rt=(gridNowF()-grid~killedAt)/1000000
        if j["recovered"]==.nil then j["recovered"]=""
        j["recovered"]=j["recovered"] format(rt,,1)
        grid~say("SUB."j["id"], "", "RECOVERED" key "on" m["from"] "at call" st":" format(rt,,1) "s from KILL SITE to the next committed call, no operator")
        numeric digits 40
      end
      j["lastBy"]=m["from"]
      if m["done"] then j["final"][key]=m["acc"]
      do i=1 to ats~items
        if ats[i]==.nil then iterate
        if ats[i][1]==key & st>=ats[i][2] then do; call act ats[i][3], m["from"]; ats[i]=.nil; end
      end
    end
    if j["failed"]\==.nil then iterate
    if j["n"]=="" | j["final"]~items<j["n"] then done=0
  end
  do v over svcs                   /* dev9: one request at a time, in order, each again every 2 s until answered */
    cli="CLI."v["id"]
    do forever
      m=grid~recv(cli); if m==.nil then leave
      if m["type"]=="PLACED" then do; v["placed"]=1; iterate; end
      if m~hasIndex("error") then do
        if v["failed"]\==.nil then iterate
        v["failed"]=m["error"]
        if jobErrorExpected then grid~say(cli, "", "STOPPED" v["id"] "by JOB ERROR in" m["error"])
        else grid~say(cli, "", "FAIL" v["id"] "JOB ERROR in" m["error"])
        iterate
      end
      if m["type"]\=="REPLY" then iterate
      rid="r"v["next"]; if m["id"]\==rid then iterate          /* a late answer to an earlier request */
      now=gridNowF()
      v["replies"][rid]=m["reply"]; v["digests"][rid]=m["digest"]
      how=""; if m["dup"]==1 then how=" (from the journal)"
      if m["reply"]=="UNCERTAIN" | m["dup"]==1 | v["next"]//50=0 | v["show"]==1 then grid~say(cli, grid~zone(cli), "REPLY" v["id"] rid":" m["reply"]~left(40)~strip "from" m["from"] "epoch" m["epoch"]||how)
      if v["lastBy"]\==.nil & v["lastBy"]\==m["from"] then do
        gap=format((now-v["lastAt"])/1000000,,1); v["outage"]=v["outage"] gap
        grid~say(cli, grid~zone(cli), "RECOVERED" v["id"] "on" m["from"] "at request" rid": the client waited" gap "s, no operator")
      end
      v["lastBy"]=m["from"]; v["lastAt"]=now
      v["next"]+=1; v["sentAt"]=0
    end
    call drainWorld grid, v
    if v["failed"]\==.nil then iterate
    if v["next"]<=v["reqs"]~items then do
      done=0
      if v["placed"] & gridNowT()-v["sentAt"]>=2 then do
        q=.directory~new; q["type"]="REQ"; q["part"]=v["id"]".P1"; q["id"]="r"v["next"]; q["payload"]=v["reqs"][v["next"]]; q["label"]=v["label"]
        ignore=grid~send(cli, "SVC."v["id"], q); v["sentAt"]=gridNowT()
      end
    end
  end
  if gridNowT()-t0<stay then done=0          /* dev17: STAY: an attached client is still at work */
  if svcs~items>0 then call gridPause "runner", 0.01; else call gridPause "runner", 0.1
end
/* dev4: a failed part's backup is told FAILED; give it up to 3 seconds to stand down before the grid stops */
waitFor=.array~new
do j over jobs; if j["failed"]\==.nil then waitFor~append("FAILED" j["failedPart"] "on"); end
do 30 while waitFor~items>0
  lines=grid~log~lines
  do i=waitFor~items to 1 by -1
    do l over lines; if pos(waitFor[i], l)>0 then do; waitFor~delete(i); leave; end; end
  end
  if waitFor~items>0 then call gridPause "runner", 0.1
end
/* results: each job against an unsplit, undisturbed run of the same class over the same data */
fails=0
do j over jobs
  if j["failed"]\==.nil then do; if \jobErrorExpected then fails+=1; iterate; end   /* no reference run of a job that raised */
  if j["durable"] then do; fails+=bulldozerCheck(grid, j); iterate; end
  if j["refJob"]\==.nil then job=j["refJob"]          /* dev32: the reference in the runner's own provisioned µMI */
  else do; cls=.Package~new(j["class"], j["src"]~makeArray("0a"x))~findClass(j["class"]); job=cls~new(j["data"], j["rows"]); end
  ref=job~zero; total=job~zero
  do k=1 to job~steps; ref=job~add(ref, job~compute(k)); end
  do key over j["final"]~allIndexes; total=job~add(total, j["final"][key]); end
  do key over j["seen"]~allIndexes~sort
    who=""; last=0; do st over j["seen"][key]~allIndexes; last=max(last, st); end
    do st=1 to last
      if \j["seen"][key]~hasIndex(st) then do; grid~say("GRID", "", "FAIL" key "step" st "missing"); total="missing"; iterate; end
      if wordpos(j["by"][key st], who)=0 then who=who j["by"][key st]
    end
    grid~say("GRID", "", key "steps 1-"last "each committed once, run by" who~strip)
  end
  if j["n"]=="" | j["final"]~items<j["n"] then do; grid~say("GRID", "", "FAIL" j["id"] "did not finish"); fails+=1; iterate; end
  if j["noref"] then do; grid~say("GRID", "", "RESULT" j["id"] job~report(total)); j["total"]=total; j["job"]=job; iterate; end
  if total==ref then grid~say("GRID", "", "PASS" j["id"] j["label"] job~report(total) "= the unsplit, undisturbed run")
  else do; grid~say("GRID", "", "FAIL" j["id"] "got" total "expected" ref); fails+=1; end
  j["total"]=total; j["job"]=job
end
do v over svcs
  if v["failed"]\==.nil then do; if \jobErrorExpected then fails+=1; iterate; end
  fails+=serviceCheck(grid, v)
end
if combine\=="" & fails=0 then do
  parse var combine cname ja jb rate cloc .
  if cloc=="" then cloc="uk-london"
  a=.nil; b=.nil; do j over jobs; if j["id"]==ja then a=j; if j["id"]==jb then b=j; end
  if \a~hasIndex("total") | \b~hasIndex("total") then grid~say("GRID", "", "COMBINE skipped: a job has no total")
  else
  /* sums derived from two labels are lawful only where both are (dev20: GridLabels~combine): combined there, and the
     result keeps that label; UK-RESIDENT with anything stays in the UK; FVEY with EU-RESIDENT has nowhere to go */
  lab=.GridLabels~combine(a["label"], b["label"])
  if lab==.nil then
    grid~say("GRID", grid~zoneOfSite(cloc), "REFUSED COMBINE at" cloc": no zone is lawful for both" a["label"] "and" b["label"])
  else if \.GridLabels~lawful(lab, grid~zoneOfSite(cloc)) then do
    if lab=="UK-RESIDENT" then grid~say("GRID", grid~zoneOfSite(cloc), "REFUSED COMBINE at" cloc": sums derived from UK-RESIDENT rows stay in the UK")
    else grid~say("GRID", grid~zoneOfSite(cloc), "REFUSED COMBINE at" cloc": sums derived from" lab "rows stay in" .GridLabels~zones(lab))
  end
  else do
    parse value b["total"] with n sx sy sxy sxx syy
    all=a["job"]~add(a["total"], n sx sy*rate sxy*rate sxx syy*rate*rate)
    grid~say("GRID", grid~zoneOfSite(cloc), "COMBINED" ja "+" jb "at" cloc "("cname", rate" rate"), result" lab":" a["job"]~report(all))
  end
end
/* audit: every labelled item each MI was ever given, against its zone.  dev20: every label, by the label table */
bad=0; ukbad=0; byLabel=.directory~new
do u over grid~mis
  h=grid~held(u); list=""
  do p over h~allIndexes~sort
    list=list p"="h[p]
    if \grid~lawful(h[p], u) then do
      bad+=1; if h[p]=="UK-RESIDENT" then ukbad+=1
      if \byLabel~hasIndex(h[p]) then byLabel[h[p]]=0; byLabel[h[p]]+=1
    end
  end
  grid~say("GRID", "", "AUDIT" u "("grid~site(u)", zone" grid~zone(u)") was given:" list~strip)
end
grid~say("GRID", "", "AUDIT UK-RESIDENT items on non-UK MIs:" ukbad"; residency refusals at the hub:" grid~refused)
bl=""; do lb over byLabel~allIndexes~sort; bl=bl lb"="byLabel[lb]; end
grid~say("GRID", "", "AUDIT labelled items on MIs outside their label's zones:" bad||bl)
if bad>0 then do; grid~say("GRID", "", "FAIL residency:" bad "labelled item(s) on MIs outside their label's zones"); fails+=1; end
/* dev11: what every relay MU passed on, by label; a UK-RESIDENT frame through a non-UK MU is a failure */
rl=grid~relayed; rbad=0; rtxt=""
do mu over rl~allIndexes~sort
  do lb over rl[mu]~allIndexes~sort
    rtxt=rtxt mu"="rl[mu][lb]"("lb")"
    if \grid~muAudit(lb, mu) then rbad+=rl[mu][lb]          /* dev20: muAudit, not the routing check */
  end
end
if rtxt\=="" then grid~say("GRID", "", "AUDIT RELAYS:" rtxt~strip"; frames through an MU unlawful for their label:" rbad)
if rbad>0 then do; grid~say("GRID", "", "FAIL relay residency:" rbad "frame(s) passed through an MU unlawful for their label"); fails+=1; end
/* dev21: every MI that came up declared its platform (slot contract 1); one that did not would have served unregistered */
dc=grid~declared; und=""; plats=.directory~new; rf=grid~platformRefused; rft=""; nrf=0
do u over grid~mis
  if rf~hasIndex(u) then do; nrf+=1; rft=rft u"("rf[u]")"; iterate; end
  if dc~hasIndex(u) then do; k=dc[u]["platform"] dc[u]["platform_version"]; if \plats~hasIndex(k) then plats[k]=0; plats[k]+=1; end
  else if grid~everUp(u) then und=und u
end
pt=""; do k over plats~allIndexes~sort; pt=pt"; "k" x"plats[k]; end
grid~say("GRID", "", "AUDIT PLATFORMS: MIs declared "dc~items||pt"; refused:" space(nrf rft)"; MIs up without a declaration:" strip(und~words und))
if und~words>0 then do; grid~say("GRID", "", "FAIL platform: MI(s) up without declaring a platform:" und~strip); fails+=1; end
/* dev26 (REQ-00011425): messages the genuine grid's sender would refuse (over MAX_FRAME_BYTES), which the emulator
   carried in pieces or, with GRID_QF_STRICT=1, refused as the genuine grid does */
tb=0; tp=0; tr=0; tmax=0
do l over grid~log~lines
  if pos("QF TOO BIG", l)=0 then iterate
  tb+=1; if pos("in pieces", l)=0 & pos("pieces (GRID", l)=0 then tr+=1; else tp+=1
  parse var l . "message of" nb "encoded bytes" .; if datatype(nb, "W") then tmax=max(tmax, nb)
end
oa=.GridOutside~audit           /* dev30 */
if oa["effects"]>0 then grid~say("GRID", "", "AUDIT OUTSIDE: ONCE effects received:" oa["effects"]"; received twice:" oa["twice"] oa["keys"])
if .GridQf~whole then grid~say("GRID", "", "AUDIT CARRIER:" .GridQf~service "(ChatGPT): every message sent whole; refused as too big:" tb)
if .GridQf~carrier=="xtp-udp" then grid~say("GRID", "", "AUDIT CARRIER: messages the genuine grid's sender refuses (XTP_FRAME_TOO_LARGE):" tb"; sent here in pieces:" tp"; refused here:" tr"; largest:" tmax "encoded bytes")
/* dev15: a commit at an epoch older than one already committed for the same part is split brain */
grid~say("GRID", "", "AUDIT SPLIT: commits at an epoch older than one already committed:" grid~splitCount)
if grid~splitCount>0 then do; grid~say("GRID", "", "FAIL split brain:" grid~splitCount "stale commit(s)"); fails+=1; end
grid~stop
call gridPause "runner", 1
/* expectations over the whole log */
lines=grid~log~lines; ok=1
do e over expects
  hit=0; do l over lines; if pos(e, l)>0 then do; hit=1; leave; end; end
  if hit then say "EXPECT ok      " e; else do; say "EXPECT FAILED  " e; ok=0; end
end
do i=1 to nots~items
  e=nots[i]; hit=""; do l over lines; if pos(e, l)>0 then do; hit=l; leave; end; end
  tag=""; if i=defaultNot then tag=" (default)"
  if hit=="" then say "EXPECT-NOT ok  " e||tag; else do; say "EXPECT-NOT FAILED" e||tag "->" hit; ok=0; end
end
if grid~virtual then do
  say "GRID VIRTUAL TIME: run ended at" gridLabel() "after" grid~dispatches "dispatches; log digest" grid~log~chain~left(16)
  if value("GRID_REPLAY",,"ENVIRONMENT")\=="" then do
    parse value .local["GRID.SCHED"]~replayReport with okN allN firstBad .
    if firstBad=="" then say "GRID REPLAY:" okN "of" allN "checkpoints matched the journal"
    else do; say "GRID REPLAY DIVERGED: first at dispatch" firstBad"; matched" okN "of" allN; ok=0; end
  end
end
if ok & fails=0 then .local["GRID.VERDICT"]="GRID SCENARIO PASS"; else .local["GRID.VERDICT"]="GRID SCENARIO FAIL"
call gridLeave "runner"
if ok & fails=0 then do; say "GRID SCENARIO PASS"; exit 0; end
if grid~mode=="processes" then do f over grid~miLogs   /* what the MI processes wrote outside the grid log */
  s2=.stream~new(f); if s2~open("read")\=="READY:" then iterate
  ls=s2~arrayin; s2~close
  do i=max(1, ls~items-8) to ls~items; say "MI LOG" filespec("N", f)":" ls[i]~left(160); end
end
say "GRID SCENARIO FAIL"; exit 1

broken:
  say "GRID RUNNER ERROR" condition("O")~code":" condition("O")~message "(line" sigl")"
  if condition("O")~additional~isA(.array) then do a over condition("O")~additional; say "GRID RUNNER ERROR   " a; end
  signal off halt
  grid~stop
  exit 2

halted:
  say "GRID HALTED: stopping every thread and MI process"
  grid~stop
  call gridLeave "runner"
  exit 3

act: procedure expose grid afters t0
  use arg cmd, live
  cmd=cmd~changestr("@live", live)
  if live\=="" then cmd=cmd~changestr("@site", grid~site(live))
  parse upper var cmd verb a sec .
  /* dev14: FREEZE mi s thaws itself in the Grid (dueRevivals), wherever the command came from */
  ans=grid~command("scenario", cmd)
  if ans~left(3)=="ERR" then grid~say("GRID", "", "scenario command" cmd "->" ans)
  return
/* dev6, the bulldozer acceptance: the job run once more, uninterrupted, outside the grid, records every file it means
   to create; the Storage Fabric nodes still standing are read back from disk.  Exactly those files, each with the
   right SHA-256, each at two lawful sites; nothing else. */
bulldozerCheck: procedure
  use arg grid, j
  numeric digits 24              /* dev8: the admission audit compares gridNowF() values */
  if j["n"]=="" | j["final"]~items<j["n"] then do; grid~say("GRID", "", "FAIL" j["id"] "did not finish"); return 1; end
  cat=grid~catalogue
  do 60 while cat~unsatisfied>0; call gridPause "runner", 0.5; end         /* replica repair after the bulldozer */
  cls=.Package~new(j["class"], j["src"]~makeArray("0a"x))~findClass(j["class"])
  rec=.GridRecorder~new; cls~new(j["data"], j["rows"])~run(rec); want=rec~names
  have=.directory~new; sitesOf=.directory~new
  do sn over grid~storageNodes
    if \grid~isAlive(sn) then iterate
    c=grid~storageNode(sn)~contents
    do o over c~allIndexes
      if have~hasIndex(o) then do; if have[o]\==c[o] then have[o]="MIXED"; end; else have[o]=c[o]
      if \sitesOf~hasIndex(o) then sitesOf[o]=""
      if \grid~lawful(j["label"], sn) then sitesOf[o]=sitesOf[o] "UNLAWFUL:"grid~site(sn); else sitesOf[o]=sitesOf[o] grid~site(sn)
    end
  end
  missing=0; wrong=0; thin=0; unlawful=0; extra=0
  do o over want~allIndexes
    if \have~hasIndex(o) then do; missing+=1; iterate; end
    if have[o]\==want[o] then wrong+=1
    if words(sitesOf[o])<2 then thin+=1
    if pos("UNLAWFUL:", sitesOf[o])>0 then unlawful+=1
  end
  do o over have~allIndexes; if \want~hasIndex(o) then extra+=1; end
  /* dev8 (REQ-00009569): every admission counted two incarnations that stood at that moment.  The end-of-run disk
     check cannot show that interim ACKs had two sites; this does. */
  bad=0; admits=0
  do ln over grid~log~lines
    if pos("ADMITTED" j["id"]".", ln)=0 then iterate
    admits+=1
    parse var ln . "ADMITTED" . "call" . "at" keys "t=" at .
    do k over keys~makeArray(" ")
      d=grid~destroyedAt(k)
      if d\=0 & d<at then do; bad+=1; grid~say("GRID", "", "FAIL admission counted" k", destroyed before it:" ln); end
    end
  end
  grid~say("GRID", "", "ADMISSIONS" j["id"]":" admits "checked; counting a destroyed incarnation:" bad)
  if bad>0 then return 1
  grid~say("GRID", "", "STORAGE" j["id"]": want" want~items "files; standing nodes hold" have~items"; missing" missing", wrong" wrong", at fewer than 2 sites" thin", on unlawful sites" unlawful", extra" extra)
  if missing+wrong+thin+unlawful+extra>0 then do; grid~say("GRID", "", "FAIL" j["id"] "bulldozer acceptance"); return 1; end
  rt=""; if j["recovered"]\==.nil then rt="; recovery" j["recovered"]~strip~changestr(" ", " s,") "s"
  grid~say("GRID", "", "PASS" j["id"] j["label"] "bulldozer:" want~items "files, each exactly once and correct, each at 2 sites"rt)
  return 0
/* dev9, a service's acceptance.  The same requests are put, in order, to a fresh instance of the class outside the
   grid.  Every reply, and the state after every reply, must equal that reference; a request the grid answered
   UNCERTAIN is left out of the reference (neither its reply nor its state change is in the service).  The outside
   world must have seen every effect of an answered request exactly once, and no effect twice. */
serviceCheck: procedure
  use arg grid, v
  id=v["id"]; n=v["reqs"]~items
  if v["next"]<=n then do; grid~say("GRID", "", "FAIL" id "service: answered" v["next"]-1 "of" n "requests"); return 1; end
  call gridPause "runner", 1.5
  call drainWorld grid, v
  ref=.Package~new(v["class"], v["src"]~makeArray("0a"x))~findClass(v["class"])~new("", "")
  wrong=0; wrongState=0; unc=0; missing=0; twice=0; want=.directory~new
  store=.directory~new; ptr=.directory~new; lastBy=.directory~new   /* dev10: the reference's own object store */
  do k=1 to n
    rid="r"k; got=v["replies"][rid]
    if got=="UNCERTAIN" then do; unc+=1; iterate; end
    w=.GridWorld~new(ref~effects(v["reqs"][k])~string~upper=="EXTERNAL", rid, store)
    if ref~handle(v["reqs"][k], w)~string\==got then wrong+=1
    do x over w~writes; store[x[1]]=x[2]; ptr[x[1]]="- ".CryptoHash~hashString(x[2], "SHA256")~lower; lastBy[x[1]]=k; end
    if gridServiceDigest(ref~state~string, ptr)\==v["digests"][rid] then wrongState+=1
    do e over w~sent; want[e[1]]=e[2]; end
  end
  /* dev10: each object the reference ends with is on the disks of two standing lawful storage nodes, right digest;
     every admission counted two incarnations that stood at the time */
  objBad=0; admits=0; stale=0
  if store~items>0 then do
    call gridPause "runner", 0.5
    cat=grid~catalogue; do 60 while cat~unsatisfied>0; call gridPause "runner", 0.5; end
    disk=.directory~new
    do sn over grid~storageNodes
      if \grid~isAlive(sn) then iterate
      c=grid~storageNode(sn)~contents
      do o over c~allIndexes
        if \disk~hasIndex(o) then disk[o]=.directory~new
        if grid~lawful(v["label"], sn) then disk[o][grid~site(sn)]=c[o]; else disk[o]["UNLAWFUL"]=c[o]
      end
    end
    do nm over store~allIndexes
      dg=ptr[nm]~word(2); best=""
      do o over disk~allIndexes                 /* the newest object for that name from an answered request */
        parse var o pre "@" rq "." .
        if pre\=="SVC."id"/"nm then iterate
        kk=rq~substr(2); if v["replies"]["r"kk]=="UNCERTAIN" | kk>n then iterate
        if best=="" then best=o; else do; parse var best . "@r" bk "." .; if kk>bk then best=o; end
      end
      if best=="" then do; objBad+=1; grid~say("GRID", "", "FAIL" id "object" nm": on no standing disk"); iterate; end
      sitesOk=0; do st over disk[best]~allIndexes; if st\=="UNLAWFUL" & disk[best][st]==dg then sitesOk+=1; end
      if sitesOk<2 | disk[best]~hasIndex("UNLAWFUL") then do; objBad+=1; grid~say("GRID", "", "FAIL" id "object" nm best": at" sitesOk "lawful sites with the right digest"); end
    end
    do ln over grid~log~lines
      if pos("ADMITTED" id".", ln)=0 then iterate
      admits+=1
      parse var ln . "ADMITTED" . "call" . "at" keys "t=" at .
      do kk over keys~makeArray(" "); d=grid~destroyedAt(kk); if d\=0 & d<at then stale+=1; end
    end
    grid~say("GRID", "", "SERVICE OBJECTS" id":" store~items "objects, each at 2 lawful sites with the right digest:" store~items-objBad"; admissions" admits", counting a destroyed incarnation:" stale)
  end
  do key over want~allIndexes
    c=v["world"][key]
    if c==.nil then missing+=1
    else if v["text"][key]\==want[key] then wrong+=1
  end
  do key over v["world"]~allIndexes
    if v["world"][key]>1 then do; twice+=1; grid~say("GRID", "", "FAIL" id "external effect" key "happened" v["world"][key] "times"); end
  end
  grid~say("GRID", "", "SERVICE" id":" n "requests; replies wrong" wrong", state after a reply wrong" wrongState", UNCERTAIN" unc", external effects" v["world"]~items "seen, missing" missing", done twice" twice)
  if wrong+wrongState+missing+twice+objBad+stale>0 then do; grid~say("GRID", "", "FAIL" id "service acceptance"); return 1; end
  out=""; if v["outage"]\=="" then out="; the client waited" v["outage"]~strip~changestr(" ", " s,") "s"
  grid~say("GRID", "", "PASS" id v["label"] "service:" n "requests answered in order, each reply and the state after it equal to the reference;" unc "UNCERTAIN, not repeated; no external effect twice"out)
  return 0
drainWorld: procedure
  use arg grid, v
  if \v~hasIndex("text") then v["text"]=.directory~new
  do forever
    m=grid~recv("WORLD."v["id"]); if m==.nil then leave
    if m["type"]\=="EFFECT" then iterate
    k=m["key"]; if v["world"]~hasIndex(k) then v["world"][k]+=1; else v["world"][k]=1
    v["text"][k]=m["text"]
    a=.directory~new; a["type"]="EFFACK"; a["part"]=m["part"]; a["id"]=m["id"]; a["key"]=k; a["label"]=v["label"]
    ignore=grid~send("WORLD."v["id"], m["from"], a)      /* the far end confirms: it has acted */
  end
  return
/* dev9: one request to a service from a client at a named MU (a caller outside the zone is refused at the hub) */
probeCall: procedure
  use arg grid, svcs, cmd
  parse var cmd . id mu .
  id=id~upper; label="ANY"; do v over svcs; if v["id"]==id then label=v["label"]; end
  cli="PROBE."mu~upper; grid~addClient(cli, mu)
  q=.directory~new; q["type"]="REQ"; q["part"]=id".P1"; q["id"]="probe1"; q["payload"]="balance probe"; q["label"]=label
  if grid~send(cli, "SVC."id, q) then grid~say(cli, grid~zone(cli), "PROBE-CALL" id "from" mu": sent")
  return
readAll: procedure
  use arg f
  s=.stream~new(f); if s~open("read")\=="READY:" then raise syntax 93.900 array("cannot read" f)
  t=s~charin(1, s~chars); s~close
  return t
/* dev32: a provision file beside the scenario (JOB ... umiprovide=FILE), its paths made absolute:
     lib <name> <path> <sha256>   input <name> <path>   work <name> <capacity>   output <name> <capacity> */
gridProvisionText: procedure
  use arg here, f
  out=.mutablebuffer~new
  do l over readAll(here||f)~makeArray("0a"x)
    parse var l w a b c .
    if w=="" | w~left(1)=="#" then iterate
    if (w=="lib" | w=="input") & b~left(1)\=="/" then b=here||b
    out~append(w a b c~strip||"0a"x)
  end
  return out~string
::requires "GridEmulator.cls"
