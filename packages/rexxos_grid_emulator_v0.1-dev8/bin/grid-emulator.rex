/* grid-emulator.rex SCENARIO [--quiet] -- run a scenario on the grid emulator; exit 0 when every expectation holds.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 9-10 Dec 2026.  rexxos_grid_emulator v0.1-dev6.
   dev4 job errors (Cornerman chat): a job that raises is a JOB ERROR, not a dead MI.  "JOB ERROR" is an implicit
   EXPECT-NOT unless the scenario EXPECTs it; then a job stopped by its error is reported STOPPED and not counted.

   Scenario lines (# starts a comment; words are blank-separated):
     MU name location              an MU emulator; location like uk-london (zone = the first two letters)
     MI name mu                    an MI emulator in that MU
     LINK mu-a mu-b                an upstream link between two MUs
     CONTROL mu port               the MU's control socket on 127.0.0.1:port (rexx gridctl.rex port STATUS)
     STORAGE mu                    dev6: the Storage Fabric node of the MU's site
     JOB id location classfile class datafile label parts rows [noref] [client=MU] [grant=A.cls,B.cls]
                                   submit from that location: label ANY or UK-RESIDENT; datafile - for none.
                                   client=MU: the submitter waits at that MU instead (so a bulldozer at the
                                   job's site does not take the observer with it).  dev6: a class with a run
                                   method is a durable job: run(sf) gets the Storage Fabric; rows is passed to init
                                   grant=: the packages the job requires that may run outside the MI security
                                   manager; with a list, any other required package refuses the job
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
grid~say("GRID", "", "scenario" filespec("N", scn)", crypto provider" provider)
mis=.array~new; jobs=.array~new; ats=.array~new; afters=.array~new; expects=.array~new; nots=.array~new
combine=""; timeout=300
s=.stream~new(scn); s~open("read")
do while s~lines>0
  line=s~linein~strip; if line=="" | line~left(1)=="#" then iterate
  parse var line kw rest; kw=kw~upper
  select
    when kw=="MODE" then do
      parse lower var rest md opt
      if md=="processes" then do
        mem=512; if wordpos("memory", opt)>0 then mem=word(opt, wordpos("memory", opt)+1)
        parse source . . me
        pdir=value("GRID_WORK",,"ENVIRONMENT"); if pdir=="" then pdir=value("TMPDIR",,"ENVIRONMENT"); if pdir=="" then pdir="/tmp"
        pdir=pdir"/grid-emu."date("S")time("S")random(1000,9999)
        call SysMkDir pdir
        grid~processMode(pdir, value("GRID_REXX",,"ENVIRONMENT"), filespec("L", me)"mi-process.rex", wordpos("noshell", opt)>0, mem)
      end
    end
    when kw=="MU" then do; parse var rest n loc .; grid~addMu(n, loc~lower); end
    when kw=="MI" then do; parse var rest n mu .; mis~append(grid~addMi(n, mu)); end
    when kw=="LINK" then do; parse var rest a z .; grid~link(a, z); end
    when kw=="CONTROL" then do; parse var rest mu port .; grid~serve(mu, port); end
    when kw=="STORAGE" then do; parse var rest mu .; ignore=grid~addStorage(mu); end
    when kw=="JOB" then do
      parse var rest id loc cf cn df label parts rows flags
      j=.directory~new; j["noref"]=(wordpos("noref", flags~lower)>0); j["id"]=id; j["loc"]=loc~lower; j["label"]=label~upper; j["parts"]=parts; j["rows"]=rows
      j["client"]=""; j["grant"]=""
      do w over flags~makeArray(" ")
        if w~lower~left(7)=="client=" then j["client"]=w~substr(8)
        if w~lower~left(6)=="grant=" then j["grant"]=w~substr(7)
      end
      j["src"]=readAll(here||cf); j["class"]=cn
      if df=="-" then j["data"]=""; else do; d=readAll(here||df); j["data"]=substr(d, pos("0a"x, d)+1); end
      jcls=.Package~new(cn, j["src"]~makeArray("0a"x))~findClass(cn)
      j["durable"]=0; if jcls\==.nil then j["durable"]=gridDurableClass(jcls)   /* a missing class is the MI's JOB ERROR to report */
      j["seen"]=.directory~new; j["by"]=.directory~new; j["final"]=.directory~new; j["n"]=""
      jobs~append(j)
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
    when kw=="COMBINE" then combine=rest
    when kw=="EXPECT" then expects~append(rest)
    when kw=="EXPECT-NOT" then nots~append(rest)
    when kw=="TIMEOUT" then timeout=rest~word(1)
    otherwise grid~say("GRID", "", "scenario: unknown line" line)
  end
end
s~close
jobErrorExpected=0
do e over expects; if pos("JOB ERROR", e)>0 then jobErrorExpected=1; end
if \jobErrorExpected then nots~append("JOB ERROR")
defaultNot=nots~items*(\jobErrorExpected)
grid~ticker
/* dev6: SIGTERM or SIGINT (HALT) stops the grid: every thread's loop ends and every MI process group is killed.
   Without this a halted runner kept its threads (and its MI processes) running; an ooRexx process lives while its
   threads do. */
signal on halt name halted
do mi over mis; mi~start; end
if grid~mode=="processes" then call SysSleep 6; else call SysSleep 1.5   /* the MIs come up and see each other */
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
  grid~say(client, grid~zoneOfSite(j["loc"]), "SUBMIT" j["class"] "over" j["data"]~makeArray("0a"x)~items "rows as" j["label"] "in" j["parts"] "parts, from" j["loc"]", to placer" placer)
  ignore=grid~send(client, placer, m)
end
t0=time("T"); lastDiag=t0
do until done | time("T")-t0>timeout
  if grid~mode=="processes" & time("T")-lastDiag>=10 then do; lastDiag=time("T"); grid~say("GRID", "", grid~diag); end
  done=1
  do i=1 to afters~items
    if afters[i]==.nil then iterate
    if time("T")-t0>=afters[i][1] then do; call act afters[i][2], ""; afters[i]=.nil; end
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
      if grid~killedAt>0 & grid~killedAt\==j["timedKill"] & j["lastBy"]\==.nil & j["lastBy"]\==m["from"] then do
        numeric digits 24                    /* each bulldozer: from KILL SITE to the next call committed elsewhere */
        j["timedKill"]=grid~killedAt; rt=(time("F")-grid~killedAt)/1000000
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
  call SysSleep 0.1
end
/* dev4: a failed part's backup is told FAILED; give it up to 3 seconds to stand down before the grid stops */
waitFor=.array~new
do j over jobs; if j["failed"]\==.nil then waitFor~append("FAILED" j["failedPart"] "on"); end
do 30 while waitFor~items>0
  lines=grid~log~lines
  do i=waitFor~items to 1 by -1
    do l over lines; if pos(waitFor[i], l)>0 then do; waitFor~delete(i); leave; end; end
  end
  if waitFor~items>0 then call SysSleep 0.1
end
/* results: each job against an unsplit, undisturbed run of the same class over the same data */
fails=0
do j over jobs
  if j["failed"]\==.nil then do; if \jobErrorExpected then fails+=1; iterate; end   /* no reference run of a job that raised */
  if j["durable"] then do; fails+=bulldozerCheck(grid, j); iterate; end
  cls=.Package~new(j["class"], j["src"]~makeArray("0a"x))~findClass(j["class"])
  job=cls~new(j["data"], j["rows"]); ref=job~zero; total=job~zero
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
if combine\=="" & fails=0 then do
  parse var combine cname ja jb rate cloc .
  if cloc=="" then cloc="uk-london"
  a=.nil; b=.nil; do j over jobs; if j["id"]==ja then a=j; if j["id"]==jb then b=j; end
  if \a~hasIndex("total") | \b~hasIndex("total") then grid~say("GRID", "", "COMBINE skipped: a job has no total")
  else
  /* sums derived from UK-RESIDENT rows stay UK-RESIDENT: they are combined in the UK and the result stays there */
  if (a["label"]=="UK-RESIDENT" | b["label"]=="UK-RESIDENT") & grid~zoneOfSite(cloc)\=="UK" then
    grid~say("GRID", grid~zoneOfSite(cloc), "REFUSED COMBINE at" cloc": sums derived from UK-RESIDENT rows stay in the UK")
  else do
    parse value b["total"] with n sx sy sxy sxx syy
    all=a["job"]~add(a["total"], n sx sy*rate sxy*rate sxx syy*rate*rate)
    lab="ANY"; if a["label"]=="UK-RESIDENT" | b["label"]=="UK-RESIDENT" then lab="UK-RESIDENT"
    grid~say("GRID", grid~zoneOfSite(cloc), "COMBINED" ja "+" jb "at" cloc "("cname", rate" rate"), result" lab":" a["job"]~report(all))
  end
end
/* audit: every labelled item each MI was ever given, against its zone */
bad=0
do u over grid~mis
  h=grid~held(u); list=""
  do p over h~allIndexes~sort
    list=list p"="h[p]
    if \grid~lawful(h[p], u) then bad+=1
  end
  grid~say("GRID", "", "AUDIT" u "("grid~site(u)", zone" grid~zone(u)") was given:" list~strip)
end
grid~say("GRID", "", "AUDIT UK-RESIDENT items on non-UK MIs:" bad"; residency refusals at the hub:" grid~refused)
grid~stop
call SysSleep 1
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
if ok & fails=0 then do; say "GRID SCENARIO PASS"; exit 0; end
if grid~mode=="processes" then do f over grid~miLogs   /* what the MI processes wrote outside the grid log */
  s2=.stream~new(f); if s2~open("read")\=="READY:" then iterate
  ls=s2~arrayin; s2~close
  do i=max(1, ls~items-8) to ls~items; say "MI LOG" filespec("N", f)":" ls[i]~left(160); end
end
say "GRID SCENARIO FAIL"; exit 1

halted:
  say "GRID HALTED: stopping every thread and MI process"
  grid~stop
  exit 3

act: procedure expose grid afters t0
  use arg cmd, live
  cmd=cmd~changestr("@live", live)
  if live\=="" then cmd=cmd~changestr("@site", grid~site(live))
  parse upper var cmd verb a sec .
  if verb=="FREEZE" & datatype(sec, "W") then afters~append(.array~of(time("T")-t0+sec, "THAW" a))
  ans=grid~command("scenario", cmd)
  if ans~left(3)=="ERR" then grid~say("GRID", "", "scenario command" cmd "->" ans)
  return
/* dev6, the bulldozer acceptance: the job run once more, uninterrupted, outside the grid, records every file it means
   to create; the Storage Fabric nodes still standing are read back from disk.  Exactly those files, each with the
   right SHA-256, each at two lawful sites; nothing else. */
bulldozerCheck: procedure
  use arg grid, j
  numeric digits 24              /* dev8: the admission audit compares time("F") values */
  if j["n"]=="" | j["final"]~items<j["n"] then do; grid~say("GRID", "", "FAIL" j["id"] "did not finish"); return 1; end
  cat=grid~catalogue
  do 60 while cat~unsatisfied>0; call SysSleep 0.5; end         /* replica repair after the bulldozer */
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
readAll: procedure
  use arg f
  s=.stream~new(f); if s~open("read")\=="READY:" then raise syntax 93.900 array("cannot read" f)
  t=s~charin(1, s~chars); s~close
  return t
::requires "GridEmulator.cls"
