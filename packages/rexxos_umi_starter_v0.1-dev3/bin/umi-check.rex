/* umi-check.rex FOLDER -- can this computer run µMIs, and how fast?  Starts them one after the other; opens no port, needs no key.
 * rexxos_umi_starter v0.1-dev3.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), grid chat, 25 Dec 2026.
 * One line for each check, then UMI-CHECK PASS or UMI-CHECK FAIL.  Exit 0 only for PASS. */
parse arg dir .
if dir=="" then do; say "usage: umi-check.rex FOLDER"; exit 2; end
.local~bad=0; nl="0a"x
signal on syntax name failed
say "INFO processors" .UmiHostMaker~new~cores "accel" value("GRID_UMI_ACCEL",,"ENVIRONMENT") "memory a uMI may use now" .UmiProfile~available "MiB"
cf=.UmiStarterConfig~new("STARTER name=CHECK zones=CHECK heap=64"nl"CALLER name=CHECK zones=CHECK most=1 heap=64 seconds=300")
st=.UmiStarter~new(cf, dir, .nil)
places=.UmiPlaces~new~~add("here", "CHECK", .UmiCarrierHere~new(st, "CHECK"))
h=.UmiRemoteHost~new("check", places, "CHECK"); ignore=h~start; h~wait=120
job=nl"::routine answer public"nl"  use arg a; return a~reverse"nl|| ,
  "::routine sums public"nl"  use arg n; numeric digits 15; s=0; do i=1 to n; s+=i; end; return s"nl|| ,
  "::routine talk public"nl"  use arg n; s=0; do i=1 to n; s+=.umiservice~call('TWICE', i); end; return s"nl|| ,
  "::routine fill public"nl"  a=.array~new; do i=1 to 5120; a~append(copies('x', 8192)); end; return a~items"nl
sha=h~load(job)
call one "a uMI starts and answers", h, sha, "answer", "abc", "cba", .nil
t1=result
call one "400000 sums", h, sha, "sums", 400000, 80000200000, .nil
say "INFO seconds: start and answer" t1~format(,2)", the sums alone" (result-t1)~format(,2)
call one "200 messages to its MI and back", h, sha, "talk", 200, 40200, .Twice~new
say "INFO milliseconds for one message" ((result-t1)*1000/200)~format(,1)
h~provide(.UmiProvision~new~heap(64))
call one "40 MB of data in 64 MiB of heap", h, sha, "fill", 0, 5120, .nil
st~close
if .bad=0 then say "UMI-CHECK PASS"; else say "UMI-CHECK FAIL" .bad
exit .bad>0
failed:
  say "FAIL" condition("O")~message
  say "UMI-CHECK FAIL"
  exit 1
one: procedure
  use arg text, h, sha, entry, a, want, desk
  t=.DateTime~new; numeric digits 15
  r=h~run(sha, entry, "CHECK", 1, 1, a, 300000, "", desk); s=(.DateTime~new-t)~totalSeconds
  if r~status=="OK" & r~output==want~string then say "PASS" text
  else do; .local~bad=.bad+1; say "FAIL" text":" r~status r~code r~msg r~output~string~left(80); end
  return s
::class Twice
::method umiOps
  return "TWICE"
::method umiService
  use strict arg op, data
  return data*2
::requires "UmiStarter.cls"
::requires "UmiRemote.cls"
