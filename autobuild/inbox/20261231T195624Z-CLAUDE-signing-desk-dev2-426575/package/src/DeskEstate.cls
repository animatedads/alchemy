/* DeskEstate.cls -- what is published: the desk reads packages from the main branch and from nothing else.
 * oorexx_signing_desk v0.1-dev2.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 31 Dec 2026.
 *
 * Only Autobuild writes to packages/ on main, and only after a PASS.  The desk makes a clone of its own for each look, over
 * SSH, and never touches another checkout.  It reads git's objects of HEAD, so a file changed in a folder does not count. */
::class DeskEstate public
::method module_version class
  return "0.1-dev2"
::method module_lastChanged class
  return "2026-12-31"
::attribute folder get
::attribute head get
::method init
  expose folder head files
  use strict arg folder
  r=deskRun(.array~of("git", "-C", folder, "rev-parse", "HEAD")); if r["rc"]\==0 then raise syntax 93.900 array("no git clone in" folder)
  head=r["lines"][1]~strip
  r=deskRun(.array~of("git", "-C", folder, "ls-tree", "-r", "--name-only", "HEAD", "packages/")); if r["rc"]\==0 then raise syntax 93.900 array("cannot list packages in" folder)
  files=r["lines"]
/* a new clone: names first, contents only of the packages that the desk will read */
::method clone class
  use strict arg url, folder
  ignore=deskRun(.array~of("rm", "-rf", "--", folder))
  r=deskRunHere(.array~of("git", "clone", "-q", "--filter=blob:none", "--depth", "1", "--no-checkout", "--branch", "main", url, folder))
  if r\==0 then raise syntax 93.900 array("the clone of" url "failed")
  e=self~new(folder)
  want=.array~of("sparse-checkout", "set", "--no-cone")
  do p over e~plugins; want~append("/"p["path"]"/"); end
  do p over e~requests; want~append("/packages/"p["package"]"/"); end
  if want~items>3 then do
    w=.array~of("git", "-C", folder); w~appendAll(want); r=deskRun(w)
    if r["rc"]==0 then r=deskRun(.array~of("git", "-C", folder, "checkout", "-q", "main"))
    if r["rc"]\==0 then raise syntax 93.900 array("the packages could not be read:" deskPlain(r["errors"]~toString))
  end
  return e
/* the newest version of each package that holds FILE at any depth, not under tests: path and package */
::method newest private
  expose files
  use strict arg name
  stems=.directory~new; tail="/"name
  do f over files
    if f~right(tail~length)\==tail then iterate
    if f~pos("/tests/")>0 | f~pos("/examples/")>0 | f~pos("/test/")>0 then iterate
    p=f~substr(10); p=p~left(p~pos("/")-1)
    v=p~lastPos("_v"); if v=0 then iterate
    s=p~left(v-1); k=deskVersionKey(p~substr(v+2))
    if \stems~hasIndex(s) then do; d=.directory~new; d["k"]=k; d["l"]=.array~new; stems[s]=d; end
    d=stems[s]
    if k<<d["k"] then iterate
    if k>>d["k"] then do; d["k"]=k; d["l"]=.array~new; end
    x=.directory~new; x["package"]=p; x["path"]=f~left(f~length-tail~length); d["l"]~append(x)
  end
  out=.array~new
  do s over stems~allIndexes~sort; out~appendAll(stems[s]["l"]); end
  return out
::method plugins
  return self~newest("cornerman.plugin.json")
::method requests
  return self~newest("signing.request")
/* one file.  git may not go and fetch here: what clone did not bring is an error, not a wait */
::method text
  expose folder
  use strict arg path
  t=deskRun(.array~of("mktemp"))["lines"][1]
  address system "GIT_NO_LAZY_FETCH=1 git -C" deskQuote(folder) "cat-file blob" deskQuote("HEAD:"path) ">" deskQuote(t) "2>/dev/null"
  if rc\==0 then do; call SysFileDelete t; raise syntax 93.900 array("no file" path); end
  b=deskRead(t); call SysFileDelete t
  return b
::requires "DeskTools.cls"
