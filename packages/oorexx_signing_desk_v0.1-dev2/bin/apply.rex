/* apply.rex BUNDLE NODE [--apply] -- on the node: checks a signed sheet and does what it says, and nothing else.
 * oorexx_signing_desk v0.1-dev2.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 31 Dec 2026.
 *
 * Anyone may run it, because it can only do what Tom signed.  Without --apply it checks, says what it would do, and changes nothing.
 * The books are written by Cornerman's own tool (cornerman.rex book sign; Claude (Opus 5.5) and Claude (Fable 5.2)) with the node's
 * zone.key, which stays on the node; this program does not open it.  It restarts nothing.
 *
 *   /etc/rasenfalcon-signing/allowed_signers   Tom's public key; he puts it there once
 *   /etc/rasenfalcon-signing/node.conf         optional: core= secrets= plugins= of this node, instead of nodes/NODE.node
 *   /var/lib/rasenfalcon-signing/              the last serial, the sheets that were taken, a log
 *   SIGNING_ROOT  a folder that stands in for / (tests).  CORNERMAN_KIT  Cornerman's package, if not beside this one */
parse arg bundle node flag .
parse source . . me
here=me~left(me~lastPos("/bin/")-1); root=value("SIGNING_ROOT",,"ENVIRONMENT"); say_="SIGNING RESULT" node
if node=="" | (flag\=="" & flag\=="--apply") | \deskName(node, 1, 40) then do; say "Usage: apply BUNDLE NODE [--apply]"; exit 2; end
work=""; signal on syntax name failed
trust=root"/etc/rasenfalcon-signing/allowed_signers"; state=root"/var/lib/rasenfalcon-signing"
if \SysFileExists(bundle) then exit stop("there is no" bundle)
if \SysFileExists(trust) then exit stop("Tom's public key is not on this node:" trust)
work=deskRun(.array~of("mktemp", "-d", "/var/tmp/signing.XXXXXX"))["lines"][1]
/* what is in the bundle, before anything is unpacked: plain files and folders with plain names */
r=deskRun(.array~of("tar", "-tvf", bundle)); if r["rc"]\==0 then exit stop("the bundle does not open")
if r["lines"]~items>4000 then exit stop("too many files in the bundle")
total=0
do l over r["lines"]
  if wordpos(l~left(1), "- d")=0 then exit stop("the bundle holds something that is no file and no folder")
  if l~word(3)~dataType("W") then total+=l~word(3)
  p=l~subword(6)~strip("T", "/"); if \deskPath(p) then exit stop("a name in the bundle is not plain:" deskPlain(p, 80))
end
if total>268435456 then exit stop("the bundle is over 256 MiB")
r=deskRun(.array~of("tar", "-xf", bundle, "-C", work, "--no-same-owner", "--no-same-permissions")); if r["rc"]\==0 then exit stop("the bundle does not unpack")
f=work"/sheet.txt"; if \SysFileExists(f) | \SysFileExists(f".sig") | SysIsFileLink(f) then exit stop("the bundle has no sheet or no signature")
/* the signature first; not one line of the sheet is believed before it */
w=deskSignatureProblem(f, f".sig", "tom", trust); if w\=="" then exit stop("the signature does not hold:" w)
say "PASS the signature is Tom's"
s=.DeskSheet~read(deskRead(f)); if s~isA(.string) then exit stop("the sheet is not sound:" s)
if s~node\==node then exit stop("the sheet is for" s~node", this is" node)
now=deskNow(); if now>>s~expires then exit stop("the sheet ended at" s~expires)
last=0; lf=state"/serial."node; if SysFileExists(lf) then last=deskRead(lf)~strip~strip("T", "0a"x); if \last~dataType("W") then exit stop("the last serial on this node cannot be read")
if s~serial<=last then exit stop("this node has taken sheet" last"; this one is" s~serial)
say "PASS sheet" s~serial "for" node", signed" s~signed", holds until" s~expires", last taken here" last
/* this node */
c=.directory~new; nf=root"/etc/rasenfalcon-signing/node.conf"; if \SysFileExists(nf) then nf=here"/nodes/"node".node"; if \SysFileExists(nf) then exit stop("nothing says where Cornerman is on" node)
do l over deskRead(nf)~makeArray("0a"x); l=l~strip; if l=="" | l~left(1)=="#" then iterate; parse var l k "=" v; c[k]=v; end
do k over .array~of("core", "secrets", "plugins"); if \c~hasIndex(k) then exit stop(nf "does not say" k); end
if deskVersionKey(c["core"])<<deskVersionKey(s~core) then exit stop("the sheet was signed for Cornerman" s~core"; this node has" c["core"])
books=s~books~items>0 | \s~keep
kit=value("CORNERMAN_KIT",,"ENVIRONMENT"); if kit=="" then kit=here"/../oorexx_cornerman_v"c["core"]
if books then if \SysFileExists(kit"/cornerman.rex") then exit stop("Cornerman's package is not at" kit)
/* every file is what was signed */
new=.array~new
if \s~keep then do p over s~plugins
  from=work"/plugins/"p["dir"]; to=root||c["plugins"]"/"p["dir"]
  if SysIsFileDirectory(from) then do; at=from; if \SysIsFileDirectory(to) then new~append(p); end; else at=to
  if \SysFileExists(at"/cornerman.plugin.json") then exit stop(p["id"] p["version"] "is neither in the bundle nor on the node")
  m=.DeskPlugin~new(deskRead(at"/cornerman.plugin.json"), p["manifest"])
  w=m~problem; if w=="" then w=m~folderProblem(at); if w=="" then if m~id\==p["id"] | m~version\==p["version"] then w="it calls itself" m~id m~version
  if w=="" & at==from then do
    n=0; do x over deskRun(.array~of("find", from, "!", "-type", "d"))["lines"]; n+=1; end
    if n\==m~files~items+1 then w="its folder holds files that its manifest does not name"
  end
  if w\=="" then exit stop(p["id"]":" w)
  where="already on the node"; if at==from then where="new"
  say "PASS plugin" p["id"] p["version"] "default" p["default"]"," where
end
do g over s~books; if deskSha(work"/books/"g["kind"]".draft")\==g["sha256"] then exit stop("the draft of" g["kind"]".book is not the one that was signed"); say "PASS draft of" g["kind"]".book"; end
do g over s~files; if deskSha(work"/files/"g["sha256"])\==g["sha256"] then exit stop("a file is not the one that was signed"); say "PASS file" g["name"] g["sha256"]; end
if flag=="" then do; ignore=deskRun(.array~of("rm", "-rf", "--", work)); say say_ "CHECKED sheet" s~serial"; nothing was changed.  With --apply it is done"; exit 0; end

/* ---- do it ---- */
ignore=deskRun(.array~of("mkdir", "-p", "-m", "700", state)); log=.DeskLog~new(state"/signing.log"); put=.array~new
do p over new
  to=root||c["plugins"]"/"p["dir"]
  r=deskRun(.array~of("mkdir", "-p", root||c["plugins"])); if r["rc"]==0 then r=deskRun(.array~of("cp", "-R", work"/plugins/"p["dir"], to".new")); if r["rc"]==0 then r=deskRun(.array~of("mv", "-T", to".new", to))
  if r["rc"]\==0 then exit undo("the files of" p["id"] "could not be put in place")
  put~append(to)
end
kept=.array~new
do kind over .array~of("zone", "services", "wlu", "plugins")
  draft=""
  if kind=="plugins" then do; if \s~keep then do
    draft=work"/plugins.draft"; t=.array~of("CORNERMAN-PLUGIN-BOOK 1", "# signing sheet" s~serial "of" s~signed); do p over s~plugins; t~append(.DeskSheet~line(p)); end; call deskWrite draft, t~makeString("L", "0a"x)"0a"x; end; end
  else do g over s~books; if g["kind"]==kind then draft=work"/books/"kind".draft"; end
  if draft=="" then iterate
  book=root||c["secrets"]"/"kind".book"; before=""; if SysFileExists(book) then before=deskRead(book)
  if \bookSign(kit, kind, draft, root||c["secrets"], root||c["plugins"], work) then exit undo("Cornerman's own tool refused" kind".book")
  kept~append(.array~of(book, before))
end
call deskWrite state"/"node"-"s~serial".txt", deskRead(f); call deskWrite state"/"node"-"s~serial".sig", deskRead(f".sig"); call deskWrite lf, s~serial"0a"x
log~note("sheet" s~serial "of" node "taken: plugins" s~plugins~items "books" s~books~items "files" s~files~items)
ignore=deskRun(.array~of("rm", "-rf", "--", work))
if books then say "NOTE Cornerman reads its books when it starts: it has to be started again before this counts.  This program does not do that"
say say_ "PASS sheet" s~serial "is done"
exit 0

stop:
  parse arg why
  if work\=="" then ignore=deskRun(.array~of("rm", "-rf", "--", work))
  say say_ "STOP" why"; nothing was changed"
  return 1
undo:                                       /* books back as they were, new folders away */
  parse arg why
  do k over kept; if k[2]=="" then call SysFileDelete k[1]; else call deskWrite k[1], k[2]; end
  do x over put; ignore=deskRun(.array~of("rm", "-rf", "--", x)); end
  ignore=deskRun(.array~of("rm", "-rf", "--", work))
  say say_ "STOP" why"; what had been done was taken back"
  return 1
failed:
  o=condition("O"); why=deskPlain(o~message, 200)
  if var("PUT") then exit undo("an error:" why)
  exit stop("an error:" why)

/* Cornerman's tool, with the kit that its integration.json names */
bookSign: procedure
  use arg kit, kind, draft, secrets, plugins, work
  packages=kit~left(kit~lastPos("/")-1); rp=.array~of(kit); lp=""
  do l over deskRead(kit"/integration.json")~makeArray("0a"x)
    l=l~strip
    if l~pos('"${REPO_ROOT}/packages/')==1 then do; parse var l '"${REPO_ROOT}/packages' t '"'; rp~append(packages||t); end
    if l~pos('"LD_LIBRARY_PATH"')==1 then do; parse var l ':' '"' v '"'; lp=v~changeStr('${REPO_ROOT}/packages', packages); end
  end
  rexx=deskRun(.array~of("readlink", "-f", deskRun(.array~of("sh", "-c", "command -v rexx"))["lines"][1]))["lines"][1]
  rp~append(rexx~left(rexx~lastPos("/")-1)); old=value("LD_LIBRARY_PATH",,"ENVIRONMENT"); if old\=="" then lp=lp":"old
  bridge=""; do d over rp; if d~pos("/oorexx_crypto_v")>0 then bridge=d~left(d~lastPos("/"))"native/openssl_direct.bridge.json"; end
  conf=work"/book.conf"; call deskWrite conf, "secrets="secrets||"0a"x"plugins="plugins||"0a"x"logs="work||"0a"x"cryptobridge="bridge||"0a"x
  r=deskRun(.array~of("env", "REXX_PATH="rp~makeString("L", ":"), "LD_LIBRARY_PATH="lp, rexx, kit"/cornerman.rex", "book", "sign", kind, draft, "--config", conf))
  do l over r["lines"]; if l~pos("book" kind)>0 then say "    " deskPlain(l, 200); end
  if r["rc"]\==0 then do l over r["errors"]~section(1, 6); say "    " deskPlain(l, 200); end
  return r["rc"]==0
::requires "SigningDesk.cls"
