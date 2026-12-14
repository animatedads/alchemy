/* e2e_client.rex -- drive a running captcha server over HTTPS with curl.
 * Real work only (dev7): the run is bootstrapped from stroke material the
 * harness drops in STATE/material/inbox (e2e_material.rex) before start.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
 * usage: rexx e2e_client.rex BASE_URL WORK_DIR SITE_KEY SITE_SECRET */
parse arg base work siteKey siteSecret
fails = 0
nl = "0a"x

/* human lane as a script sees it: no answer anywhere */
c = get(base || "/captcha/human/challenge?account=e2e-human")
parse var c '"challenge":"' challenge '"'
say "human challenge" challenge "has flash list:" (c~pos('"flash"') > 0)
if c~pos('"flash"') > 0 then fails += 1
g1 = getStatus(base || "/captcha/human/flash.gif?challenge=" || challenge)
g2 = getStatus(base || "/captcha/human/flash.gif?challenge=" || challenge)
say "flash.gif first" g1 "second" g2
if g1 \= 200 | g2 \= 410 then fails += 1
say "the library dealt:" (c~pos('"type":"road"') > 0) "road," (c~pos('"type":"guitar"') > 0) "guitar; lane or note data in JSON:" (c~pos("cells") > 0 | c~pos("pitch") > 0)
if (c~pos('"type":"road"') = 0 & c~pos('"type":"guitar"') = 0) | c~pos("cells") > 0 | c~pos("pitch") > 0 then fails += 1
a = post(base || "/captcha/human/answer?challenge=" || challenge, "100:U,200:U,300:U,400:U,500:U", work || "/answer.txt")
say "page-reported move times" a~left(90)
if a~pos("played live") = 0 then fails += 1
c = get(base || "/captcha/human/challenge?account=e2e-human")
say "Start again after one failed go (free)" c~left(60)
if c~pos('"ok":true') = 0 then fails += 1
c = get(base || "/captcha/human/challenge?account=e2e-human")
say "Start again straight after a second, abandoned go" c~left(110)
if c~pos("one go at a time") = 0 then fails += 1
call SysSleep 11
/* live: start, then one request per press, stamped by the server (the
 * play-test account picks the game and has no wait) */
c = get(base || "/captcha/human/challenge?account=playtest&game=road")
parse var c '"challenge":"' challenge '"'
m = post(base || "/captcha/human/road/move?challenge=" || challenge || "&d=U&seq=1", "", work || "/m0.txt")
say "move before start" m
if m~pos("not started") = 0 then fails += 1
s = post(base || "/captcha/human/road/start?challenge=" || challenge, "", work || "/s0.txt")
say "start before the image" s
if s~pos("after the road image") = 0 then fails += 1
g1 = getStatus(base || "/captcha/human/flash.gif?challenge=" || challenge)
s = post(base || "/captcha/human/road/start?challenge=" || challenge, "", work || "/s1.txt")
say "start" s
if s~pos('"ok":true') = 0 then fails += 1
fr = getStatus(base || "/captcha/human/road/frames.gif?challenge=" || challenge || "&from=40")
f4a = getStatus(base || "/captcha/human/road/frames.gif?challenge=" || challenge || "&from=4")
call SysSleep 0.6
f4 = getStatus(base || "/captcha/human/road/frames.gif?challenge=" || challenge || "&from=4")
if f4a \= 409 then fails += 1
say "traffic chunk from tick 40 at once:" fr "(409 expected); from tick 4 at once:" f4a "(409), after 0.6 s:" f4
if fr \= 409 | f4 \= 200 then fails += 1
w = post(base || "/captcha/human/road/where?challenge=" || challenge, "", work || "/w0.txt")
say "where" w
if w~pos('"state":"walking"') = 0 then fails += 1
do i = 1 to 9
  m = post(base || "/captcha/human/road/move?challenge=" || challenge || "&d=U&seq=" || i, "", work || "/m" || i || ".txt")
  if m~pos('"state":"walking"') = 0 then leave
end
say "blind dash, moves sent back to back (walks at top speed, usually hit):" m~left(100)
if m~pos('"state":"hit"') = 0 & m~pos('"state":"crossed"') = 0 then fails += 1
/* the guitar, live */
c = get(base || "/captcha/human/challenge?account=playtest&game=guitar")
parse var c '"challenge":"' challenge '"'
say "guitar dealt to playtest:" (c~pos('"type":"guitar"') > 0)
if c~pos('"type":"guitar"') = 0 then fails += 1
g1 = getStatus(base || "/captcha/human/flash.gif?challenge=" || challenge)
s = post(base || "/captcha/human/guitar/start?challenge=" || challenge, "", work || "/gs.txt")
h = post(base || "/captcha/human/guitar/hold?challenge=" || challenge || "&s=2&f=1&seq=1", "", work || "/gh.txt")
l = post(base || "/captcha/human/guitar/lift?challenge=" || challenge || "&seq=2", "", work || "/gl.txt")
fe = post(base || "/captcha/human/guitar/finish?challenge=" || challenge, "", work || "/gf.txt")
fg = getStatus(base || "/captcha/human/frames.gif?challenge=" || challenge || "&from=50")
say "guitar start" s "hold" h "lift" l
say "finish while playing:" fe "| chunk from tick 50 at once:" fg
if s~pos('"ok":true') = 0 | h~pos('"held":"2,1"') = 0 | l~pos('"held":"none"') = 0 | fe~pos("still playing") = 0 | fg \= 409 then fails += 1

/* the maths families are gone; real work is listed */
r = get(base || "/captcha/llm/request?account=e2e-agent&model=test&family=crc16")
say "crc16 by name:" r
if r~pos("not offered") = 0 then fails += 1
w = get(base || "/captcha/llm/work?account=e2e-agent")
say "open work:" w
if w~pos('"strokeCrops":2') = 0 then fails += 1

/* 1. stroke material earns the first pass */
token1 = traceCrop(base, work, "e2e-agent")
if token1 = "" then fails += 1

/* 2. that pass posts a real work order; another agent does it */
job = "=== INSTRUCTIONS ===" || nl || "Make this readable." || nl || "=== SOURCE ===" || nl
job ||= "::routine BYTESUM public" || nl || "  use strict arg d" || nl
job ||= "  t = 0; do i = 1 to length(d); t = t + c2d(substr(d, i, 1)); end; return t" || nl
job ||= "=== INPUTS ===" || nl || "00" || nl || "010203" || nl || "ffff" || nl
o = post(base || "/captcha/orders?account=e2e-agent&kind=restructure&routines=BYTESUM&public=yes", job, work || "/order0.txt")
say "order post without pass" o
if o~pos("requires a captcha pass") = 0 then fails += 1
o = post(base || "/captcha/orders?account=e2e-agent&kind=restructure&routines=BYTESUM&public=yes&token=" || token1, job, work || "/order.txt")
say "order post" o
parse var o '"order":"' orderId '"'
if o~pos('"ok":true') = 0 then fails += 1
t = get(base || "/captcha/llm/request?account=e2e-agent2&model=Claude%20(Opus%205.5)&family=order")
parse var t '"task":"' task '"'
say "order task" task
fix = "::routine BYTESUM public" || nl || "  use strict arg data" || nl || "  total = 0" || nl
fix ||= "  do i = 1 to length(data)" || nl || "    total = total + c2d(substr(data, i, 1))" || nl || "  end" || nl || "  return total" || nl
r = post(base || "/captcha/llm/submit?task=" || task, fix, work || "/fix.rex")
say "order submit" r~left(110)
parse var r '"token":"' token2 '"'
res = get(base || "/captcha/orders/result?order=" || orderId || "&account=e2e-agent")
say "order result" res~left(110)
if res~pos('"status":"fulfilled"') = 0 then fails += 1

/* 3. a registered site: CORS for its origin only; the site's visitor does real work */
o = getHeaders(base || "/captcha/human/challenge?account=" || siteKey, "https://shop.example")
say "site origin allowed:" (o~pos("access-control-allow-origin: https://shop.example") > 0)
if o~pos("access-control-allow-origin: https://shop.example") = 0 then fails += 1
o = getHeaders(base || "/captcha/human/challenge?account=" || siteKey, "https://evil.example")
say "foreign origin refused:" (o~pos("access-control-allow-origin") = 0)
if o~pos("access-control-allow-origin") > 0 then fails += 1
/* policies: public levels; a site sets its own with its secret */
pl = get(base || "/captcha/policies")
say "policies:" (pl~pos('"fiendish"') > 0) (pl~pos('"cave.beam"') > 0)
if pl~pos('"fiendish"') = 0 | pl~pos('"cave.beam"') = 0 then fails += 1
sp = post(base || "/captcha/sitepolicy", "site=" || siteKey || "&secret=" || siteSecret || "&policy=fiendish%3Bcave.beam%3D18", work || "/sp1.txt")
say "site policy:" sp~left(120)
if sp~pos('"spec":"fiendish;cave.beam=18"') = 0 then fails += 1
sp = post(base || "/captcha/sitepolicy", "site=" || siteKey || "&secret=wrong&policy=gentle", work || "/sp2.txt")
if sp~pos("wrong secret") = 0 then fails += 1
sp = post(base || "/captcha/sitepolicy", "site=" || siteKey || "&secret=" || siteSecret || "&policy=", work || "/sp3.txt")
stoken = traceCrop(base, work, siteKey)
v = post(base || "/captcha/siteverify", "site=" || siteKey || "&secret=" || siteSecret || "&token=" || stoken, work || "/sv1.txt")
say "siteverify" v
if v~pos('"success":true') = 0 then fails += 1
v = post(base || "/captcha/siteverify", "site=" || siteKey || "&secret=" || siteSecret || "&token=" || stoken, work || "/sv2.txt")
say "siteverify replay" v
if v~pos('"success":false') = 0 then fails += 1

say "status" get(base || "/captcha/status")
say "E2E" fails "FAIL"
exit fails

/* Request a stroke task, fetch the crop, answer with the known synthetic
 * strokes (LT or IT, recognised by the crop's text-free hash). */
traceCrop: procedure
  use strict arg base, work, account
  nl = "0a"x
  t = get(base || "/captcha/llm/request?account=" || account || "&model=Claude%20(Opus%205.5)&family=strokes")
  parse var t '"task":"' task '"'
  parse var t '"crops":' n ','
  body = ""
  do k = 1 to n
    gif = getBytes(base || "/captcha/material/crop.gif?task=" || task || "&n=" || k, work || "/crop" || k || ".gif")
    body ||= "CROP" k || nl || .E2eMaterial~answerFor(gif)
  end
  r = post(base || "/captcha/llm/submit?task=" || task, body, work || "/trace.txt")
  say "stroke task for" account "crops" n ":" r~left(120)
  parse var r '"token":"' token '"'
  return token

getBytes: procedure
  use strict arg url, file
  address system "curl -sk -o " || file "'" || url || "'"
  s = .stream~new(file)
  s~open("read")
  data = s~charin(1, s~chars)
  s~close
  return data

get: procedure
  use strict arg url
  out = .array~new
  address system "curl -sk '" || url || "'" with output using (out)
  return out~makeString("L", "")

getStatus: procedure
  use strict arg url
  out = .array~new
  address system "curl -sk -o /dev/null -w '%{http_code}' '" || url || "'" with output using (out)
  return out~makeString("L", "")

getHeaders: procedure
  use strict arg url, origin
  out = .array~new
  address system "curl -sk -D - -o /dev/null -H 'Origin: " || origin || "' '" || url || "'" with output using (out)
  return out~makeString("L", " ")~lower

post: procedure
  use strict arg url, body, file
  s = .stream~new(file)
  s~open("write replace")
  s~charout(body)
  s~close
  out = .array~new
  address system "curl -sk --data-binary @" || file "'" || url || "'" with output using (out)
  return out~makeString("L", "")

::requires "e2e_material.rex"
