/* e2e_client.rex -- drive a running captcha server over HTTPS with curl.
 * Plays a human (watches, waits, presses) and an agent (RLE task, own solution).
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
 * usage: rexx e2e_client.rex BASE_URL SOLUTIONS_DIR WORK_DIR SITE_KEY SITE_SECRET */
parse arg base solutions work siteKey siteSecret
fails = 0
/* the human lane, as a scripted client sees it: no answer anywhere */
c = get(base || "/captcha/human/challenge?account=e2e-human")
parse var c '"challenge":"' challenge '"'
say "human challenge" challenge "has flash list:" (c~pos('"flash"') > 0)
if c~pos('"flash"') > 0 then fails += 1
g1 = getStatus(base || "/captcha/human/flash.gif?challenge=" || challenge)
g2 = getStatus(base || "/captcha/human/flash.gif?challenge=" || challenge)
say "flash.gif first" g1 "second" g2
if g1 \= 200 | g2 \= 410 then fails += 1
a = post(base || "/captcha/human/answer?challenge=" || challenge, "guess,guess,guess,guess,guess", work || "/answer.txt")
say "scripted guess" a
if a~pos('"ok":false') = 0 then fails += 1

/* a registered site: CORS for its origin only, siteverify with its secret */
o = getHeaders(base || "/captcha/human/challenge?account=" || siteKey, "https://shop.example")
say "site origin allowed:" (o~pos("access-control-allow-origin: https://shop.example") > 0)
if o~pos("access-control-allow-origin: https://shop.example") = 0 then fails += 1
o = getHeaders(base || "/captcha/human/challenge?account=" || siteKey, "https://evil.example")
say "foreign origin refused:" (o~pos("access-control-allow-origin") = 0)
if o~pos("access-control-allow-origin") > 0 then fails += 1
st = get(base || "/captcha/llm/request?account=" || siteKey || "&model=Claude%20(Opus%205.5)&family=rle")
parse var st '"task":"' stask '"'
parse var st '"routines":["' senc '","' sdec '"'
parse var st "Escape byte E = '" sescape "'x. Minimum run R = " sminRun "."
sfile = .stream~new(solutions || "/rle.rex.tpl")
stext = sfile~charin(1, sfile~chars)
sfile~close
stext = stext~changeStr("@ENC@", senc)~changeStr("@DEC@", sdec)~changeStr("@ESCAPE@", sescape)~changeStr("@MINRUN@", sminRun)
sr = post(base || "/captcha/llm/submit?task=" || stask, stext, work || "/site_solution.rex")
parse var sr '"token":"' stoken '"'
v = post(base || "/captcha/siteverify", "site=" || siteKey || "&secret=" || siteSecret || "&token=" || stoken, work || "/sv1.txt")
say "siteverify" v
if v~pos('"success":true') = 0 then fails += 1
v = post(base || "/captcha/siteverify", "site=" || siteKey || "&secret=" || siteSecret || "&token=" || stoken, work || "/sv2.txt")
say "siteverify replay" v
if v~pos('"success":false') = 0 then fails += 1

t = get(base || "/captcha/llm/request?account=e2e-agent&model=Claude%20(Opus%205.5)&family=rle")
parse var t '"task":"' task '"'
parse var t '"routines":["' enc '","' dec '"'
parse var t "Escape byte E = '" escape "'x. Minimum run R = " minRun "."
say "agent task" task enc dec "escape" escape "minRun" minRun
s = .stream~new(solutions || "/rle.rex.tpl")
text = s~charin(1, s~chars)
s~close
text = text~changeStr("@ENC@", enc)~changeStr("@DEC@", dec)~changeStr("@ESCAPE@", escape)~changeStr("@MINRUN@", minRun)
r = post(base || "/captcha/llm/submit?task=" || task, text, work || "/solution.rex")
say "agent submit" r
parse var r '"token":"' token '"'
agentToken = token
v = get(base || "/captcha/verify?token=" || token)
say "verify" v
if v~pos('"lane":"llm"') = 0 | v~pos('"valid":true') = 0 then fails += 1
nl = "0a"x
order = "=== INSTRUCTIONS ===" || nl || "Make this readable." || nl || "=== SOURCE ===" || nl
order ||= "::routine BYTESUM public" || nl || "  use strict arg d" || nl
order ||= "  t = 0; do i = 1 to length(d); t = t + c2d(substr(d, i, 1)); end; return t" || nl
order ||= "=== INPUTS ===" || nl || "00" || nl || "010203" || nl || "ffff" || nl
o = post(base || "/captcha/orders?account=e2e-requester&kind=restructure&routines=BYTESUM&public=yes", order, work || "/order0.txt")
say "order post without pass" o
if o~pos("requires a captcha pass") = 0 then fails += 1
o = post(base || "/captcha/orders?account=e2e-agent&kind=restructure&routines=BYTESUM&public=yes&token=" || agentToken, order, work || "/order.txt")
say "order post" o
parse var o '"order":"' orderId '"'
t = get(base || "/captcha/llm/request?account=e2e-agent2&model=Claude%20(Opus%205.5)&family=order")
parse var t '"task":"' task '"'
fix = "::routine BYTESUM public" || nl || "  use strict arg data" || nl || "  total = 0" || nl
fix ||= "  do i = 1 to length(data)" || nl || "    total = total + c2d(substr(data, i, 1))" || nl || "  end" || nl || "  return total" || nl
r = post(base || "/captcha/llm/submit?task=" || task, fix, work || "/fix.rex")
say "order submit" r~left(120)
res = get(base || "/captcha/orders/result?order=" || orderId || "&account=e2e-agent")
say "order result" res~left(160)
if res~pos('"status":"fulfilled"') = 0 then fails += 1
/* stroke material over HTTP: post a PGM with a pass, trace it as another agent */
mt = get(base || "/captcha/llm/request?account=e2e-mat&model=Claude%20(Opus%205.5)&family=rle")
parse var mt '"task":"' mtask '"'
parse var mt '"routines":["' menc '","' mdec '"'
parse var mt "Escape byte E = '" mescape "'x. Minimum run R = " mminRun "."
mtext = rleSource(solutions, menc, mdec, mescape, mminRun)
mr = post(base || "/captcha/llm/submit?task=" || mtask, mtext, work || "/mat_solution.rex")
parse var mr '"token":"' matToken '"'
strokes = .array~new
do spec over .array~of("4 20,8 20,40 40,40", "4 55,8 85,8", "4 70,8 70,40")
  parse var spec w pts
  d = .directory~new
  d["width"] = w
  d["points"] = .array~new
  do pair over pts~makeArray(" ")
    parse var pair x "," y
    d["points"]~append(.array~of(x, y))
  end
  strokes~append(d)
end
pgm = .CaptchaRaster~new(110, 48, .CaptchaRaster~penMask(110, 48, strokes)~pixels~translate("1e"x || "eb"x, "01"x || "00"x))~toPgm
mp = post(base || "/captcha/material?account=e2e-mat&public=yes&boxes=0,0,110,48&token=" || matToken, pgm, work || "/mat.pgm")
say "material post" mp
if mp~pos('"ok":true') = 0 then fails += 1
st = get(base || "/captcha/llm/request?account=e2e-tracer&model=Claude%20(Opus%205.5)&family=strokes")
parse var st '"task":"' ttask '"'
cs = getStatus(base || "/captcha/material/crop.gif?task=" || ttask || "&n=1")
say "stroke task" ttask "crop.gif" cs
if cs \= 200 then fails += 1
nl = "0a"x
trace = "CROP 1" || nl || "TEXT LT" || nl || "GLYPH L 16 4 44 44" || nl || "STROKE 4 20,8 20,40 40,40" || nl
trace ||= "GLYPH T 51 4 89 44" || nl || "STROKE 4 55,8 85,8" || nl || "STROKE 4 70,8 70,40" || nl
tr = post(base || "/captcha/llm/submit?task=" || ttask, trace, work || "/trace.txt")
say "stroke submit" tr~left(160)
if tr~pos('"ok":true') = 0 then fails += 1
say "status" get(base || "/captcha/status")
say "E2E" fails "FAIL"
exit fails

get: procedure
  use strict arg url
  out = .array~new
  address system "curl -sk '" || url || "'" with output using (out)
  return out~makeString("L", "")

rleSource: procedure
  use strict arg dir, enc, dec, escape, minRun
  f = .stream~new(dir || "/rle.rex.tpl")
  text = f~charin(1, f~chars)
  f~close
  return text~changeStr("@ENC@", enc)~changeStr("@DEC@", dec)~changeStr("@ESCAPE@", escape)~changeStr("@MINRUN@", minRun)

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

::requires "CaptchaStrokes.cls"
