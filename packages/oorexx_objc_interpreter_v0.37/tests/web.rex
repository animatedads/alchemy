/* web.rex -- programs that ask the web: tests/web, answered by the test server of server.cls, which says what server.py says.
 *  server.py is only for the witness: clang's programs asked it. The output is the kept one; the recording, from memory and
 *  from its file, as a request and in a session gives the same without any server.
 *  rexx tests/web.rex [keep] writes the .expected files anew.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-30. */
parse arg keep; parse source . . me; here = me~left(me~lastPos("/")); n = 0; bad = 0; call SysFileTree here"web/*.m", "f.", "FO"
do i = 1 to f.0
  src = file(f.i); name = f.i~substr(f.i~lastPos("/") + 1); first = src~makeArray("0a"x)[1]; e = .OcEngine~new; e~keepJournal = .true; e~web = .OcTestWeb~new
  r = e~run(src); want = "RETURN"; if first~startsWith("// refuse ") then want = "REFUSE" first~word(3); got = r["outcome"]; if got == "REFUSE" then got = got r["code"]; call check name "ends", got, want
  out = r["output"]; do l over r["log"]; out = out || l || "0a"x; end; if keep == "keep" then do; call SysFileDelete f.i".expected"; call charout f.i".expected", out; call charout f.i".expected"; end; call check name "output", out, file(f.i".expected")
  if first~startsWith("// notes ") then do w over first~subWord(3)~makeArray(" "); hit = 0; do x over r["notes"]; if x[1] == w then hit = 1; end; call check name w, hit, 1; end
  do x over r["notes"]; if wordpos(x[1], "LEAK RETAIN_CYCLE NEVER_RUN DATA_RACE WEB_ANSWERS") > 0 then call check name "told of", x[1] x[3], ""; end
  k = r["recording"]; call check name "again", k~confirm(.OcEngine~new), 1; call check name "from its file", .OcRecording~load(k~freeze)~confirm(.OcEngine~new), 1
  q = .OcRequest~new(src); if r~hasIndex("web") then q~webAnswers = r["web"]; a = .OcRecording~read(ocRun(q~string)); call check name "as a request", a~final["output"], r["output"]
  s = .OcSession~new(src); if r~hasIndex("web") then s~webAnswers = r["web"]; z = s~record; call check name "in a session", z["output"] z["steps"], r["output"] r["steps"]
end
/* without a web; other answers; a web of texts; the folder */
src = '#import <Foundation/Foundation.h>' || "0a"x || 'int main(void) { NSURLResponse *r = nil; NSError *e = nil; NSData *d = [NSURLConnection sendSynchronousRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"http://shop.example/price?of=tea"]] returningResponse:&r error:&e]; if (!d) printf("%ld %s", (long)e.code, e.localizedDescription.UTF8String); else printf("%ld %s", (long)((NSHTTPURLResponse *)r).statusCode, [[[NSString alloc] initWithData:d encoding:4] UTF8String]); return 0; }'
e = .OcEngine~new; r = e~run(src); hit = 0; do x over r["notes"]; if x[1] == "WEB" then hit = 1; end; call check "offline", hit r["output"], "1 -1009 The Internet connection appears to be offline."
e = .OcEngine~new; e~web = .OcHostWeb~new~~add("http://shop.example/price", "2.35"); r = e~run(src); call check "a text", r["output"], "200 2.35"
e = .OcEngine~new; e~webAnswers = r["web"]; r2 = e~run(src~changeStr("tea", "jam")); hit = 0; do x over r2["notes"]; if x[1] == "WEB_ANSWERS" then hit = 1; end; call check "the answers of another run", hit r2["output"]~word(1), "1 -1009"
e = .OcEngine~new; e~web = .OcHostWeb~new~~add("http://shop.example/price?of=tea", .array~of(503, .array~new, "shut")); call check "a status", e~run(src)["output"], "503 shut"
e = .OcEngine~new; e~web = .OcHostWeb~new~~add("http://shop.example/*", "any"); call check "all that begin so", e~run(src)["output"], "200 any"
e = .OcEngine~new; e~web = .OcHostWeb~new~~add("http://shop.example/other", "x"); call check "another page", e~run(src)["output"], "404 not found"
e = .OcEngine~new; e~web = .OcHostWeb~new~~add("http://else.example/", "x"); call check "another server", e~run(src)["output"]~word(1), "-1003"
e = .OcEngine~new; e~web = .OcHostWeb~new~~fails("http://shop.example/price", -1202); call check "an error", e~run(src)["output"], "-1202 The certificate for this server is invalid."
e = .OcEngine~new; e~web = .OcHostFolder~new(here || "web/folder"); call check "a folder", e~run(src~changeStr("price?of=tea", "a.txt"))["output"], "200 from a file" || "0a"x
e = .OcEngine~new; e~web = .OcHostFolder~new(here || "web/folder"); call check "outside of the folder", e~run(src~changeStr("price?of=tea", "../../w1.m"))["output"], "404 not found"
say (n - bad) "of" n "checks of the web right"; exit bad > 0
file: procedure
  parse arg f; t = charin(f, 1, chars(f)); call stream f, "c", "close"; return t
check:
  n = n + 1; if arg(2) \== arg(3) then do; bad = bad + 1; say "WRONG" arg(1) || ": wanted" arg(3) "and got" arg(2); end; return
::requires "OcRun.cls"
::requires "OcHost.cls"
::requires "OcDebug.cls"
::requires "web/server.cls"
