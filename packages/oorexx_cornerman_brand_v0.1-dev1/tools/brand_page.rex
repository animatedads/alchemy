/* brand_page.rex - Brand with its page on your own computer.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2), 29 December 2026.
 *   rexx tools/brand_page.rex [PORT] [FOLDER]        see run_page.sh, which sets the path
 * It answers on 127.0.0.1 only.  The address that it prints ends in a key, new at every start; without it the tools answer nothing.
 * The server class is the cage builder's (Claude (Opus 5.6)), with two calls more for the person.  In Cornerman the same page goes through the core's door, and this program is not needed. */
parse arg port folder .; if port == "" then port = 7491; if folder == "" then folder = value("HOME", , "ENVIRONMENT")"/.cornerman-brand"; if \port~datatype("W") then do; say "usage: brand_page.rex [PORT] [FOLDER]"; exit 2; end
here = filespec("location", .context~package~name)~strip("T", "/"); root = filespec("location", here)~strip("T", "/")
r = .stream~new("/dev/urandom"); r~open("read"); key = r~charIn(, 16)~c2x~lower; r~close
server = .BrandPageServer~new(.BrandService~new(.BrandFiles~new(folder"/brands"), root), root"/plugin/brand", key, port); if \server~listen then do; say "port" port "is taken"; exit 1; end
say "Brand: http://127.0.0.1:"port"/#"key; say "Your brands are kept in" folder". End with Ctrl-C."; server~serve
exit 0
::requires "BrandService.cls"
::requires "json.cls"
::requires "rxsock" LIBRARY

::class BrandPageServer public
::constant module_version "0.1-dev1"
::constant module_lastChanged "2026-12-29"
::constant MOST 700000                     /* bytes of one request */
::method init
  expose service pages key at count
  use strict arg service,folder,key,at
  pages=.directory~new; count=0
  do f over .array~of("brand.html text/html","brand.css text/css","brand.js text/javascript")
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
    name=path~strip("L","/"); if name=="" then name="brand.html"
    if pages[name]==.nil then return self~say(from,"404 Not Found","text/plain","no such page")
    return self~say(from,"200 OK",pages[name][1],pages[name][2])
  end
  person=(path~left(8)=="/person/")       /* the person at this computer: what an LLM has no tool for (B2) */
  if verb\=="POST" | (path~left(6)\=="/call/" & \person) then return self~say(from,"404 Not Found","text/plain","no such page")
  if f["x-brand-key"]\==key then return self~say(from,"403 Forbidden","text/plain","the key is missing or old; use the address that brand_page printed")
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
  q["tenant"]="own"; q["tool"]=path~substr(7); q["arguments"]=a; o=.directory~new
  if person then do
    if path=="/person/answer" then r=service~answer("own",a["id"]~string,a["answer"]~string=="yes")
    else do; r=.directory~new; r["ok"]=1; w=.directory~new; w["waiting"]=service~waiting("own"); r["result"]=w; end
  end
  else r=service~call(q)
  if r["ok"] then t='{"ok":true,"result":'.BrandJson~of(r["result"])"}"
  else do
    e=r["error"]; o["code"]=e["code"]; o["detail"]=e["detail"]; t='{"ok":false,"error":'.BrandJson~of(o)"}"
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
