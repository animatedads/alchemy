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
 *  v0.3: the SLOTS block (theme slot register, SleeperHoldSlots.cls) sits
 *  after SESSION with the third cache breakpoint: an index line per theme,
 *  then the full slots of the themes loaded this session. It changes only
 *  when a theme is reloaded or a slot is stored, so it caches between those.
 *  The v0.2 facts registry (ShFactRegistry, facts.src) is superseded by the
 *  fact guard's slotted registry (FactRegistry.cls), Tom Dyer's schema of
 *  29 Nov 2026; P1 holds there too: no fact is admitted from a reply.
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
::attribute themes           /* an ShThemeRegister, or .nil: adds the SLOTS block */

::method init
  expose hold templates
  use strict arg hold, templates, policyVersion = '0.3', tenant = 'PUBLIC'
  self~policyVersion = policyVersion
  self~tenant = tenant
  self~keepLast = .false
  self~themes = .nil

::method policyBlock
  expose templates
  out = .array~new
  out~append('SLEEPER HOLD POLICY' self~policyVersion)
  out~append(.ShTemplates~CLAUSE)
  out~append('Reply format:' .ShTemplates~CONSOLIDATE)
  out~append('Each turn names templates by id. Apply every named template to your current answer.')
  out~append('System items in a turn are facts from the ledger, not opinions. Supplied sources and registered facts are documentary evidence. Theme slots record decisions, artefacts and commitments: reuse or extend a listed artefact rather than rebuilding it.')
  out~append('Templates:')
  do row over templates~ordered
    out~append('[T-' || row~tag || ']' row~text)
  end
  return .ShBlock~new('POLICY', out, .true)

::method sessionBlock
  use strict arg question
  out = .array~of('TENANT' self~tenant, 'QUESTION:' question)
  return .ShBlock~new('SESSION', out, .true)

::method slotsBlock
  /* the theme slot register: index, then the slots loaded this session */
  out = .array~of('SLOT REGISTER (themes, by id):')
  do l over self~themes~indexLines
    out~append(l)
  end
  ids = .array~new
  do id over self~themes~order
    if self~themes~loaded~hasIndex(id) then ids~append(id)
  end
  if ids~items > 0 then out~append('LOADED THEME SLOTS:')
  do id over ids
    do l over self~themes~reloadLines(id)
      out~append(l)
    end
  end
  return .ShBlock~new('SLOTS', out, .true)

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
  if self~themes \== .nil then if self~themes~order~items > 0 then blocks~append(self~slotsBlock)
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

