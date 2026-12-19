/* rto_tamper.rex IN DIR -- writes the RTO2 refusal cases from a good envelope IN into DIR, one file each, and their
   names to DIR/cases.txt: NAME FILE ADMIT-EPOCH KEY (KEY "good" for the test key, "other" for a wrong one).
   Each must be refused by the ooRexx admit (alchemy_rto_core dev6) and the NetRexx one, with the same RTO_ code.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.5), 18 Dec 2026. */
parse arg in dir .
w=charin(in, 1, chars(in)); call charout in
cases=dir"/cases.txt"
call case "fenced-epoch",   change(w, '"epoch":1,', '"epoch":0,'), 1, "good"
call case "fenced-replica", w, 2, "good"
call case "schema",         change(w, '"schema":"alchemy.rto\/0.1"', '"schema":"alchemy.rto\/0.2"'), 1, "good"
call case "sequence-order", change(w, '"sequence":3}', '"sequence":1}'), 1, "good"
call case "sequence-text",  change(w, '"sequence":3}', '"sequence":"x"}'), 1, "good"
call case "wrong-target",   change(w, '"root":"J1.P1"', '"root":"J1.P2"'), 1, "good"
call case "no-state",       change(w, '"objects":{"J1.P1":', '"objects":{"J1.P9":'), 1, "good"
call case "digest-state",   change(w, '"idx":3', '"idx":4'), 1, "good"
call case "digest-none",    change(w, '"digest":"'digestOf(w)'"', '"digest":""'), 1, "good"
call case "seal-key",       w, 1, "other"
call case "seal-none",      change(w, '"seal":"'sealOf(w)'"', '"seal":""'), 1, "good"
call case "seal-keyid",     change(w, '"sealKeyId":"grid-emulator"', '"sealKeyId":"someone-else"'), 1, "good"
call case "not-json",       left(w, 40), 1, "good"
call lineout cases
exit 0
case: procedure expose dir cases
  parse arg name, text, epoch, key
  f=dir"/"name".json"; call charout f, text, 1; call charout f
  call lineout cases, name f epoch key
  return
change: procedure
  parse arg s, old, new
  at=pos(old, s); if at=0 then do; say "rto_tamper: no" old; exit 1; end
  return left(s, at-1) || new || substr(s, at+length(old))
digestOf: procedure
  parse arg s; parse var s '"digest":"' d '"'; return d
sealOf: procedure
  parse arg s; parse var s '"seal":"' d '"'; return d
