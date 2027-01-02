/* test_url.rex. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 23 Dec 2026. */
n = 0
do t over .array~of( -
  .array~of("http://a.test/x/y.html", "../z.css", "http://a.test/z.css"), -
  .array~of("http://a.test/x/y.html", "z.css?a=../b", "http://a.test/x/z.css?a=../b"), -
  .array~of("http://a.test/x/y.html?q=1/2", "?r=2", "http://a.test/x/y.html?r=2"), -
  .array~of("https://a.test:8443/x/", "/p/", "https://a.test:8443/p/"), -
  .array~of("https://a.test/x", "//b.test/q", "https://b.test/q"), -
  .array~of("https://a.test/x", "http://b.test", "http://b.test/"), -
  .array~of("https://a.test/x", "mailto:me@b.test", "mailto:me@b.test"), -
  .array~of("https://a.test/x", "a:b/c", "a:b/c"), -
  .array~of("https://a.test/a/b/", "../../../c", "https://a.test/c"), -
  .array~of("pages/one.html", "two.html", "pages/two.html"), -
  .array~of("https://a.test/x?u=http://b.test/", "y", "https://a.test/y"))
  n = n + 1
  call check "UR" || n~right(2, "0"), .WebUrl~resolve(t[1], t[2]), t[3]
end
do t over .array~of( -
  .array~of("http://good.test@evil.test/", "@"), .array~of("http://good.test\@evil.test/", "good.test"), .array~of("HTTP://GOOD.test./", "good.test"), -
  .array~of("http://good.test:99999/", "@"), .array~of("http://good.test:80x/", "@"), .array~of("http://good.test?x=/y@z", "good.test"))
  n = n + 1
  call check "UR" || n, .WebUrl~parseURL(t[1])["host"], t[2]
end
p = .WebUrl~parseURL("http://a.test/x" || "0d0a"x || "X-Injected: 1")
call check "UR18", p["path"]~verify("0d0a20"x, "M"), 0
call check "UR19", .WebUrl~sameOrigin("https://a.test/", "https://a.test:443/x") .WebUrl~sameOrigin("https://a.test/", "http://a.test/"), "1 0"
/* against Node: base and reference in hexadecimal, then the address that Node makes of them */
parse source . . me
n = 19
bad = 0
do line over .stream~new(left(me, lastpos("/", me~translate("/", "\"))) || "url_cases.txt")~arrayIn
  parse var line base ref want
  if ref == "-" then ref = ""
  n = n + 1
  got = .WebUrl~resolve(base~x2c, ref~x2c)
  if got == want then iterate
  if want == "http://h.test/^" | want == "https://h.test:8443/^" then if got~right(4) == "/%5E" then iterate     /* newer than Node 22 */
  if ref~x2c~pos("efbd8f"x) > 0 then if got == ref~x2c then iterate          /* a look-alike letter: no address */
  bad = bad + 1
  say "FAIL" ref~x2c "on" base~x2c "got" got "wanted" want
end
if bad > 0 then exit 1
if n < 300 then do
  say "FAIL only" n "checks"
  exit 1
end
do host over .array~of("1.2.3.4.5", "256.1.1.1", "1..2", "08.1", "a%zz", "a b", "a%00", "%ff.test", "xn--é.test")
  n = n + 1
  call check "UR" || n host, .WebHost~ascii(host), ""
end
say "PASS test_url ("n "checks)"
exit 0
check:
  if arg(2) == arg(3) then return
  say arg(1) "FAIL got" arg(2) "wanted" arg(3)
  exit 1
::requires "WebUrl.cls"
