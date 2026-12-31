/* HTTPD (8080) and FTPD (2121) of TK5 come up by themselves: the program X75OFFL of the emulator takes their X'75' to an IBM 3172 with Offload.
   Architecture: Tom Dyer. Code: Claude (Opus 5.6). HTTPD and FTPD: Mike Grossmann (mvslovers). */
::class Overlay public subclass AosOverlay
::method title; return "TCP services: HTTPD and FTPD at every start"
::method configuration; return .array~of("offload 07C0 type=3172-3 connect=services: serve=8080,2121,22000-22200")
::method replies; return .array~of("# message, and what the operator types: COMMND00 of TK5 and COMMND75, which starts X75OFFL","IEA101A R 00,CMD=(00,75)")
::method run
  build=self~build; build~write("x75.card",.array~of("//X JOB","//*")); a=.array~new; address system "rexx '"build~emulator"/guest/mkx75.rex' '"build~path("x75.card")"' '"build~path("x75.jcl")"'" with output using (a); if rc\=0 then build~wrong("mkx75.rex:" a~toString)
  f=.stream~new(build~path("x75.jcl")); x=f~arrayin; f~close; build~submit("AOSX75",x~section(3))
::method check                                             /* a page of HTTPD, fetched as any browser would */
  build=self~build; do 400 until build~said("X75OFFL") & build~said("HTTPD"); build~go(1); end; s=.Socket~new; build~go(200); if s~connect(.InetAddress~new("127.0.0.1",8080))<0 then return self~in("","a listener at port 8080")
  s~send("GET / HTTP/1.0"||"0d0a0d0a"x); t=""; do 600; build~go(1); r=.array~of(s); if s~select(r,.array~new,.array~new,0)>0 then do; p=s~recv(8192); if p==.nil | p=="" then leave; t=t||p; end; end; s~close; return self~in(t~left(200),"200")
::requires "AosBuild.cls"
::requires "socket.cls"
