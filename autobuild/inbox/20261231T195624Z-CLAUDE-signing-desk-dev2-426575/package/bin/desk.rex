/* desk.rex [NODE] [--core VERSION] [--home DIR] [--estate DIR] [--key FILE] -- the signing desk.  Tom runs it on his PC; no agent does.
 * oorexx_signing_desk v0.1-dev2.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 31 Dec 2026. */
parse arg line
parse source . . me
.local~deskPackage=me~left(me~lastPos("/bin/")-1)
node="newyork1"; home=value("HOME",,"ENVIRONMENT")"/.signing-desk"; folder=""; set=""; core=""
w=line~space~makeArray(" "); i=1
do while i<=w~items
  select
    when w[i]=="--home" & i<w~items then do; home=w[i+1]; i+=2; end
    when w[i]=="--estate" & i<w~items then do; folder=w[i+1]; i+=2; end
    when w[i]=="--key" & i<w~items then do; set=w[i+1]; i+=2; end
    when w[i]=="--core" & i<w~items then do; core=w[i+1]; i+=2; end
    when deskName(w[i], 1, 40) then do; node=w[i]; i+=1; end
    otherwise do; say "Usage: desk [NODE] [--core VERSION]     --core: sign now for a newer Cornerman that the node will get"; exit 2; end
  end
end
signal on syntax name failed
signal on halt name stopped
ignore=deskRun(.array~of("mkdir", "-p", "-m", "700", home))
c=settings(home, set)
n=nodeOf(home, node); if n==.nil then exit 2
has=measured(n); said="as the node itself says"
if has=="" then do; has=n["core"]; said="from" node".node, NOT measured: the node gives no answer"; end
if core=="" then core=has; else if \deskName(core, 1, 32) then do; say "--core is not a version"; exit 2; end
if \keyReady(c) then exit 1
if folder=="" then do
  say; say "Reading what is published on main (a new clone, about a minute) ..."
  e=.DeskEstate~clone(c["estate"], home"/estate")
end
else e=.DeskEstate~new(folder)
d=.SigningDesk~new(home, node, core, e)
say "Cornerman on" node":" has"," said
if core\==has then do; say; say "FOR A CORNERMAN THAT" node~upper "DOES NOT HAVE YET:" core", it has" has".  The node refuses the sheet until then."; end
again=.true
do forever
  if again then list=overview(d); again=.true
  say; call charout , "number to read, or: y  n  off  form  go  help  q > "
  a=answer(); if a==.nil then leave
  parse var a cmd rest; cmd=cmd~strip~lower; rest=rest~strip
  select
    when cmd=="" then iterate
    when cmd=="q" | cmd=="quit" | cmd=="exit" then leave
    when cmd=="help" | cmd=="?" then do; call help; again=.false; end
    when cmd~dataType("W") then do; if pick(list, cmd)\==.nil then call page d, pick(list, cmd); again=.false; end
    when cmd=="y" then again=yes(d, list, rest)
    when cmd=="n" then do
      parse var rest k why; x=pick(list, k)
      if x\==.nil then if why=="" then say "Say why, so that its chat can mend it:  n" k "the reason"; else do; d~decide(x, "NO", "ON", why); iterate; end
      again=.false
    end
    when cmd=="undo" then do; x=pick(list, rest); if x==.nil then again=.false; else if x~off then d~decide(x, "KEEP"); else d~decide(x, "UNDO"); end
    when cmd=="off" then do
      x=pick(list, rest); again=.false
      if x==.nil then iterate
      if x~line==.nil then say x~id "is not in the book: there is nothing to take off"
      else do; d~decide(x, "OFF"); again=.true; end
    end
    when cmd=="form" then do
      x=pick(list, rest); again=.false; if x==.nil then iterate
      if x~forms~items<2 then say x~id "has one form only"
      else do; x~form=x~form//x~forms~items+1; x~seen=""; call page d, x; end
    end
    when cmd=="go" | cmd=="sign" then again=go(d, c)
    otherwise do; say "Not known:" deskPlain(cmd, 20); call help; again=.false; end
  end
end
if d~changes~items>0 then do; say; say d~changes~items "decided and not signed yet.  They are kept: the next time, type  go"; end
exit 0
stopped:
  say; say "Stopped.  Decisions are kept; nothing was signed that you did not see signed."
  exit 1
failed:
  o=condition("O"); say; say "The desk stops:" deskPlain(o~message, 300)
  exit 1

answer: procedure                           /* one line typed, .nil at the end of the input.  LINES() does not work at a terminal */
  l=linein(); if l=="" then if stream("STDIN", "S")\=="READY" then return .nil
  return l
help: procedure
  say
  say "  3          read number 3.  A name does as well as a number:  y teach"
  say "  y 3 4 5    yes to these.  Something new is shown first, and then asked once more"
  say "  y routine  yes to all that are ROUTINE: newer versions with no new right"
  say "  y 3 hidden yes, but customers do not see it until you name them (default=OFF)"
  say "  y 3 shown  yes, and every customer sees it (that is so for a new one if you say nothing)"
  say "  n 3 why    no, with the reason.  It does not come back until there is a newer version"
  say "  undo 3     take the decision back"
  say "  form 3     the other form of the same plugin, where there are two"
  say "  off 3      take a signed plugin out of the book"
  say "  go         one sheet, one passphrase, one file for the node"
  say "  q          leave; decisions are kept"
  return

/* ---- settings ---- */
settings: procedure
  use arg home, key
  c=.directory~new; c["estate"]="git@github.com:animatedads/alchemy.git"; c["key"]=value("HOME",,"ENVIRONMENT")"/.ssh/rasenfalcon_signing"; c["name"]="tom"
  f=home"/desk.conf"
  if SysFileExists(f) then do l over deskRead(f)~makeArray("0a"x)
    l=l~strip; if l=="" | l~left(1)=="#" then iterate
    parse var l k "=" v; if c~hasIndex(k) then c[k]=v
  end
  if key\=="" then c["key"]=key
  c["public"]=home"/allowed_signers"
  return c
nodeOf: procedure
  use arg home, node
  f=home"/nodes/"node".node"; if \SysFileExists(f) then f=.deskPackage"/nodes/"node".node"
  if \SysFileExists(f) then do; say "There is no node" node".  Known:"; do l over deskRun(.array~of("ls", .deskPackage"/nodes"))["lines"]; say "  " l~makeArray(".")[1]; end; return .nil; end
  d=.directory~new
  do l over deskRead(f)~makeArray("0a"x); l=l~strip; if l=="" | l~left(1)=="#" then iterate; parse var l k "=" v; d[k]=v; end
  if \d~hasIndex("core") then do; say f "does not say core="; return .nil; end
  return d
/* the version that the node publishes at health=, or "" when it gives none.  It decides what is offered, and goes into the sheet; the node checks its own. */
measured: procedure
  use arg n
  if \n~hasIndex("health") then return ""
  r=deskRun(.array~of("curl", "-s", "-f", "-m", "10", "--max-filesize", "4096", "--", n["health"])); if r["rc"]\==0 then return ""
  t=r["lines"]~makeString("L", " "); parse var t '"version":"' v '"'
  if v~left(4)\=="0.1-" | \deskName(v, 1, 32) then return ""
  return v
keyReady: procedure
  use arg c
  if \SysFileExists(c["key"]".pub") then do
    say; say "There is no signing key yet.  It is made once, here, for this and nothing else:"
    say "  " c["key"]
    say "ssh-keygen asks for a passphrase.  Choose one: it is what stands between a stolen PC and your signature."
    say; call charout , "Make it now?  yes / no > "; a=answer(); if a==.nil then a=""; a=a~strip~lower
    if a\=="yes" then return .false
    if deskRunHere(.array~of("ssh-keygen", "-q", "-t", "ed25519", "-a", "64", "-C", "Rasen Falcon signing", "-f", c["key"]))\==0 then return .false
    if deskRun(.array~of("ssh-keygen", "-y", "-P", "", "-f", c["key"]))["rc"]==0 then say "ATTENTION: this key has no passphrase.  Give it one:  ssh-keygen -p -f" c["key"]
  end
  p=deskRead(c["key"]".pub")~makeArray("0a"x)[1]
  call deskWrite c["public"], c["name"] 'namespaces="'.DeskSheet~NAMESPACE'"' p~word(1) p~word(2)||"0a"x, "644"
  return .true

/* ---- what is on the desk ---- */
overview: procedure
  use arg d
  list=d~items; e=d~estate~head~left(8)           /* a number stays with its item, whatever is decided */
  say; say copies("=", 78)
  say "SIGNING DESK" d~node"   Cornerman" d~core"   main" e"   last sheet" word("none" d~last, 1+(d~last>0))
  say copies("=", 78)
  call group d, list, "FOR YOU TO DECIDE", "NEW CHANGED ROUTINE"
  call group d, list, "DECIDED, NOT SIGNED YET (go)", "YES TAKE_OFF"
  call group d, list, "YOU SAID NO", "NO"
  call group d, list, "NOT SOUND: not offered", "UNSOUND"
  call group d, list, "CANNOT LOAD ON THIS NODE YET: nothing to decide", "BLOCKED"
  call group d, list, "SIGNED", "SIGNED"
  do t over d~warnings; say; say "ATTENTION" t; end
  return list
group: procedure
  use arg d, list, title, states
  first=.true
  do k=1 to list~items
    i=list[k]; if wordpos(i~state~changeStr(" ", "_"), states)=0 then iterate
    if first then do; say; say title; first=.false; end
    n=k~right(3)
    if i~kind\=="plugin" then do; t=i~trouble; if t=="" then t=ask(i, "what"); say n i~id~left(30) i~state~left(8) i~kind":" deskPlain(t, 70); iterate; end
    if i~forms~items=0 then do; say n i~id~left(10) i~line["version"]~left(11) "no longer published; its signed version stays in force"; iterate; end
    p=i~plugin; t=n p~id~left(10) p~version~left(11) i~state~left(8)
    select
      when i~state=="BLOCKED" then t=t i~wait
      when i~state=="UNSOUND" then t=t i~trouble
      when i~state=="NO" then t=t i~said["why"]
      when i~state=="SIGNED" then t=t "default" i~line["default"]
      when i~state=="CHANGED" & i~old\==.nil then t=t p~newRights(i~old)~items "new rights since" i~old~version
      when i~state=="ROUTINE" then t=t "no new right since" i~old~version
      otherwise t=t place(p)
    end
    if i~said\==.nil & i~state=="YES" then if i~said["default"]=="OFF" then t=t", hidden from customers"
    say t
  end
  return
ask: procedure
  use arg i, k
  if i~ask==.nil then return ""; if \i~ask~hasIndex(k) then return ""
  return i~ask[k]
place: procedure
  use arg p
  if p~placement=="CORE_MI" then return "inside Cornerman"
  return "machine of its own"
pick: procedure
  use arg list, k
  k=k~strip; do i over list; if i~id==k~lower then return i; end      /* its name will do as well */
  if \k~dataType("W") then do; say "Which one?  Its number or its name"; return .nil; end
  if k<1 | k>list~items then do; say "There is no number" k; return .nil; end
  return list[k+0]

/* ---- one item ---- */
page: procedure
  use arg d, i
  say; say copies("-", 78)
  if i~kind\=="plugin" then do
    say i~id"   (" || i~kind || ")   " i~state
    if i~trouble\=="" then do; say "NOT SOUND:" i~trouble; return; end
    say; say "WHAT       " i~ask["what"]; say "WHY        " i~ask["why"]; say "IF NOT     " i~ask["otherwise"]; say "           (these three are its chat's own words)"
    say "FILE       " i~ask["file"]", " i~bytes~length "bytes, SHA-256" i~sha
    say; l=i~bytes~makeArray("0a"x)
    do n=1 to min(40, l~items); say "  |" deskPlain(l[n], 150); end
    if l~items>40 then say "  |" l~items-40 "more lines:" d~estate~folder"/packages/"i~package"/"i~ask["file"]
    i~seen=i~sha; return
  end
  if i~forms~items=0 then do; say i~id "is signed as" i~line["version"]" and is no longer published."; return; end
  p=i~plugin; say p~id p~version"   "i~state
  call wrap "SAYS        ", p~summary; say "           (its chat's own words)"
  say "BY         " p~coder; say "FROM       " p~path
  if i~trouble\=="" then do; say; say "NOT SOUND:" i~trouble; return; end
  if p~placement=="OWN_MI" then say "NOTE        Its machine has to be on the node as well.  The signature alone does not start it"
  if i~wait\=="" then say "NOT YET    " i~wait
  if i~forms~items>1 then say "FORM       " i~form "of" i~forms~items":" place(p)".  The other one:  form"
  say
  if i~old==.nil then do; if i~line==.nil then say "IT WOULD BE ALLOWED TO"; else say "THE SIGNED VERSION" i~line["version"] "IS NOT KNOWN HERE.  THIS ONE WOULD BE ALLOWED TO"; call rights p~newRights; end
  else do
    a=p~newRights(i~old); b=p~goneRights(i~old)
    say "SIGNED     " i~old~version", " p~changedFiles(i~old) "of" p~files~items "files are other ones now"
    if a~items=0 then say "NEW RIGHTS  none"; else do; say "NEW: IT WOULD ALSO BE ALLOWED TO"; call rights a; end
    if b~items>0 then do; say "NO LONGER"; call rights b; end
  end
  say; say "SIGNED IS   the manifest" p~sha; say "            and by it each of its" p~files~items "files"
  if i~said\==.nil then say "DECIDED    " i~said["word"] i~said["time"] i~said["why"]
  i~seen=p~sha; return
/* what weighs most first; what only reads as one line */
rights: procedure
  use arg a
  reads=.array~new; writes=.array~new
  do r over a; if r~left(5)=="runs " then say "  *" r; end
  do r over a
    if r~left(5)=="runs " then iterate
    if r~left(7)=="reads: " then reads~append(r~substr(8)); else if r~left(8)=="writes: " then writes~append(r~substr(9)); else say "  -" r
  end
  if writes~items>0 then call wrap "  - change its data by" writes~items "tools: ", writes~makeString("L", ", ")
  if reads~items>0 then call wrap "  - read by" reads~items "tools: ", reads~makeString("L", ", ")
  return
wrap: procedure
  use arg head, text
  l=head
  do w over text~makeArray(" "); if l~length+w~length>76 then do; say l; l=copies(" ", 12); end; if l~right(1)==" " then l=l||w; else l=l w; end
  say l; return

/* ---- yes ---- */
yes: procedure
  use arg d, list, rest
  default=""; do k over .array~of("hidden", "shown"); at=wordpos(k, rest~lower); if at>0 then do; default=word("OFF ON", 1+(k=="shown")); rest=rest~delWord(at, 1); end; end
  todo=.array~new
  if rest~strip~lower=="routine" then do i over list; if i~state=="ROUTINE" then todo~append(i); end
  else do k over rest~space~makeArray(" "); x=pick(list, k); if x==.nil then return .false; todo~append(x); end
  if todo~items=0 then do; say "Nothing to say yes to"; return .false; end
  done=.false
  do i over todo
    if wordpos(i~state, "NEW CHANGED ROUTINE NO YES")=0 then do; say i~id "cannot be signed now:" i~state i~wait i~trouble; iterate; end
    if i~state\=="ROUTINE" & i~seen\==i~digest then do
      call page d, i; say; call charout , "Yes to" i~id"?  yes / no > "; a=answer(); if a==.nil then a=""; a=a~strip~lower
      if a\=="yes" & a\=="y" then do; say i~id "is left as it was"; iterate; end
    end
    x=default; if x=="" then x="ON"; if default=="" & i~line\==.nil then x=i~line["default"]     /* a newer version stays as visible as the signed one */
    d~decide(i, "YES", x); done=.true
  end
  return done
/* ---- one sheet, one passphrase ---- */
go: procedure
  use arg d, c
  t=d~changes; if t~items=0 then do; say "Nothing is decided yet"; return .false; end
  say; say "THIS SHEET, for" d~node", number" d~last+1
  do i over t
    if i~off then say "  take off " i~id
    else if i~kind=="plugin" then say "  plugin   " i~plugin~id i~plugin~version "("place(i~plugin)", default" i~said["default"]")"
    else say "  "i~kind~left(9) i~id i~ask["file"]
  end
  do w over d~warnings; say "  ATTENTION" w; end
  say; call charout , "Sign it?  yes / no > "; a=answer(); if a==.nil then a=""; a=a~strip~lower
  if a\=="yes" & a\=="y" then do; say "Not signed.  Your decisions are kept"; return .false; end
  n=d~sign(c["key"], c["name"], c["public"])
  if \n~dataType("W") then do; say; say "NOT SIGNED:" n; return .false; end
  say; say "SIGNED.  Everything is in one file, which anyone may carry to the node:"; say "  " d~bundleFile(n)
  say "It holds until" d~current~expires"."
  return .true
::requires "SigningDesk.cls"
