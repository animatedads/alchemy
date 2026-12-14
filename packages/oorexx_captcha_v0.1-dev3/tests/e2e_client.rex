/* e2e_client.rex -- drive a running captcha server over HTTPS with curl.
 * Plays a human (watches, waits, presses) and an agent (RLE task, own solution).
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5).
 * usage: rexx e2e_client.rex BASE_URL SOLUTIONS_DIR WORK_DIR */
parse arg base solutions work
fails = 0
c = get(base || "/captcha/human/challenge?account=e2e-human")
parse var c '"challenge":"' challenge '"'
parse var c '"flash":[' flash ']'
flash = flash~changeStr('"', "")
say "human challenge" challenge "flash" flash
call SysSleep 4
a = post(base || "/captcha/human/answer?challenge=" || challenge, flash, work || "/answer.txt")
parse var a '"token":"' token '"'
humanToken = token
say "human answer" a~left(60)
v = get(base || "/captcha/verify?token=" || token)
say "verify" v
if v~pos('"lane":"human"') = 0 | v~pos('"valid":true') = 0 then fails += 1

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
o = post(base || "/captcha/orders?account=e2e-human&kind=restructure&routines=BYTESUM&public=yes&token=" || humanToken, order, work || "/order.txt")
say "order post" o
parse var o '"order":"' orderId '"'
t = get(base || "/captcha/llm/request?account=e2e-agent2&model=Claude%20(Opus%205.5)&family=order")
parse var t '"task":"' task '"'
fix = "::routine BYTESUM public" || nl || "  use strict arg data" || nl || "  total = 0" || nl
fix ||= "  do i = 1 to length(data)" || nl || "    total = total + c2d(substr(data, i, 1))" || nl || "  end" || nl || "  return total" || nl
r = post(base || "/captcha/llm/submit?task=" || task, fix, work || "/fix.rex")
say "order submit" r~left(120)
res = get(base || "/captcha/orders/result?order=" || orderId || "&account=e2e-human")
say "order result" res~left(160)
if res~pos('"status":"fulfilled"') = 0 then fails += 1
say "status" get(base || "/captcha/status")
say "E2E" fails "FAIL"
exit fails

get: procedure
  use strict arg url
  out = .array~new
  address system "curl -sk '" || url || "'" with output using (out)
  return out~makeString("L", "")

post: procedure
  use strict arg url, body, file
  s = .stream~new(file)
  s~open("write replace")
  s~charout(body)
  s~close
  out = .array~new
  address system "curl -sk --data-binary @" || file "'" || url || "'" with output using (out)
  return out~makeString("L", "")
