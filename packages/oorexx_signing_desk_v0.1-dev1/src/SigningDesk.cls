/* SigningDesk.cls -- what waits for a signature on one node, Tom's decisions, and the sheet that carries them.
 * oorexx_signing_desk v0.1-dev1.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 31 Dec 2026.
 *
 * The desk's folder (~/.signing-desk, mode 700):
 *   decisions.log          every decision, one line each, only ever added to
 *   manifests/SHA.json     each manifest that was signed, to say later what is new
 *   sheets/NODE-0001.txt and .sig
 *   out/NODE-0001.tar      sheet, signature and the files it is about: this goes to the node, and anyone may carry it
 *   desk.log
 * The private key stays where ssh-keygen keeps it.  The desk never opens it; ssh-keygen asks for its passphrase. */
::class SigningDesk public
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-31"
::attribute items get
::attribute node get
::attribute core get
::attribute current get                    /* the last sheet of this node, or .nil */
::attribute estate get
::attribute last get                       /* its number */
::method init
  expose home node core estate log items current last work
  use strict arg home, node, core, estate
  do d over .array~of(home, home"/manifests", home"/sheets", home"/out", home"/work"); r=deskRun(.array~of("mkdir", "-p", "-m", "700", d)); if r["rc"]\==0 then raise syntax 93.900 array("cannot make" d); end
  log=.DeskLog~new(home"/desk.log"); work=home"/work"
  current=.nil; last=0
  do f over deskRun(.array~of("ls", home"/sheets"))["lines"]
    if f~left(node~length+1)\==node"-" | f~right(4)\==".txt" then iterate
    parse value f~substr(node~length+2) with n ".txt"; if \n~dataType("W") then iterate
    if n+0>last then last=n+0
  end
  if last>0 then do
    current=.DeskSheet~read(deskRead(self~sheetFile(last)))
    if current~isA(.string) then raise syntax 93.900 array("the last sheet of" node "is not sound:" current)
  end
  self~collect
::method sheetFile
  expose home node
  use strict arg n
  return home"/sheets/"node"-"n~right(4, "0")".txt"
::method bundleFile
  expose home node
  use strict arg n
  return home"/out/"node"-"n~right(4, "0")".tar"
/* the lines of plugins.book in force: from the newest sheet that set them */
::method inForce
  expose last
  do n=last to 1 by -1
    s=.DeskSheet~read(deskRead(self~sheetFile(n))); if s~isA(.string) then iterate
    if \s~keep then return s~plugins
  end
  return .array~new

/* ---- what waits ---- */
::method collect
  expose items estate home node core work
  items=.array~new; signed=.directory~new
  do p over self~inForce; signed[p["id"]]=p; end
  /* plugins: the newest version of each id; two forms of one version are one item with a choice */
  byId=.directory~new
  do c over estate~plugins
    t=estate~text(c["path"]"/cornerman.plugin.json"); f=work"/m.json"; call deskWrite f, t; p=.DeskPlugin~new(t, deskSha(f), c["package"], c["path"])
    if \byId~hasIndex(p~id) then do; byId[p~id]=.array~of(p); iterate; end
    k=deskVersionKey(p~version); k0=deskVersionKey(byId[p~id][1]~version)
    if k>>k0 then byId[p~id]=.array~of(p); else if k==k0 then byId[p~id]~append(p)
  end
  do id over byId~allIndexes~sort
    i=.DeskItem~new("plugin", id); i~forms=byId[id]; i~form=1
    do n=1 to i~forms~items; if i~forms[n]~placement=="OWN_MI" then i~form=n; end      /* apart from Cornerman unless Tom says otherwise */
    if signed~hasIndex(id) then do; i~line=signed[id]; do n=1 to i~forms~items; if i~forms[n]~sha==signed[id]["manifest"] then i~form=n; end; mf=home"/manifests/"signed[id]["manifest"]".json"; if SysFileExists(mf) then i~old=.DeskPlugin~new(deskRead(mf), signed[id]["manifest"]); end
    items~append(i)
  end
  do id over signed~allIndexes~sort; if byId~hasIndex(id) then iterate; i=.DeskItem~new("plugin", id); i~line=signed[id]; items~append(i); end
  /* requests that a package brings itself */
  do c over estate~requests
    r=self~request(c); if r\==.nil then items~append(r)
  end
  self~judge
/* signing.request in a package:  kind=file|zone|services|wlu  node=NAME  file=PATH IN THE PACKAGE  what=...  why=...  otherwise=... */
::method request private
  expose estate node work
  use strict arg c
  i=.DeskItem~new("file", c["package"]); d=.directory~new; i~ask=d; i~package=c["package"]
  signal on syntax name broken
  do l over estate~text(c["path"]"/signing.request")~makeArray("0a"x)
    l=l~strip; if l=="" | l~left(1)=="#" then iterate
    parse var l k "=" v; k=k~strip; if wordpos(k, "kind node file what why otherwise")=0 | d~hasIndex(k) then do; i~trouble="its request has a line that is not known:" deskPlain(k, 40); return i; end
    d[k]=deskPlain(v, 400)
  end
  do k over .array~of("kind", "node", "file", "what", "why", "otherwise"); if \d~hasIndex(k) then do; i~trouble="its request does not say" k; return i; end; end
  if d["node"]\==node then return .nil
  if wordpos(d["kind"], "file zone services wlu")=0 | \deskPath(d["file"]) then do; i~trouble="its request names no known kind or no plain file"; return i; end
  i~kind=d["kind"]; i~bytes=estate~text(c["path"]"/"d["file"])
  f=work"/r.bin"; call deskWrite f, i~bytes; i~sha=deskSha(f)
  return i
broken:
  i~trouble="its request cannot be read:" deskPlain(condition("O")~message, 120); return i
/* the decisions are read back: for each thing the last word on exactly these bytes */
::method judge
  expose items home node core last
  said=.directory~new; f=home"/decisions.log"
  if SysFileExists(f) then do l over deskRead(f)~makeArray("0a"x)
    parse var l time "09"x n "09"x kind "09"x id "09"x sha "09"x word "09"x default "09"x why
    if n\==node then iterate
    if word=="SIGNED" | word=="UNDO" then do; said~remove(kind id sha); iterate; end
    d=.directory~new; d["word"]=word; d["default"]=default; d["why"]=why; d["time"]=time; said[kind id sha]=d
  end
  done=self~doneFiles
  do i over items
    i~said=.nil
    /* the form that Tom chose is the one he decided about */
    do n=1 to i~forms~items; if said~hasIndex(i~kind i~id i~forms[n]~sha) then i~form=n; end
    if i~said==.nil then if said~hasIndex(i~kind i~id i~digest) then i~said=said[i~kind i~id i~digest]
    if said~hasIndex(i~kind i~id "off") then i~off=.true; else i~off=.false
    i~state=self~stateOf(i, core, done)
  end
::method doneFiles private                 /* files and drafts that an earlier sheet has approved */
  expose last
  d=.directory~new
  do n=1 to last
    s=.DeskSheet~read(deskRead(self~sheetFile(n))); if s~isA(.string) then iterate
    do x over s~files; d[x["sha256"]]=n; end; do x over s~books; d[x["sha256"]]=n; end
  end
  return d
::method stateOf private
  use strict arg i, core, done
  if i~off then return "TAKE OFF"
  if i~trouble\=="" then return "UNSOUND"
  if i~kind\=="plugin" then do
    if done~hasIndex(i~sha) then return "SIGNED"
    if i~said==.nil then return "NEW"
    return i~said["word"]
  end
  if i~forms~items=0 then return "SIGNED"
  p=i~plugin
  if i~line\==.nil then if i~line["manifest"]==p~sha then return "SIGNED"
  if p~problem\=="" then do; i~trouble=p~problem; return "UNSOUND"; end
  w=p~coreProblem(core); if w\=="" then do; i~wait=w; return "BLOCKED"; end
  if i~said\==.nil then return i~said["word"]
  if i~line==.nil then return "NEW"
  if i~old==.nil then return "CHANGED"
  if p~newRights(i~old)~items>0 then return "CHANGED"
  return "ROUTINE"

/* ---- decisions ---- */
::method decide
  expose node log home
  use strict arg i, word, default="ON", why=""
  sha=i~digest; if word=="OFF" then sha="off"; if word=="KEEP" then do; sha="off"; word="UNDO"; end
  line=deskNow()"09"x||node"09"x||i~kind"09"x||i~id"09"x||sha"09"x||word"09"x||default"09"x||deskPlain(why, 300)
  s=.stream~new(home"/decisions.log"); if s~open("write append")\=="READY:" then raise syntax 93.900 array("cannot write the decisions")
  s~lineout(line); s~close; ignore=deskRun(.array~of("chmod", "600", home"/decisions.log"))
  log~note("decision" node i~kind i~id sha~left(16) word default)
  self~judge
/* the lines that plugins.book would have */
::method newLines
  expose items
  out=.array~new
  do i over items
    if i~kind\=="plugin" | i~off then iterate
    if i~state=="YES" then do
      p=i~plugin; d=.directory~new; d["id"]=p~id; d["version"]=p~version; d["manifest"]=p~sha; d["dir"]=p~id"-"p~version; d["default"]=i~said["default"]; d["item"]=i; out~append(d)
    end
    else if i~line\==.nil then out~append(i~line)
  end
  return out
::method changes                           /* items that the next sheet would carry */
  expose items
  out=.array~new
  do i over items; if i~state=="YES" | i~state=="TAKE OFF" then out~append(i); end
  return out
/* what is wrong with the set as a whole */
::method warnings
  lines=self~newLines; have=.directory~new; do l over lines; have[l["id"]]=1; end
  out=.array~new
  do l over lines
    if \l~hasIndex("item") then iterate
    do n over l["item"]~plugin~needs; if \have~hasIndex(n) then out~append(l["id"] "uses the plugin" n", which would not be in the book: Cornerman will not load" l["id"]); end
  end
  return out

/* ---- the sheet ---- */
::method sign                              /* its number, or a string that says why not */
  expose node estate home log last work core current
  use strict arg key, name, public
  todo=self~changes; if todo~items=0 then return "nothing is decided"
  n=last+1; s=.DeskSheet~new(node, n, core, estate~head)
  b=work"/bundle"; ignore=deskRun(.array~of("rm", "-rf", "--", b)); ignore=deskRun(.array~of("mkdir", "-p", "-m", "700", b"/plugins", b"/books", b"/files"))
  plugins=.false; do i over todo; if i~kind=="plugin" then plugins=.true; end
  if plugins then do
    s~keep=.false
    do l over self~newLines
      s~plugins~append(l)
      if l~hasIndex("item") then do
        p=l["item"]~plugin; f=b"/plugins/"l["dir"]; self~takePlugin(p, f)
        w=p~folderProblem(f); if w\=="" then return p~id":" w
      end
    end
  end
  do i over todo
    if i~kind=="plugin" then iterate
    d=.directory~new; d["sha256"]=i~sha; d["kind"]=i~kind; d["name"]=i~ask["file"]~substr(i~ask["file"]~lastPos("/")+1)
    if i~kind=="file" then do; s~files~append(d); call deskWrite b"/files/"i~sha, i~bytes, "644"; end
    else do; s~books~append(d); call deskWrite b"/books/"i~kind".draft", i~bytes, "644"; end
  end
  x=.DeskSheet~read(s~text); if x~isA(.string) then return "the desk made a sheet that is not sound:" x
  f=b"/sheet.txt"; call deskWrite f, s~text, "644"
  if deskRunHere(.array~of("ssh-keygen", "-q", "-Y", "sign", "-f", key, "-n", .DeskSheet~NAMESPACE, f))\==0 then return "ssh-keygen did not sign; nothing is changed"
  w=deskSignatureProblem(f, f".sig", name, public); if w\=="" then return "the new signature does not hold:" w
  t=self~bundleFile(n)
  r=deskRun(.array~of("tar", "--format=gnu", "--sort=name", "--owner=0", "--group=0", "--numeric-owner", "--mode=u=rwX,go=rX", "-cf", t, "-C", b, "sheet.txt", "sheet.txt.sig", "plugins", "books", "files"))
  if r["rc"]\==0 then return "the bundle cannot be written"
  /* only now does it count */
  do l over s~plugins; if l~hasIndex("item") then call deskWrite home"/manifests/"l["manifest"]".json", estate~text(l["item"]~plugin~path"/cornerman.plugin.json"); end
  call deskWrite self~sheetFile(n)".sig", deskRead(f".sig"); call deskWrite self~sheetFile(n), s~text
  do i over todo; if i~off then self~decide(i, "KEEP"); else self~decide(i, "SIGNED"); end
  log~note("signed" node "sheet" n "plugins" s~plugins~items "books" s~books~items "files" s~files~items "sha256" deskSha(f))
  ignore=deskRun(.array~of("rm", "-rf", "--", b)); last=n; current=s; self~collect
  return n
::method takePlugin private               /* only what the manifest names; the folder is checked against it afterwards */
  expose estate
  use strict arg p, to
  names=.array~of("cornerman.plugin.json"); do f over p~files; names~append(f[1]); end
  do f over names
    d=""; if f~pos("/")>0 then d="/"f~left(f~lastPos("/")-1)
    ignore=deskRun(.array~of("mkdir", "-p", "--", to||d)); call deskWrite to"/"f, estate~text(p~path"/"f), "644"
  end

::class DeskItem public
::attribute kind
::attribute id
::attribute forms
::attribute form
::attribute line                           /* the signed line, or .nil */
::attribute old                            /* the signed version as a DeskPlugin, or .nil */
::attribute said
::attribute off
::attribute state
::attribute trouble
::attribute wait
::attribute ask
::attribute bytes
::attribute sha
::attribute package
::attribute seen
::method init
  use strict arg kind, id
  self~kind=kind; self~id=id; self~forms=.array~new; self~form=0; self~line=.nil; self~old=.nil; self~said=.nil; self~off=.false; self~state=""
  self~trouble=""; self~wait=""; self~ask=.nil; self~bytes=""; self~sha=""; self~package=""; self~seen=""
::method plugin
  return self~forms[self~form]
::method digest
  if self~kind=="plugin" then do; if self~forms~items=0 then return self~line["manifest"]; return self~plugin~sha; end
  return self~sha

/* does SIG hold for FILE, by NAME of the public keys in PUBLIC?  "" or why not */
::routine deskSignatureProblem public
  use strict arg file, sig, name, public
  o=.array~new; e=.array~new
  address system "ssh-keygen -Y verify -f" deskQuote(public) "-I" deskQuote(name) "-n" .DeskSheet~NAMESPACE "-s" deskQuote(sig) "<" deskQuote(file) with output using (o) error using (e)
  if rc==0 then return ""
  o~appendAll(e); return deskPlain(o~makeString("L", " "), 200)
::requires "DeskEstate.cls"
::requires "DeskPlugin.cls"
::requires "DeskSheet.cls"
