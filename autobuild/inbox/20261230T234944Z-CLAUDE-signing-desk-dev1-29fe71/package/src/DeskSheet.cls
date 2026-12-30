/* DeskSheet.cls -- the sheet: what Tom signs, once, for one node.  Written by the desk on his PC, read by apply.rex on the node.
 * oorexx_signing_desk v0.1-dev1.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 31 Dec 2026.
 *
 *   RASEN-FALCON-SIGNING-SHEET 1
 *   node newyork1
 *   serial 7                             one more than the last for this node; a node takes no sheet twice and none that is older
 *   signed 2026-12-31T00:10:00Z
 *   expires 2027-01-14T00:10:00Z
 *   core 0.1-dev44                       the Cornerman that it was signed for; a node with an older one refuses it
 *   estate <commit of main that the files were read from>
 *   plugins 2                            the lines that follow are the whole plugins.book; "plugins keep": it stays as it is
 *   PLUGIN id=rules version=0.1-dev27 manifest=<sha256> dir=rules-0.1-dev27 default=ON
 *   BOOK kind=wlu sha256=<sha256>        a draft of another book, books/wlu.draft in the bundle
 *   FILE sha256=<sha256> name=<name>     Tom approves exactly this file
 *   END
 *
 * The signature is OpenSSH's (ssh-keygen -Y sign, namespace rasenfalcon-signing), in a file beside it.  A sheet is read as hostile
 * text even when its signature is good: a line that is not one of these refuses the whole. */
::class DeskSheet public
::constant NAMESPACE "rasenfalcon-signing"
::constant HEADER "RASEN-FALCON-SIGNING-SHEET 1"
::constant DAYS 14
::method module_version class
  return "0.1-dev1"
::method module_lastChanged class
  return "2026-12-31"
::attribute node
::attribute serial
::attribute signed
::attribute expires
::attribute core
::attribute estate
::attribute keep                         /* .true: plugins.book stays as it is */
::attribute plugins get                  /* array of directories id version manifest dir default */
::attribute books get                    /* array of directories kind sha256 */
::attribute files get                    /* array of directories sha256 name */
::method init
  expose node serial signed expires core estate keep plugins books files
  use strict arg node="", serial=0, core="", estate=""
  plugins=.array~new; books=.array~new; files=.array~new; keep=.true
  now=.DateTime~new~toUtcTime; signed=now~isoDate~left(19)"Z"; expires=now~addDays(self~DAYS)~isoDate~left(19)"Z"
::method text
  expose node serial signed expires core estate keep plugins books files
  t=.array~of(self~HEADER, "node" node, "serial" serial, "signed" signed, "expires" expires, "core" core, "estate" estate)
  if keep then t~append("plugins keep"); else t~append("plugins" plugins~items)
  do p over plugins; t~append(self~line(p)); end
  do g over books; t~append("BOOK kind="g["kind"] "sha256="g["sha256"]); end
  do f over files; t~append("FILE sha256="f["sha256"] "name="f["name"]); end
  t~append("END")
  return t~makeString("L", "0a"x)"0a"x
::method line class                        /* as Cornerman's plugins.book has it */
  use strict arg p
  return "PLUGIN id="p["id"] "version="p["version"] "manifest="p["manifest"] "dir="p["dir"] "default="p["default"]
::method line
  use strict arg p
  return self~class~line(p)
/* a sheet, or a string that says what is wrong */
::method read class
  use strict arg text
  if text~length>262144 then return "longer than 256 KiB"
  if text~verify(xrange("20"x, "7e"x)"0a"x)>0 then return "a character that does not belong in a sheet"
  if text~right(1)\=="0a"x then return "it does not end with a line end"
  l=text~makeArray("0a"x); s=self~new
  if l~items<9 then return "too short"
  if l[1]\==self~HEADER then return "it is not a signing sheet"
  if l[l~items]\=="END" then return "it has no END"
  want=.array~of("node", "serial", "signed", "expires", "core", "estate", "plugins")
  v=.directory~new
  do i=1 to 7
    if l[i+1]~words\=2 | l[i+1]~space\==l[i+1] | l[i+1]~word(1)\==want[i] then return "line" i+1 "is not" want[i]
    v[want[i]]=l[i+1]~word(2)
  end
  if \deskName(v["node"], 1, 40) then return "the node is not a name"
  if \deskCount(v["serial"]) then return "the serial is not a number"
  do k over .array~of("signed", "expires"); if \deskTime(v[k]) then return k "is not a time"; end
  if \deskName(v["core"], 1, 32) then return "the core is not a version"
  if v["estate"]~verify("0123456789abcdef")>0 then return "the estate is not a commit"
  s~node=v["node"]; s~serial=v["serial"]; s~signed=v["signed"]; s~expires=v["expires"]; s~core=v["core"]; s~estate=v["estate"]
  s~keep=(v["plugins"]=="keep"); if \s~keep then if v["plugins"]\=="0" & \deskCount(v["plugins"]) then return "the number of plugins is not one"
  ids=.directory~new
  do i=9 to l~items-1
    k=l[i]~word(1); d=deskFields(l[i]~subword(2)); if d~isA(.string) then return "line" i":" d
    select
      when k=="PLUGIN" then do
        if self~line(d)\==l[i] then return "line" i "is not a PLUGIN line"
        if \deskName(d["id"], 2, 16) | \deskName(d["version"], 1, 32) | \deskName(d["dir"], 1, 64) | \deskDigest(d["manifest"]) then return "line" i "has a value out of its form"
        if d["default"]\=="ON" & d["default"]\=="OFF" then return "line" i": default is not ON or OFF"
        if ids~hasIndex(d["id"]) then return "line" i":" d["id"] "is there twice"
        ids[d["id"]]=1; s~plugins~append(d)
      end
      when k=="BOOK" then do
        if l[i]\=="BOOK kind="d["kind"] "sha256="d["sha256"] | wordpos(d["kind"], "zone services wlu")=0 | \deskDigest(d["sha256"]) then return "line" i "is not a BOOK line"
        do b over s~books; if b["kind"]==d["kind"] then return "line" i":" d["kind"] "is there twice"; end
        s~books~append(d)
      end
      when k=="FILE" then do
        if l[i]\=="FILE sha256="d["sha256"] "name="d["name"] | \deskDigest(d["sha256"]) | \deskName(d["name"], 1, 100) then return "line" i "is not a FILE line"
        s~files~append(d)
      end
      otherwise return "line" i "is of no known kind"
    end
  end
  if s~keep then do; if s~plugins~items>0 then return "plugins although the book is to stay"; end
  else if s~plugins~items\=v["plugins"] then return "it says" v["plugins"] "plugins and has" s~plugins~items
  return s
::routine deskFields
  use strict arg text
  d=.directory~new
  do w over text~makeArray(" ")
    parse var w k "=" x
    if k=="" | x=="" then return "a field is not NAME=VALUE"
    if d~hasIndex(k) then return k "is there twice"
    d[k]=x
  end
  do k over .array~of("id", "version", "manifest", "dir", "default", "kind", "sha256", "name"); if \d~hasIndex(k) then d[k]=""; end
  return d
::routine deskDigest public
  use strict arg s
  return s~length=64 & s~verify("0123456789abcdef")=0
::routine deskCount public
  use strict arg s
  return s~length>0 & s~length<10 & s~verify("0123456789")=0 & s~left(1)\=="0"
::routine deskTime public                  /* 2026-12-31T00:10:00Z, so that two times compare as text */
  use strict arg s
  return s~length=20 & s~translate("9999999999", "0123456789")=="9999-99-99T99:99:99Z"
::requires "DeskPlugin.cls"
