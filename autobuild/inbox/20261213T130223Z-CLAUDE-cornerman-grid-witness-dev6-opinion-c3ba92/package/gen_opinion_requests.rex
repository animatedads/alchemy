/* gen_opinion_requests.rex -- writes cornerman_requests_opinion.txt, the 46 requests of witness dev6 (GW43).
 * Architecture: Tom Dyer (REQ-00011259 A and B).  Code: Claude (Opus 5.5), Cornerman chat, 13 Dec 2026.
 * Usage: rexx <cornerman>/tests/with_crypto.rex gen_opinion_requests.rex HOLDPKG IN36 OUTFILE
 *   (CGW_IDKEY, CGW_TESTKEY and the other CGW_ variables set, as run_tests.sh sets them)
 * dev4's 36 requests, unchanged, then two second opinions on escalated sessions:
 *   r37-r41 quote A (session a2): prepare, confirm, send, the provider's answer, status
 *   r42-r46 quote B (session a3): prepare, confirm, send (the scenarios kill the live here, phase executed), the
 *           provider's answer (refused NOT_DISPATCHED after the UNCERTAIN), status
 * Each opinion request is run through the service as it is made: the quote IDs come from ShRequestIds for the
 * prepare's RID, and each answer quotes the request SHA its send dispatched.  Synthetic data, no real person. */
parse arg hold infile out
if hold~right(1) \== "/" then hold = hold"/"
fixture = value("CGW_CM", , "ENVIRONMENT") || "tests/opinion/fixtures/xai_responses.json"
answer = file(fixture)
ask = "Does S add anything beyond A's verdict, and which reading of the 90% accuracy should the answer use?"
svc = .CornermanGridService~new
world = .GenWorld~new
lines = .array~new
lines~append("# cornerman_requests_opinion.txt -- 46 requests for the CORNERMAN service (oorexx_cornerman_grid_witness v0.1-dev6).")
lines~append("# Made by gen_opinion_requests.rex: cornerman_requests.txt (r1-r36), then two second opinions (r37-r46).")
lines~append("# Architecture: Tom Dyer.  Claude (Opus 5.5), 13 Dec 2026.  Line k (comments not counted) is request rk.")
k = 0
do l over .stream~new(infile)~arrayIn
  l = l~strip
  if l == "" | l~left(1) == "#" then iterate
  k += 1
  reply = svc~handle(l, world)
  lines~append(l)
  parse var l "T=" last .
end
if k \= 36 then do; say "expected 36 requests in" infile", found" k; exit 1; end
t = .DateTime~fromIsoDate(last || ".000000")
do quote over .array~of(.array~of("A", "a2"), .array~of("B", "a3"))
  rid = "r" || (k + 1)
  qid = "Q" || .ShRequestIds~new(value("CGW_IDKEY", , "ENVIRONMENT"), rid)~next("quote", 16)
  call req 'OPINION.PREPARE', 'sessionId', quote[2], 'ask', ask, 'provider', 'xai'
  call req 'OPINION.CONFIRM', 'quoteId', qid
  sent = req('OPINION.SEND', 'quoteId', qid)
  parse var sent . "requestSha=" sha .
  if sha == "" then do; say "quote" quote[1] "was not dispatched:" sent; exit 1; end
  call req 'OPINION.RECEIVE', 'quoteId', qid, 'requestSha', sha, 'status', '200', 'body', answer
  call req 'OPINION.STATUS', 'quoteId', qid
end
s = .stream~new(out)
s~open("write replace")
do l over lines
  s~lineOut(l)
end
s~close
say "wrote" k "requests to" out
exit 0

req: procedure expose lines k t svc world
  /* make the next request, run it through the service, answer its reply */
  k += 1
  t = t~addMinutes(1)
  l = "RID=r"k "T="t~isoDate~left(19) "TENANT=TENANT-A OP="arg(1)
  do i = 2 to arg() by 2
    l = l arg(i)"="enc(arg(i + 1))
  end
  lines~append(l)
  return svc~handle(l, world)

enc: procedure
  use arg v
  out = ""
  do i = 1 to v~length
    c = v~subChar(i)
    if pos(c, "% =" || "09"x || "0a"x || "0d"x) > 0 then out = out || "%" || c~c2x
    else out = out || c
  end
  return out

file: procedure
  use arg fn
  s = .stream~new(fn)
  t = s~charIn(1, s~chars)
  s~close
  return t

::class GenWorld
::method init
  expose objs
  objs = .directory~new
::method read
  expose objs
  use strict arg name
  if objs~hasIndex(name) then return objs[name]
  return ""
::method write
  expose objs
  use strict arg name, data
  objs[name] = data
::method send
  use strict arg name, text
  return .true

::requires "CornermanGridService.cls"
