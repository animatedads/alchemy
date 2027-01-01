/* deskweb.rex - the web server and FTP of a sysplex while one system loses its power. One client asks without a pause when one system lives, two when both do: a page takes HTTPD nine million instructions, one second, and more
   than two at a time only starve one another, as MVS gives the processor to the first task that wants it.   Started by desk3270.sh with TEST=deskweb
   Architecture: Tom Dyer. Code: Claude (Opus 5.6), 29 December 2026 */
numeric digits 20
parse arg . volumes room orders; c=.stream~new(room"/jobcard.txt")~arrayin~makestring("L"," "); parse var c "USER=" user "," ; parse var c "PASSWORD=" word .; user=user~word(1); parse var word word ","
desk=.stream~new(orders); desk~open("write append"); bad=0
call check up(8081,120),"HTTPD of TK5R answers at its own port 8081"; call check up(8082,120),"HTTPD of TK5S answers at 8082"
call many 30,0,2; call check good=30,"the common port 8080:" good "of 30 pages," shown
do p over .array~of(2122,2123,2121); call check ftp(p),"FTP at" p": logon, directory over a second connection" why; end; call tell "look"
call tell "pull S"; call many 0,45,2; call check good>15 & failed<=1,"TK5S is dead:" good "pages in 45 s," failed "requests broken off or without an answer," shown
call check \up(8082,1),"8082 is closed"; call many 20,0; call check good=20,"after that nobody notices:" good "of 20"; call check ftp(2121),"FTP at the common port" why
call tell "load S"; call many 0,60; call check failed=0,"while TK5S is loaded:" good "pages," failed "failed," shown
call check up(8082,240),"TK5S serves again at 8082"; call many 0,90; call check failed<=1,"its first minute and a half, a page may take 30 seconds then:" good "pages," failed "failed," shown; call many 30,0,2; call check good=30,"the common port:" good "of 30," shown; call tell "look"; call SysSleep 1
call tell "end"; say word("PASS FAIL",1+(bad>0)); exit bad>0
tell: say time() "desk:" arg(1); desk~lineout(arg(1)); desk~flush; return
check: use arg ok,text; say time() word("NOT-SO ok",1+ok) text; if \ok then bad=bad+1; return
up: procedure; use arg p,s; e=time("F")+s*1000000; do until time("F")>e; q=.Page~new(p); do until q~done; call SysSleep 0.02; q~go; end; if q~good then return .true; call SysSleep 0.5; end; return .false
/* so many pages, or so many seconds; so many at a time */
many: procedure expose good failed shown; use arg n,s,together=1; good=0; failed=0; t=.array~new; e=time("F")+s*1000000; q=.array~new; asked=0
  do forever
    do while q~items<together & (asked<n | time("F")<e); q~append(.Page~new(8080)); asked=asked+1; end; if q~items=0 then leave
    do x over q~copy; x~go; if x~done then do; q~removeItem(x); if x~good then do; good=good+1; t~append(x~took); end; else do; failed=failed+1; say time() "   " x~why; end; end; end; call SysSleep 0.01
  end; t=t~sortWith(.NumericComparator~new); if t~items=0 then shown="no page"; else shown="half of them in" t[(t~items+1)%2]/1000 "s, the slowest" t[t~items]/1000 "s"; return
ftp: procedure expose user word why; use arg p; c=.Socket~new; why=""; if c~connect(.InetAddress~new("127.0.0.1",p))<0 then do; why="no connection"; return .false; end
  if \say2(c,"","220") then return .false; if \say2(c,"USER" user,"331") then return .false; if \say2(c,"PASS" word,"230") then return .false; if \say2(c,"PASV","227") then return .false
  parse var last "(" . "," . "," . "," . "," h "," l ")"; d=.Socket~new; if d~connect(.InetAddress~new("127.0.0.1",h*256+l))<0 then do; why="no data connection at" h*256+l; return .false; end
  ok=say2(c,"LIST","1"); got=""; do forever; x=hear(d,20); if x=="" then leave; got=got||x; end; d~close; if ok then ok=say2(c,"","226"); why="(" || got~makearray("0a"x)~items "lines at port" h*256+l")"; r=say2(c,"QUIT","2"); c~close; return ok & got\==""
say2: procedure expose why last; use arg c,text,want; if text\=="" then c~send(text||"0d0a"x); last=""; do 20 until last~right(1)=="0a"x; x=hear(c,30); if x=="" then leave; last=last||x; end; if last~left(want~length)==want then return .true; why=text~word(1) "->" last~left(60)~translate(" ","0d0a"x); return .false
hear: procedure; use arg c,s; if c~select(.array~of(c),.array~new,.array~new,s)<1 then return ""; x=c~recv(8192); if x==.nil then return ""; return x
::class Page
::attribute done get
::attribute good get
::attribute took get
::attribute why get
::method init; expose s t done good why data; use arg p; done=.false; good=.false; why=""; data=""; t=time("F"); s=.Socket~new; if s~connect(.InetAddress~new("127.0.0.1",p))<0 then do; done=.true; why="refused"; return; end; s~send("GET / HTTP/1.0"||"0d0a0d0a"x)
::method go; expose s t done good why data took; if done then return
  if s~select(.array~of(s),.array~new,.array~new,0)>0 then do; x=s~recv(8192); if x==.nil then x=""; data=data||x
    if x=="" then do; done=.true; took=(time("F")-t)%1000; good=data~word(2)=200 & data~pos("0d0a0d0a"x)>0; if \good then why="broken off after" data~length "bytes"; s~close; end; end
  else if time("F")-t>30000000 then do; done=.true; why="no answer for 30 s," data~length "bytes"; s~close; end
::options digits 20
::requires "socket.cls"
