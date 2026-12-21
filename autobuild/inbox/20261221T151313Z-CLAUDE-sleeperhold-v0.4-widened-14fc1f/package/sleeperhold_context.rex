#!/usr/bin/env rexx
/* sleeperhold_context.rex -- build the cache-ordered request for each round
 *                            and price the run against a resent transcript
 *
 *  Architecture: Tom Dyer
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  rexx sleeperhold_context.rex <session folder> [tenant=ID] [model=NAME] [ttl=5m|1h] [keeplast] [db=FILE] [bridge=FILE] [quiet]
 *
 *  Reads question.txt and reply_0.txt, reply_1.txt, ... like sleeperhold.rex.
 *  For every round it builds:
 *    - the ledger layout: POLICY, SESSION, STATE, TURN blocks with SHA-256 ids
 *    - the transcript layout: the question and every reply and challenge so far
 *  and writes, in <folder>/context/:
 *    request_<n>.txt and request_<n>.manifest   the ledger request for round n
 *    next_request.txt and next_request.manifest the request to send next
 *    costs.txt                                  both layouts priced, cached and not
 *  Token counts are estimates (characters / 4).
 */
parse arg folder opts
folder = strip(folder)
if folder = '' then do
  say 'usage: rexx sleeperhold_context.rex <session folder> [tenant=ID] [model=NAME] [ttl=5m|1h] [keeplast] [quiet]'
  exit 2
end
parse source . . me
pkg = filespec('location', me)
sep = .File~separator
if right(folder, 1) \= sep then folder = folder || sep

settings = .directory~new
settings~tenant = 'PUBLIC'
settings~model = 'claude-haiku-5-5'
settings~ttl = '5m'
settings~keeplast = .false
settings~quiet = .false
settings~db = folder || 'slots.sqlite'
settings~bridge = ''
do w over opts~makeArray(' ')
  parse var w k '=' v
  select
    when translate(k) = 'TENANT' then settings~tenant = v
    when translate(k) = 'MODEL' then settings~model = v
    when translate(k) = 'TTL' then settings~ttl = v
    when translate(k) = 'KEEPLAST' then settings~keeplast = .true
    when translate(k) = 'QUIET' then settings~quiet = .true
    when translate(k) = 'DB' then settings~db = v
    when translate(k) = 'BRIDGE' then settings~bridge = v
    otherwise if strip(w) \= '' then say 'ignored option:' w
  end
end

service = .LogService~new('sleeperhold')
memory = .LogMemoryTarget~new('memory', .Log~INTERNAL)
progress = .ShProgressTarget~new('progress', .Log~INTERNAL)
progress~quiet = settings~quiet
service~addTarget(memory)
service~addTarget(progress)
rule = .LogRule~new('sleeperhold-context', 'sleeperhold', 'SHCONTEXTRUN', 'RUN', -
  .Log~INTERNAL, .Log~INTERNAL, .Log~INFO, .LogConditionAlways~new, -
  .array~of('memory', 'progress'), .array~of(.Log~BODY))
service~addRule(rule)

exit .ShContextRun~new~run(service, pkg, folder, settings)

::requires "SleeperHoldSlots.cls"

::class ShContextRun
::method run
  use strict arg service, pkg, folder, settings
  log = service~loggerFor(self, 'RUN', .array~new, .Log~INTERNAL)
  if \.File~new(folder || 'question.txt')~exists then do
    say 'no question.txt in' folder
    return 2
  end
  question = .stream~new(folder || 'question.txt')~arrayIn~makeString('L', ' ')
  lexicon = .ShLexicon~new~load(pkg || 'concepts.src')~load(folder || 'concepts.src')
  sources = .ShSources~new~load(pkg || 'sources.src')
  templates = .ShTemplates~new~load(pkg || 'templates.src')
  slots = .ShSlots~new(settings~db, filespec('location', settings~db) || 'slots_progress.log', \settings~quiet, settings~bridge)
  a = slots~seed(pkg)
  b = slots~seed(folder)
  log~log(.Log~INFO, 'slots seeded:' a~FACTS + b~FACTS 'fact slots,' a~THEMES + b~THEMES 'themes; store' settings~db)
  price = .ShPrices~new~load(pkg || 'prices.src')~row(settings~model)
  if price == .nil then do
    say 'no price row for' settings~model 'in prices.src'
    return 2
  end

  hold = .ShHold~new(question, lexicon, sources, templates, log)
  hold~tenant = settings~tenant
  hold~facts = slots~guard
  hold~themes = slots~themes
  slots~themes~beforeModel(question)
  builder = .ShContextBuilder~new(hold, templates, '0.3', settings~tenant)
  builder~themes = slots~themes
  builder~keepLast = settings~keeplast

  ctx = folder || 'context' || .File~separator
  call SysMkDir ctx

  ledgerRequests = .array~new
  transcriptSizes = .array~new
  outputs = .array~new
  transcript = question

  first = builder~request(question, .nil, 0)
  ledgerRequests~append(first)
  transcriptSizes~append(.ShBlock~estimate(transcript))
  call writeRequest ctx, 'request_0', first
  log~log(.Log~INFO, 'request 0:' first~items 'blocks; policy' left(first[1]~sha256, 12) 'session' left(first[2]~sha256, 12))

  n = 0
  next = .nil
  do forever
    f = folder || 'reply_' || n || '.txt'
    if \.File~new(f)~exists then leave
    lines = .stream~new(f)~arrayIn
    replyText = lines~makeString('L', '0a'x)
    outputs~append(.ShBlock~estimate(replyText))
    v = hold~feed(lines)
    challenge = v~challenge
    turn = v~turn
    if turn == .nil then do       /* escalated or settled: price the round anyway */
      challenge = hold~challenge(v~flags, v~tags, lines~makeString('L', ' '))
      turn = hold~lastTurn
    end
    next = builder~request(question, turn, n + 1, lines)
    transcript = transcript || '0a'x || replyText || '0a'x || challenge~makeString('L', '0a'x)
    if .File~new(folder || 'reply_' || (n + 1) || '.txt')~exists then do
      ledgerRequests~append(next)
      transcriptSizes~append(.ShBlock~estimate(transcript))
      call writeRequest ctx, 'request_' || (n + 1), next
    end
    log~log(.Log~INFO, 'round' n v~verdict || ': ledger request' sumTokens(next) 'tokens, transcript' .ShBlock~estimate(transcript) 'tokens')
    n = n + 1
  end
  if outputs~items = 0 then do
    say 'no reply_0.txt yet: send context/request_0.txt'
    return 0
  end
  call writeRequest ctx, 'next_request', next

  /* the cache keys must not move: same policy and session bytes every round */
  policyHashes = .set~new
  sessionHashes = .set~new
  do req over ledgerRequests
    policyHashes~put(req[1]~sha256)
    sessionHashes~put(req[2]~sha256)
  end

  numeric digits 16
  lc = .ShCostModel~ledgerRun(ledgerRequests, outputs, price, settings~ttl)
  tc = .ShCostModel~transcriptRun(transcriptSizes, outputs, price, settings~ttl, .true)
  tu = .ShCostModel~transcriptRun(transcriptSizes, outputs, price, settings~ttl, .false)
  lu = 0
  inLedger = 0
  inTranscript = 0
  do r = 1 to ledgerRequests~items
    t = sumTokens(ledgerRequests[r])
    inLedger = inLedger + t
    inTranscript = inTranscript + transcriptSizes[r]
    lu = lu + (t * price~input + outputs[r] * price~output) / 1000000
  end

  report = .array~new
  report~append('Sleeper Hold v0.3 context and cost report. Architecture: Tom Dyer. Code: Claude (Opus 5.5).')
  report~append('Session:' folder)
  report~append('Model:' price~model '| prices from' price~source price~date '| TTL' settings~ttl '| tenant' settings~tenant '| keeplast' settings~keeplast)
  report~append('Token counts are estimates (characters / 4).')
  report~append('Policy block hash constant across' ledgerRequests~items 'requests:' (policyHashes~items = 1))
  report~append('Session block hash constant across' ledgerRequests~items 'requests:' (sessionHashes~items = 1))
  report~append('')
  report~append('round | ledger in | cache read | cache write | uncached | transcript in | output')
  lrows = lc[2]
  trows = tc[2]
  do r = 1 to lrows~items
    lr = lrows[r]
    tr = trows[r]
    report~append(lr[1] '|' lr[2] '|' lr[3] '|' lr[4] '|' lr[5] '|' tr[2] '|' lr[6])
  end
  report~append('')
  report~append('Input tokens, all requests: ledger' inLedger '| transcript' inTranscript)
  report~append('Cost (USD): ledger, cached' format(lc[1], , 6) '| ledger, uncached' format(lu, , 6))
  report~append('Cost (USD): transcript, cached' format(tc[1], , 6) '| transcript, uncached' format(tu[1], , 6))
  fable = .ShPrices~new~load(pkg || 'prices.src')~row('claude-fable-5-2')
  if fable \== .nil then do
    once = (.ShBlock~estimate(question) * fable~input + outputs[1] * fable~output) / 1000000
    report~append('Lower bound for one' fable~model 'call (question in, an answer as long as reply 0 out, thinking not counted):' format(once, , 6))
  end
  call writeLines ctx || 'costs.txt', report
  do l over report
    say l
  end
  slots~close
  log~log(.Log~INFO, 'report written to' ctx || 'costs.txt')
  return 0

::routine sumTokens
  use strict arg blocks
  t = 0
  do b over blocks
    t = t + b~tokens
  end
  return t

::routine writeRequest
  use strict arg dir, name, blocks
  text = .array~new
  do b over blocks
    text~append('=====' b~name 'sha256:' || b~sha256 'cache:' || word('no yes', b~cached + 1))
    text~append(b~text)
  end
  call writeLines dir || name || '.txt', text
  call writeLines dir || name || '.manifest', .ShContextBuilder~manifest(blocks)

::routine writeLines
  use strict arg file, lines
  s = .stream~new(file)
  s~open('write replace')
  do l over lines
    s~lineout(l)
  end
  s~close
