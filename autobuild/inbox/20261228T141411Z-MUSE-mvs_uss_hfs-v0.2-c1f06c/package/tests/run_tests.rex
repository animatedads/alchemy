/* Fake USS tests. Architecture: Tom Dyer. Code: Muse. */
bad=0; n=0
fs=.UssFs~new
call ck fs~get("/etc/hosts")~pos("mvs")>0,"seed etc/hosts"
call ck fs~list("/")~hasItem("etc"),"root list"
call ck fs~mkdir("/home/tom/work")~left(2)="OK","mkdir"
call ck fs~mkdir("/home/tom/work")~pos("EEXIST")>0,"mkdir exists named"
call ck fs~mkdir("/nope/x")~pos("ENOENT")>0,"mkdir parent named"
fs~put("/home/tom/work/a.txt","hello"||"0A"x||"world"||"0A"x)
call ck fs~get("/home/tom/work/a.txt")~pos("world")>0,"put/get"
call ck fs~get("/home/tom/hosts")~pos("localhost")>0,"symlink follow"
call ck fs~stat("/home/tom/hosts")["kind"]="link","stat link not followed"
call ck fs~norm("../etc", "/home/tom")="/home/etc","norm dotdot"
call ck fs~norm("/a/./b/../c")="/a/c","norm dots"
fs~chmod("/home/tom/work/a.txt","600"); fs~chown("/home/tom/work/a.txt","tom")
fs~user="mallory"
call ck fs~get("/home/tom/work/a.txt")=.nil,"permission denied other"
fs~user="tom"; call ck fs~get("/home/tom/work/a.txt")\=.nil,"owner read"
fs~user="root"
call ck fs~rm("/home/tom/work")~pos("ENOTEMPTY")>0,"rm nonempty named"
call ck fs~copy("/etc/hosts","/tmp/hosts.copy")~left(2)="OK","cp"
call ck fs~move("/tmp/hosts.copy","/tmp/hosts.moved")~left(2)="OK","mv"
call ck fs~longList("/etc")~makestring("L"," ")~pos("hosts")>0,"long list"
link=.UssLink~new(fs)
call ck link~request("LIST /etc")~pos("hosts")>0,"protocol LIST"
call ck link~request("STAT /etc/hosts")~pos("kind=file")>0,"protocol STAT"
hex="hi there"~c2x
call ck link~request("PUT /tmp/x.txt" hex)~left(2)="OK","protocol PUT hex"
call ck link~request("GET /tmp/x.txt")~pos(hex)>0,"protocol GET hex"
call ck link~request("FROB /etc")~pos("EINVAL")>0,"protocol unknown named"
link~flap
call ck link~request("LIST /etc")~pos("USS-IO-TIMEOUT")>0,"link flap IO timeout named"
link~heal; call ck link~request("LIST /etc")~left(2)="OK","link heal"
eb=.Ebcdic~toEbcdic("LIST /etc [x]","1047")
call ck .Ebcdic~fromEbcdic(eb,"1047")="LIST /etc [x]","ebcdic 1047 roundtrip"
call ck .Ebcdic~fromEbcdic(eb,"037")\="LIST /etc [x]","ebcdic 037 brackets mangle"
call ck .Ebcdic~toEbcdic("[","1047")="AD"x & .Ebcdic~toEbcdic("[","037")="BA"x,"bracket codepoints"
sh=.UssShell~new(fs,link)
call ck sh~exec("pwd")="/home/tom","shell pwd"
sh~exec("mkdir proj"); sh~exec("cd proj"); call ck sh~exec("pwd")="/home/tom/proj","shell cd relative"
sh~exec("echo hello > a.txt"); sh~exec("echo world >> a.txt")
call ck sh~exec("cat a.txt")="hello"||"0A"x||"world","shell redirect append cat"
call ck sh~exec("ls")="a.txt","shell ls"
call ck sh~exec("ls -l")~pos("a.txt")>0,"shell ls -l"
call ck sh~exec("grep world a.txt")="world","shell grep"
call ck sh~exec("head -1 a.txt")="hello","shell head"
call ck sh~exec("tail -1 a.txt")="world","shell tail"
call ck sh~exec("wc a.txt")~word(1)=2,"shell wc"
sh~exec("cp a.txt b.txt"); call ck sh~exec("cat b.txt")~pos("hello")>0,"shell cp"
sh~exec("mv b.txt c.txt"); call ck sh~exec("ls")~pos("c.txt")>0,"shell mv"
sh~exec("rm c.txt"); call ck sh~exec("ls")\="c.txt","shell rm"
call ck sh~exec("frobnicate")~pos("not modelled")>0,"shell unknown named not modelled"
call ck sh~exec("cat /etc/motd")~pos("1968")>0,"shell cat motd"
link~flap; call ck sh~exec("ls")~pos("USS-IO-TIMEOUT")>0,"shell link flap timeout"
link~heal
svc=.UssService~new(fs)
j=svc~render("json","list","/etc")
x=svc~render("xml","list","/etc")
call ck j~pos('"service":"uss.list"')>0 & j~pos("hosts")>0,"json list"
call ck x~pos('<response')>0 & x~pos("hosts")>0,"xml list same service"
call ck svc~render("json","get","/nope")~pos("USS-ENOENT")>0,"json error named"
call ck svc~render("xml","get","/nope")~pos("USS-ENOENT")>0,"xml error identical"
svc~render("json","put","/tmp/svc.txt","data")
call ck svc~render("xml","get","/tmp/svc.txt")~pos("data")>0,"json put xml get equivalence"
call ck svc~render("json","stat","/etc/hosts")~pos('"kind":"file"')>0,"json stat"
r=.UssRouter~new(link)
call ck r~route("/")="UFSD" & r~route("/www/index.html")="UFSD","UFSD owns / and /www"
call ck r~route("/etc/hosts")="OFFWORLD","offworld owns rest"
call ck r~request("LIST /www")~pos("USS-UFSD-UNLINKED")>0,"UFSD unlinked named not faked"
call ck r~request("LIST /etc")~pos("hosts")>0,"router offworld list"
say n "checks," bad "failed"
if bad>0 then exit 1
say "ALL PASS"; exit 0
ck: parse arg cond,label; n+=1
  if cond\=.true & cond\=1 then do; bad+=1; say "FAIL" label; end
  return
::requires "Uss.cls"
