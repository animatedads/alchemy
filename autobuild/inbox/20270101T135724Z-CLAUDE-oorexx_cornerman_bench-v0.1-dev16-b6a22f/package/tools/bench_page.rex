/* bench_page.rex - the bench with its page on your own computer, for your own programs.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 25 December 2026.
 *   rexx tools/bench_page.rex [PORT] [FOLDER]        see run_page.sh, which sets the path
 * It answers on 127.0.0.1 only.  The address it prints ends in a key, new at every start; without it the tools answer nothing.
 * A request must name 127.0.0.1 or localhost as its host, so that no page from elsewhere can reach the bench by a trick
 * with names.  In Cornerman the same page will go through the core's door; this program is then not needed.           */
parse arg port folder .
if port=="" then port=7480
if folder=="" then folder=value("HOME",,"ENVIRONMENT")"/.cornerman-bench"
if \port~datatype("W") then do; say "usage: bench_page.rex [PORT] [FOLDER]"; exit 2; end
here=filespec("location",.context~package~name)~strip("T","/"); root=filespec("location",here)~strip("T","/")
call SysMkDir folder; call SysMkDir folder"/logs"
r=.stream~new("/dev/urandom"); r~open("read"); key=r~charin(,16)~c2x~lower; r~close
log=.BenchLog~new(.BenchLogFile~new("bench-file",folder"/logs/bench.log"))
config=value("BENCH_CONFIG",,"ENVIRONMENT")
if config\=="" then c=.BenchHome~read(config)
else c=.directory~new
if c["zone"]==.nil then c["zone"]="OWN"
if c["bench.places"]==.nil then do; c["bench.places"]="BenchOwnPlaces.cls BenchOwnPlaces 2"; c["bench.test"]="1"; end
if c["bench.libraries"]==.nil then c["bench.libraries"]=.BenchLibraries~ALL
if c["bench.engines"]==.nil then c["bench.engines"]="c objc pl1 cpp asm"       /* your own computer: C++ too, with its caution */
service=.BenchHome~built(c,.BenchStore~new(folder"/sessions"),log)
server=.BenchPageServer~new(service,root"/page",key,port)
if \server~listen then do; say "port" port "is taken"; exit 1; end
say "Cornerman Bench: http://127.0.0.1:"port"/#"key
say "Your sessions are in" folder". End with Ctrl-C."
server~serve
exit 0

::requires "BenchHome.cls"
::requires "BenchStore.cls"
::requires "BenchJsonText.cls"
::requires "json.cls"
::requires "rxsock" LIBRARY

::class BenchPageServer public
::constant module_version "0.1-dev16"
::constant module_lastChanged "2026-12-25"
::constant MOST 700000                     /* bytes of one request */
::method init
  expose service pages key at count
  use strict arg service,folder,key,at
  pages=.directory~new; count=0
  do f over .array~of("bench.html text/html","bench.css text/css","bench.js text/javascript")
    parse var f name kind
    s=.stream~new(folder"/"name); s~open("read"); pages[name]=.array~of(kind"; charset=utf-8",s~charin(1,s~chars)); s~close
  end
::method listen
  expose sock at
  sock=SockSocket("AF_INET","SOCK_STREAM","IPPROTO_TCP")
  on=1; call SockSetSockOpt sock,"SOL_SOCKET","SO_REUSEADDR",on
  a.family="AF_INET"; a.port=at           /* not a variable named port: a.port would take its value as the tail */; a.addr="127.0.0.1"
  if SockBind(sock,"a.")\=0 then return .false
  return (SockListen(sock,20)=0)
::method serve unguarded                   /* it never ends, so it must not hold the object */
  expose sock
  do forever
    from=SockAccept(sock)
    if from>=0 then self~start("answer",from)
  end
::method newId guarded
  expose count
  count=count+1
  return "page-"time("S")"-"date("B")"-"count
::method answer unguarded
  expose service pages key at
  use strict arg from
  signal on syntax name broken
  signal on halt name broken
  got=""; body=""
  do until got~pos("0d0a0d0a"x)>0
    if SockRecv(from,"part",65536)<=0 then do; call SockClose from; return 0; end
    got=got||part
    if got~length>self~MOST then do; call SockClose from; return 0; end
  end
  parse var got head "0d0a0d0a"x body
  parse var head verb path . "0d0a"x fields
  f=.directory~new
  do l over fields~makearray("0d0a"x); parse var l n ":" v; f[n~strip~lower]=v~strip; end
  host=f["host"]
  if host\=="127.0.0.1:"at & host\=="localhost:"at then return self~say(from,"403 Forbidden","text/plain","wrong host")
  if verb=="GET" then do
    name=path~strip("L","/"); if name=="" then name="bench.html"
    if pages[name]==.nil then return self~say(from,"404 Not Found","text/plain","no such page")
    return self~say(from,"200 OK",pages[name][1],pages[name][2])
  end
  if verb\=="POST" | path~left(6)\=="/call/" then return self~say(from,"404 Not Found","text/plain","no such page")
  if f["x-bench-key"]\==key then return self~say(from,"403 Forbidden","text/plain","the key is missing or old; use the address that bench_page printed")
  many=f["content-length"]
  if many==.nil then many=0
  if \many~datatype("W") | many>self~MOST then return self~say(from,"413 Content Too Large","text/plain","too large")
  do while body~length<many
    if SockRecv(from,"part",65536)<=0 then leave
    body=body||part
  end
  q=.directory~new; a=.directory~new
  given=.json~fromJson(body)
  if \given~isA(.MapCollection) then raise syntax 93.900 array("not an object")
  do k over given~allIndexes; if given[k]\==.nil then a[k]=given[k]~string; end
  q["tenant"]="own"; q["requestId"]=self~newId; q["tool"]=path~substr(7); q["arguments"]=a
  r=service~call(q); o=.directory~new
  if r["ok"] then t='{"ok":true,"result":'benchJson(r["result"])"}"
  else do
    e=r["error"]; if e["line"]\==.nil then o["line"]=e["line"]
    o["code"]=e["code"]; o["detail"]=e["detail"]; t='{"ok":false,"error":'benchJson(o)"}"
  end
  return self~say(from,"200 OK","application/json",t)
  broken:
  return self~say(from,"400 Bad Request","text/plain","the request could not be read")
::method say private unguarded
  use strict arg to,status,kind,body
  signal on syntax name gone
  crlf="0d0a"x
  x="HTTP/1.1" status||crlf"Content-Type:" kind||crlf"Content-Length:" body~length||crlf"Connection: close"crlf||,
    "Cache-Control: no-store"crlf"X-Content-Type-Options: nosniff"crlf"Referrer-Policy: no-referrer"crlf||,
    "Content-Security-Policy: default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'"crlf||crlf||body
  do while x\==""
    n=SockSend(to,x)
    if n<=0 then leave
    x=x~substr(n+1)
  end
  gone:
  call SockClose to
  return 0
