/* SleeperHoldContext.cls -- Sleeper Hold v0.2: context, caching and facts
 *
 *  Architecture: Tom Dyer
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-05
 *
 *  The hold talks to a model through a gateway. This file decides what the
 *  gateway sends each round, in an order that provider prompt caches can use:
 *
 *    POLICY   fixed for a policy version: the rules, the reply format and the
 *             whole template library, each template with an id (T-BOUNDS ...).
 *             Same bytes for every tenant and every question: cached once.
 *    SESSION  fixed for a question: tenant id, then the question. The tenant
 *             line comes first so no two tenants can share a cached prefix
 *             beyond the public policy (gateways that call a provider under
 *             one key otherwise share caches between customers).
 *    STATE    the ledger: live claims with ids and status. This replaces the
 *             transcript; it is the summary the model works from.
 *    TURN     this round only: system items from the ledger, supplied sources
 *             and registered facts in full, templates by id.
 *
 *  POLICY and SESSION end in cache breakpoints; STATE and TURN change every
 *  round and are sent uncached. Each block carries its SHA-256 (estate
 *  crypto.cls) so a cache hit can be predicted and audited: same hash, same
 *  bytes.
 *
 *  ShFactRegistry is the cross-session facts ledger. It admits a fact only
 *  with recorded provenance (TOOL, SOURCE or HUMAN). A model's reply, however
 *  confident, is testimony and is never admitted (P1).
 *
 *  ShCostModel prices a run from prices.src, with and without caching, so
 *  the ledger layout and the transcript layout can be compared on real runs.
 *  Token counts are estimates (characters / 4): no tokenizer is used.
 */

::requires "crypto.cls"
::requires "SleeperHold.cls"

/* ------------------------------------------------------------------ */
::class ShBlock public
::attribute name
::attribute text
::attribute sha256
::attribute chars
::attribute tokens
::attribute cached           /* ends in a cache breakpoint */

::method init
  use strict arg name, lines, cached = .false
  self~name = name
  self~text = lines~makeString('L', '0a'x)
  self~chars = length(self~text)
  self~tokens = .ShBlock~estimate(self~text)
  self~cached = cached
  self~sha256 = .ShBlock~digest(self~text)

::method estimate class
  /* an estimate, not a token count: characters / 4, rounded up */
  use strict arg text
  return (length(text) + 3) % 4

::method digest class
  /* SHA-256 through the estate's crypto.cls, memoised: the policy block is
     the same bytes every round                                          */
  expose memo
  use strict arg text
  if \var('memo') then memo = .table~new
  if memo~hasIndex(text) then return memo[text]
  d = .SHA256~new(text)~digest
  memo[text] = d
  return d

/* ------------------------------------------------------------------ */
::class ShContextBuilder public

::attribute policyVersion
::attribute tenant
::attribute keepLast         /* also send the model's last reply verbatim */

::method init
  expose hold templates
  use strict arg hold, templates, policyVersion = '0.2', tenant = 'PUBLIC'
  self~policyVersion = policyVersion
  self~tenant = tenant
  self~keepLast = .false

::method policyBlock
  expose templates
  out = .array~new
  out~append('SLEEPER HOLD POLICY' self~policyVersion)
  out~append(.ShTemplates~CLAUSE)
  out~append('Reply format:' .ShTemplates~CONSOLIDATE)
  out~append('Each turn names templates by id. Apply every named template to your current answer.')
  out~append('System items in a turn are facts from the ledger, not opinions. Supplied sources and registered facts are documentary evidence.')
  out~append('Templates:')
  do row over templates~ordered
    out~append('[T-' || row~tag || ']' row~text)
  end
  return .ShBlock~new('POLICY', out, .true)

::method sessionBlock
  use strict arg question
  out = .array~of('TENANT' self~tenant, 'QUESTION:' question)
  return .ShBlock~new('SESSION', out, .true)

::method stateBlock
  /* the ledger as the model's working summary: one line per live claim */
  expose hold
  use strict arg lastReply = .nil
  out = .array~new
  round = hold~round
  out~append('LEDGER after round' round '(keep these ids):')
  do c over hold~claims
    if c~lastRound < round - 1 & c~status \= 'VERIFIED' then iterate
    out~append('[' || c~id || ']' c~status || ':' c~text)
  end
  if self~keepLast & lastReply \== .nil then do
    out~append('YOUR LAST REPLY:')
    do l over lastReply
      out~append(l)
    end
  end
  return .ShBlock~new('STATE', out, .false)

::method turnBlock
  use strict arg turn, nextRound
  out = .array~of('TURN' nextRound)
  n = 0
  if turn \== .nil then do
    do item over turn~system
      n = n + 1
      out~append(n || '. System:' item)
    end
    do item over turn~sources
      n = n + 1
      out~append(n || '.' item)
    end
    do item over turn~facts
      n = n + 1
      out~append(n || '.' item)
    end
    ids = ''
    do t over turn~templates
      ids = ids 'T-' || t
    end
    if ids \= '' then do
      n = n + 1
      out~append(n || '. Apply:' strip(ids))
    end
  end
  else out~append('Answer the question.')
  out~append('Then reply under the reply format.')
  return .ShBlock~new('TURN', out, .false)

::method request
  /* the blocks for the next request, in cache order */
  use strict arg question, turn, nextRound, lastReply = .nil
  blocks = .array~new
  blocks~append(self~policyBlock)
  blocks~append(self~sessionBlock(question))
  if nextRound > 0 then blocks~append(self~stateBlock(lastReply))
  blocks~append(self~turnBlock(turn, nextRound))
  return blocks

::method manifest class
  use strict arg blocks
  out = .array~of('# block | sha256 | chars | est. tokens | cache breakpoint')
  do b over blocks
    out~append(b~name '|' b~sha256 '|' b~chars '|' b~tokens '|' word('no yes', b~cached + 1))
  end
  return out

/* ------------------------------------------------------------------ */
::class ShPrices public
/* prices.src: model|input|output|write5m|write1h|hit|min_cache_tokens|source|date
   USD per million tokens. Only figures read from the provider's page.   */

::method init
  expose rows
  rows = .directory~new

::method load
  expose rows
  use strict arg file
  do line over .stream~new(file)~arrayIn
    if strip(line) = '' | left(strip(line), 1) = '#' then iterate
    parse var line model '|' inp '|' outp '|' w5 '|' w1 '|' hit '|' mincache '|' src '|' dt
    d = .directory~new
    d~model = strip(model)
    d~input = strip(inp)
    d~output = strip(outp)
    d~write5m = strip(w5)
    d~write1h = strip(w1)
    d~hit = strip(hit)
    d~minCache = strip(mincache)
    d~source = strip(src)
    d~date = strip(dt)
    rows[d~model] = d
  end
  return self

::method row
  expose rows
  use strict arg model
  return rows[model]

/* ------------------------------------------------------------------ */
::class ShCostModel public
/* Prices one run. A run is a list of requests; each request is either a
   list of blocks (ledger layout) or a transcript (all earlier text, then
   the new text). Within the TTL a cached prefix with the same hash is read;
   a new or changed prefix is written. Prefixes shorter than the model's
   minimum are not cached. Output is priced the same in both layouts.     */

::method ledgerRun class
  use strict arg requests, outputs, price, ttl = '5m'
  numeric digits 16
  write = price~write5m
  if ttl = '1h' then write = price~write1h
  prev = .directory~new        /* breakpoint position -> hash cached */
  total = 0
  rows = .array~new
  do r = 1 to requests~items
    blocks = requests[r]
    cum = 0
    covered = 0                /* tokens up to the last cacheable breakpoint */
    coveredHash = ''
    readTok = 0
    writeTok = 0
    key = ''
    do b over blocks
      cum = cum + b~tokens
      key = key || b~sha256
      if \b~cached then iterate
      if cum < price~minCache then iterate
      if prev~hasIndex(key) then readTok = cum
      else writeTok = cum - readTok
      covered = cum
      prev[key] = 1
    end
    tokensIn = cum
    plain = tokensIn - covered
    costIn = (readTok * price~hit + writeTok * write + plain * price~input) / 1000000
    costOut = outputs[r] * price~output / 1000000
    total = total + costIn + costOut
    rows~append(.array~of(r - 1, tokensIn, readTok, writeTok, plain, outputs[r], costIn + costOut))
  end
  return .array~of(total, rows)

::method transcriptRun class
  /* conversation resent each round, automatic caching on the whole prefix */
  use strict arg sizes, outputs, price, ttl = '5m', cache = .true
  numeric digits 16
  write = price~write5m
  if ttl = '1h' then write = price~write1h
  total = 0
  rows = .array~new
  prevTotal = 0
  do r = 1 to sizes~items
    tokensIn = sizes[r]
    readTok = 0
    writeTok = 0
    if cache & tokensIn >= price~minCache then do
      if prevTotal >= price~minCache then readTok = prevTotal
      writeTok = tokensIn - readTok
    end
    plain = tokensIn - readTok - writeTok
    costIn = (readTok * price~hit + writeTok * write + plain * price~input) / 1000000
    costOut = outputs[r] * price~output / 1000000
    total = total + costIn + costOut
    rows~append(.array~of(r - 1, tokensIn, readTok, writeTok, plain, outputs[r], costIn + costOut))
    prevTotal = tokensIn   /* the next request reads this prompt from cache; the reply is written then */
  end
  return .array~of(total, rows)

/* ------------------------------------------------------------------ */
::class ShFactRegistry public
/* The facts ledger across sessions. facts.src, one entry per paragraph:
     FACT: F1
     TEXT: the fact, one line
     MATCH: phrase & phrase      (every phrase must appear in a claim)
     PROVENANCE: TOOL | SOURCE | HUMAN
     REF: where it was checked (URL, document, approver)
     SCOPE: PUBLIC | <tenant id>
     EXPIRES: yyyy-mm-dd
     SOURCE: optional NAME of a sources.src entry that says the same
   Admission refuses any entry without provenance, reference or expiry,
   and refuses model testimony outright.                                  */

::attribute refused          /* array of "id: reason" for entries not admitted */

::method init
  expose entries
  entries = .array~new
  self~refused = .array~new

::method load
  use strict arg file
  if \.File~new(file)~exists then return self
  e = .nil
  do line over .stream~new(file)~arrayIn
    if strip(line) = '' | left(strip(line), 1) = '#' then do
      if e \== .nil then self~offer(e)
      e = .nil
      iterate
    end
    parse var line key ':' val
    key = upper(strip(key))
    if e == .nil then e = .directory~new
    e[key] = strip(val)
  end
  if e \== .nil then self~offer(e)
  return self

::method offer
  /* admit an entry, or record why not; answers '' when admitted */
  expose entries
  use strict arg e
  reason = .ShFactRegistry~check(e)
  if reason \= '' then do
    self~refused~append(e~fact || ':' reason)
    return reason
  end
  f = .directory~new
  f~id = e~fact
  f~text = e~text
  f~ref = e~ref
  f~provenance = upper(e~provenance)
  f~scope = e~scope
  f~expires = e~expires
  f~source = ''
  if e~hasIndex('SOURCE') then f~source = e~source   /* NAME of a sources.src entry with the same text */
  f~match = .array~new
  do p over e~match~makeArray('&')
    if strip(p) \= '' then f~match~append(lower(strip(p)))
  end
  f~sha256 = .ShBlock~digest(e~text)
  entries~append(f)
  return ''

::method check class
  use strict arg e
  do k over .array~of('FACT', 'TEXT', 'MATCH', 'PROVENANCE', 'REF', 'SCOPE', 'EXPIRES')
    if \e~hasIndex(k) then return 'missing' k
    if strip(e[k]) = '' then return 'missing' k
  end
  p = upper(e~provenance)
  if p = 'MODEL' | p = 'TESTIMONY' | p = 'CLAIM' then return 'a model reply is testimony, not a fact (P1)'
  if wordpos(p, 'TOOL SOURCE HUMAN') = 0 then return 'provenance must be TOOL, SOURCE or HUMAN'
  if \.ShFactRegistry~isDate(e~expires) then return 'EXPIRES must be yyyy-mm-dd'
  return ''

::method fromClaim class
  /* the route a hold might be tempted to take; always refused */
  use strict arg claim
  return 'refused: [' || claim~id || '] is a model claim; a model reply is testimony, not a fact (P1)'

::method isDate class
  use strict arg d
  parse var d y '-' m '-' dd
  if \(datatype(y, 'W') & datatype(m, 'W') & datatype(dd, 'W')) then return .false
  return length(y) = 4 & length(m) = 2 & length(dd) = 2

::method lookup
  /* live facts in scope whose MATCH phrases all appear in the text */
  expose entries
  use strict arg text, tenant = 'PUBLIC', today = (date('S'))
  n = .ShText~normal(text)
  out = .array~new
  do f over entries
    if f~scope \= 'PUBLIC' & f~scope \= tenant then iterate
    if changestr('-', f~expires, '') < today then iterate
    hit = .true
    do m over f~match
      if pos(m, n) = 0 then do
        hit = .false
        leave
      end
    end
    if hit then out~append(f)
  end
  return out

::method items
  expose entries
  return entries~items
