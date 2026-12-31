/* DeskPlugin.cls -- one plugin of Cornerman, in the words that a signature is about: what it may do, and what is new.
 * oorexx_signing_desk v0.1-dev2.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 31 Dec 2026.
 *
 * Everything here is read from the manifest, whose SHA-256 is what Tom signs.  What a chat writes about its own plugin is shown
 * as its own words and decides nothing. */
::class DeskPlugin public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-31"
::attribute id get
::attribute version get
::attribute sha get
::attribute package get
::attribute path get
::attribute placement get
::attribute summary get
::attribute coder get
::attribute core get
::attribute rights get            /* directory: key -> sentence.  Two versions are compared by key */
::attribute needs get             /* ids of other plugins that it uses */
::attribute files get             /* array of .array~of(path, sha) */
::attribute problem get
::method init
  expose id version sha package path placement summary coder core rights needs files problem
  use strict arg text, sha, package="", path=""
  problem=""; rights=.directory~new; needs=.array~new; files=.array~new; id="?"; version="?"; placement="?"; summary=""; coder="?"; core=""
  signal on syntax name broken
  j=.json~fromJson(text)
  id=deskPlain(j["id"], 40); version=deskPlain(j["version"], 40); placement=deskPlain(j["placement"], 20); summary=deskPlain(j["summary"], 500)
  if \deskName(id, 2, 16) | \deskName(version, 1, 32) then do; problem="its id or version is not a plain name"; return; end
  if j["credits"]\==.nil then coder=deskPlain(j["credits"]["coder"], 80)
  core=deskPlain(j["requires"]["core"], 40)
  do f over j["package"]["files"]
    p=f["path"]~string; s=f["sha256"]~string~lower
    if \deskPath(p) | s~length\=64 | s~verify("0123456789abcdef")>0 then do; problem="a file it names has no plain path or digest"; return; end
    files~append(.array~of(p, s))
  end
  if placement=="CORE_MI" then rights["place"]="runs INSIDE Cornerman: it is trusted code that could read Cornerman's own files"
  else if placement=="OWN_MI" then rights["place"]="runs in a machine of its own, apart from Cornerman"
  else problem="placement" placement "is not known"
  do t over self~list(j["tools"])
    e=deskPlain(t["effect"], 20); n=deskPlain(t["name"], 60)
    if e=="READ" then rights["tool" n e]="reads:" n; else if e=="WRITE" then rights["tool" n e]="writes:" n; else rights["tool" n e]=e":" n
    if t["asks"]\==.nil then rights["asks" n]="puts a question to an LLM, which can cost money:" n
  end
  do d over self~list(j["doors"]); rights["door" deskPlain(d["path"]) deskPlain(d["auth"], 20)]="opens a web address to programs:" deskPlain(d["path"], 60) "(sign-in" deskPlain(d["auth"], 20)")"; end
  do d over self~list(j["inbound"]); rights["inbound" deskPlain(self~nameOf(d), 60)]="takes in what others send:" deskPlain(self~nameOf(d), 60); end
  do d over self~list(j["actions"]); rights["action" deskPlain(self~nameOf(d), 60)]="acts from the console:" deskPlain(self~nameOf(d), 60); end
  if j["approvals"]\==.nil then rights["approvals"]="asks a person for a yes, on a page of Cornerman"
  if j["page"]\==.nil then rights["page"]="has a page of its own in Cornerman"
  if j["data"]\==.nil then if j["data"]["stores"]\==.nil then do s over j["data"]["stores"]; r=deskPlain(s["residency"], 20); rights["store" deskPlain(s["name"], 40) r]="keeps data:" deskPlain(s["name"], 40) "("r~lower")"; end
  if j["requires"]["tools"]\==.nil then do t over j["requires"]["tools"]; n=deskPlain(t, 60); rights["uses" n]="uses a tool of another plugin:" n; p=n~makeArray(".")[1]; if needs~index(p)==.nil then needs~append(p); end
  if j["requires"]["uses"]\==.nil then do u over self~list(j["requires"]["uses"]); n=deskPlain(self~nameOf(u), 60); rights["uses" n]="uses what another plugin gives:" n; p=n~makeArray(".")[1]; if needs~index(p)==.nil then needs~append(p); end
  return
broken:
  problem="its manifest cannot be read:" deskPlain(condition("O")~message, 120)
::method list private
  use strict arg x
  if x==.nil then return .array~new
  if x~isA(.array) then return x
  return .array~new
::method nameOf private
  use strict arg x
  if \x~isA(.directory) then return x~string
  do k over .array~of("name", "event", "path", "capability", "id"); if x[k]\==.nil then return x[k]; end
  return "unnamed"
/* does it load on a core of this version?  "" or why not */
::method coreProblem
  expose core
  use strict arg have
  if core~left(2)\==">=" then return "it names no core version"
  want=core~substr(3)
  if deskVersionKey(have)<<deskVersionKey(want) then return "it needs Cornerman" want", the node has" have
  return ""
::method newRights                          /* the sentences that the signed version did not have; all of them when there is none */
  expose rights
  use strict arg old=.nil
  out=.array~new
  do k over rights~allIndexes~sort; if old\==.nil then if old~rights~hasIndex(k) then iterate; out~append(rights[k]); end
  return out
::method goneRights
  expose rights
  use strict arg old
  out=.array~new
  do k over old~rights~allIndexes~sort; if \rights~hasIndex(k) then out~append(old~rights[k]); end
  return out
::method changedFiles
  expose files
  use strict arg old
  had=.directory~new; do f over old~files; had[f[1]]=f[2]; end
  n=0; do f over files; if had[f[1]]\==f[2] then n+=1; end
  return n
/* its folder is exactly what its manifest pins: "" or why not */
::method folderProblem
  expose files sha
  use strict arg folder
  if deskSha(folder"/cornerman.plugin.json")\==sha then return "the manifest is another one"
  words=.array~of("sha256sum", "--"); do f over files; words~append(folder"/"f[1]); end
  do f over files; if \SysFileExists(folder"/"f[1]) | SysIsFileLink(folder"/"f[1]) then return "a file is missing or a link:" f[1]; end
  if files~items>0 then do
    r=deskRun(words); if r["rc"]\==0 then return "its files cannot be read"
    do i=1 to files~items; if r["lines"][i]~word(1)\==files[i][2] then return "a file is not the one its manifest names:" files[i][1]; end
  end
  return ""
::routine deskName public
  use strict arg s, low, high
  return s~length>=low & s~length<=high & s~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-")=0 & s~left(1)\=="." & s~left(1)\=="-"
::routine deskPath public
  use strict arg p
  if p=="" | p~length>128 | p~left(1)=="/" | p~right(1)=="/" | p~pos("..")>0 | p~pos("//")>0 | p~left(1)=="-" then return .false
  return p~verify("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._/-")=0
::requires "DeskTools.cls"
::requires "json.cls"
