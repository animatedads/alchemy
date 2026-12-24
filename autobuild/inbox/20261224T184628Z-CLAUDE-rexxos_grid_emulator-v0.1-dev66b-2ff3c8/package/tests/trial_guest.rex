/* trial_guest.rex BANK_BUNDLE OUT -- a TEST COPY of the published ooRexx guest that reads UMICFG01: its template with two calls
   led through fixtures/trial_guest/stub.asm.  The published guest and its bundle are not changed, and the copy is only for tests:
   the parent takes it only when GRID_UMI_BANK_TRIAL names its SHA-256, which is the last word this program prints.
   Architecture: Tom Dyer.  Guest: ChatGPT.  Coding: Claude (Opus 5.6), 24 Dec 2026. */
parse arg from out
here=filespec("location", .context~package~name)
f=from"/guest-ram-preloaded.bin"; b=charin(f, 1, chars(f)); call stream f, "c", "close"
if sha(f)\=="2a79c7ff79914507e21a4d938e1c23dc966ace27f43ad62fca293804b4b49bea" then do; say "FAIL not the published guest's template"; exit 1; end
h=here"fixtures/trial_guest/stub.hex"; s=linein(h)~strip~x2c; call stream h, "c", "close"
m=.mutableBuffer~new(b)
at="24F1000"~x2d
if b~substr(at+1, s~length)\==copies("00"x, s~length) then do; say "FAIL the image has grown over the stub's place"; exit 1; end
m~overlay(s, at+1)
call lead "400FC1", "401500", at          /* the call of umi::Heap::init */
call lead "401138", "4076F0", at+64       /* the call of umi::bind_libraries */
address system "rm -rf -- '"out"' && cp -R -- '"from"' '"out"'"
g=out"/guest-ram-preloaded.bin"; o=.stream~new(g); o~open("write replace"); o~charout(m~string); o~close
say "trial guest" sha(g)
exit 0
lead: procedure expose m
  use arg call, was, to; c=call~x2d
  if m~substr(c+1, 5)\=="e8"x||le4(was~x2d-c-5) then do; say "FAIL no call of" was "at" call; exit 1; end
  m~overlay("e8"x||le4(to-c-5), c+1); return
le4: procedure; use arg n; numeric digits 12; return n~d2x(8)~x2c~reverse
sha: procedure; use arg f; address system "sha256sum -- '"f"'" with output stem o.; return word(o.1, 1)
