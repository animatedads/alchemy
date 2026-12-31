/* hostile.rex - scripts that try to hang or to crash pac.cls. Each must end  */
/* in an answer or in a PAC- error, within the limit of 10 seconds and a bit. */
bad = 0; n = 0
call t "200 functions deep", chain(200, 1)
call t "201 functions", chain(201, 1)
call t "calls doubling", chain(150, 2)
call t "5000 brackets", fn("return " || "("~copies(5000) || "1" || ")"~copies(5000))
call t "5000 blocks", fn("{"~copies(5000) || "}"~copies(5000))
call t "5000 else if", fn("if (host == 'z') return 'A';" || "else if (host == 'z') return 'A';"~copies(5000) || "return 'DIRECT';")
call t "20000 ||", fn("if (" || "host=='z'||"~copies(20000) || "false) return 'A'; return 'DIRECT';")
call t "nested repeats", fn("if (/^((((a*)*)*)*)*$/.test('" || "a"~copies(3000) || "!')) return 'A'; return 'DIRECT';")
call t "regex load bomb", "var r = /" || "(?:"~copies(15) || "){255}"~copies(15) || "/; " || fn("return 'DIRECT';")
call t "memory", fn("var a=[]; var s='ab'; for (var i=0;i<14;i++) s+=s; for (var j=0;j<1000000;j++) a=[a,s+j]; return 'DIRECT';")
call t "list in list", fn("var a=[]; for (var j=0;j<900000;j++) a=[a]; return 'DIRECT';")
call t "glob", fn("var s='a'; for (var i=0;i<12;i++) s+=s; for (var j=0;j<100000;j++) shExpMatch(s,'*aaaaaaaaaaaaaaaaaaaab*'); return 'DIRECT';")
call t "nested for", fn("for (var i=0;i<9999;i++) for (var j=0;j<9999;j++) {} return 'DIRECT';")
call t "1 MB of [", "["~copies(1000000)
call t "nothing", ""
call t "while in while", fn("var a=0; while(a<999){var b=0; while(b<999){var c=0; while(c<999) c++; b++;} a++;} return 'DIRECT';")
call t "while, longer string", fn("var s='x'; while(true){s+=s; if(s=='') break;} return 'DIRECT';")
call t "while(true) in try", fn("try{while(true){if(host=='z')break;}}catch(e){} return 'DIRECT';")
call t "while fills array", fn("var a=[]; while(a.length<999){var i=0; while(i<999){a.push(i);i++;} } return 'DIRECT';")
say "HOSTILE" n "scripts," bad "bad"
exit bad > 0

t:
  use arg what, source
  n += 1
  call time "R"
  r = .PacTry~run(source, "http://www.example.org/", "www.example.org")
  used = time("E")
  ok = (used < 15)
  if \r[1] then if \r[2]~abbrev("PAC-") then ok = .false
  if \ok then bad += 1
  say "  " || word("BAD ok", ok + 1)~left(4) what~left(20) used~format(3, 2)"s" r[2]~left(60)
  return
fn: return "function FindProxyForURL(url, host) {" || arg(1) || "}"
chain: procedure
  use arg k, times
  s = "function FindProxyForURL(url, host) { f1(); return 'DIRECT'; }"
  do i = 1 to k - 2
    s ||= "function f" || i || "() {" || ("f" || (i + 1) || "();")~copies(times) || "}"
  end
  return s || "function f" || i || "() {}"
::requires "lib.cls"
