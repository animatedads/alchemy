/* gen_requests.rex -- writes cornerman_requests.txt, the 36 requests of the CORNERMAN service (GW25).
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.5), Cornerman chat, 12 Dec 2026.
 * Usage: rexx gen_requests.rex HOLDPKG OUTFILE
 * Sleeper Hold rounds are test2_haiku replies 0-3 (the hold escalates at round 3).  Synthetic, no real person.
 * Request rk is the k-th non-comment line.  Layout (the scenario's traps depend on it):
 *   r7  round 2 of session a1   -- London destroyed when its writes are stored (GW26); r9 is a1's round 3 (GW30)
 *   r26 round 1 of session b2   -- the live MI killed once it is journalled (GW27)                          */
parse arg hold out
if hold~right(1) \== "/" then hold = hold"/"
t2 = hold"tests/test2_haiku/"
q = .stream~new(t2"question.txt")~arrayIn~makeString("L", " ")
cpt = .stream~new(t2"concepts.src")~arrayIn~makeString("L", "0a"x)
reply. = ""
do n = 0 to 3
  s = .stream~new(t2"reply_"n".txt")
  reply.n = s~arrayIn~makeString("L", "0a"x)
  s~close
end
lines = .array~new
lines~append("# cornerman_requests.txt -- 36 requests for the CORNERMAN service (oorexx_cornerman_grid_witness v0.1-dev4).")
lines~append("# Made by gen_requests.rex from oorexx_slam_sleeperhold_v0.3/tests/test2_haiku.  Architecture: Tom Dyer.")
lines~append("# Claude (Opus 5.5), 12 Dec 2026.  Line k (comments not counted) is request rk.  Values are percent-encoded.")
minute = 0
call req 'TENANT-A', 'TURN.STAMP', 'sessionId', 'a1'                                                   /* r1 */
call hold 'TENANT-A', 'a1', 0                                                                           /* r2 */
call req 'TENANT-A', 'SLOT.STORE', 'kind', 'fact', 'slot', 'F910', 'subject', 'FX.GBP_THB', 'predicate', 'midRate', -
     'object', '43.97', 'text', 'GBP to THB mid-market rate', 'reference', 'https://rates.example.test/gbp-thb', -
     'datum', '2026-12-04', 'grade', 'A1', 'scope', 'mid-market', 'via', 'TOOL'                        /* r3 */
call hold 'TENANT-A', 'a1', 1                                                                           /* r4 */
call hold 'TENANT-B', 'b1', 0                                                                           /* r5 */
call req 'TENANT-A', 'TURN.STAMP', 'sessionId', 'a1'                                                   /* r6 */
call hold 'TENANT-A', 'a1', 2                                                                           /* r7 */
call hold 'TENANT-B', 'b1', 1                                                                           /* r8 */
call hold 'TENANT-A', 'a1', 3                                                                           /* r9 */
call req 'TENANT-A', 'FRESH.CHECK', 'sessionId', 'a1', 'text', 'The pound is trading at about 43.97 THB. UK citizens can stay 30 days without a visa.'   /* r10 */
call req 'TENANT-B', 'SLOT.RECALL', 'slot', 'F910'                                                     /* r11 */
call req 'TENANT-A', 'SLOT.RECALL', 'slot', 'F910'                                                     /* r12 */
call hold 'TENANT-B', 'b1', 2                                                                           /* r13 */
call hold 'TENANT-B', 'b1', 3                                                                           /* r14 */
call hold 'TENANT-A', 'a2', 0                                                                           /* r15 */
call hold 'TENANT-A', 'a2', 1                                                                           /* r16 */
call req 'TENANT-A', 'TURN.STAMP', 'sessionId', 'a2'                                                   /* r17 */
call hold 'TENANT-A', 'a2', 2                                                                           /* r18 */
call hold 'TENANT-A', 'a2', 3                                                                           /* r19 */
call req 'TENANT-A', 'FRESH.CHECK', 'sessionId', 'a2', 'text', 'The Bank of England base rate is 3.75%.', 'mode', 'challenge'   /* r20 */
call req 'TENANT-B', 'SLOT.STORE', 'kind', 'fact', 'slot', 'F920', 'subject', 'VISA.UK_TH', 'predicate', 'visaFreeDays', -
     'object', '60', 'text', 'Days a UK citizen may stay in Thailand without a visa', 'reference', 'https://visa.example.test/th', -
     'datum', '2026-11-01', 'grade', 'B2', 'scope', 'tourism', 'via', 'SOURCE'                         /* r21 */
call req 'TENANT-B', 'FRESH.CHECK', 'sessionId', 'b1', 'text', 'UK citizens can stay 60 days in Thailand without a visa [F920].'   /* r22 */
foot = 'As of (Cornerman, checked 2026-12-05):' || '0a'x || '[V1] FX, source 2026-12-04 (fact F910), shelf life 1 day: The pound is trading at about 43.97 THB.'
minute = minute + 20160                      /* two weeks later: the FX figure has expired */
call req 'TENANT-A', 'FRESH.RECHECK', 'sessionId', 'a1', 'text', foot                                 /* r23 */
call req 'TENANT-A', 'TURN.STAMP', 'sessionId', 'a1'                                                   /* r24 */
call hold 'TENANT-B', 'b2', 0                                                                           /* r25 */
call hold 'TENANT-B', 'b2', 1                                                                           /* r26 */
call hold 'TENANT-B', 'b2', 2                                                                           /* r27 */
call hold 'TENANT-B', 'b2', 3                                                                           /* r28 */
call hold 'TENANT-A', 'a3', 0                                                                           /* r29 */
call hold 'TENANT-A', 'a3', 1                                                                           /* r30 */
call hold 'TENANT-A', 'a3', 2                                                                           /* r31 */
call hold 'TENANT-A', 'a3', 3                                                                           /* r32 */
call req 'TENANT-A', 'SLOT.RECALL', 'slot', 'F910'                                                     /* r33 */
call req 'TENANT-B', 'SLOT.RECALL', 'slot', 'F920'                                                     /* r34 */
call req 'TENANT-A', 'SLOT.RECALL', 'slot', 'F920'                                                     /* r35 */
call req 'TENANT-A', 'FRESH.CHECK', 'sessionId', 'a3', 'text', 'The pound is trading at about 43.97 THB.'   /* r36 */
s = .stream~new(out)
s~open("write replace")
do l over lines
  s~lineOut(l)
end
s~close
say 'wrote' lines~items - 3 'requests to' out
exit 0

hold: procedure expose lines minute q cpt reply.
  use arg tenant, sid, n
  if n = 0 then call req tenant, 'HOLD.CHECK', 'sessionId', sid, 'question', q, 'concepts', cpt, 'reply', reply.n
  else call req tenant, 'HOLD.CHECK', 'sessionId', sid, 'reply', reply.n
  return

req: procedure expose lines minute
  minute = minute + 1
  t = .DateTime~new(2026, 12, 5, 9, 0, 0)~addMinutes(minute)~isoDate~left(19)
  l = 'T='t 'TENANT='arg(1) 'OP='arg(2)
  do i = 3 to arg() by 2
    l = l arg(i)'='enc(arg(i + 1))
  end
  lines~append(l)
  return

enc: procedure
  use arg v
  out = ''
  do i = 1 to v~length
    c = v~subChar(i)
    if pos(c, '% =' || '09'x || '0a'x || '0d'x) > 0 then out = out || '%' || c~c2x
    else out = out || c
  end
  return out
