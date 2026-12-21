/* SleeperHold.cls -- Sleeper Hold v0.1, the SLAM tightening hold
 *
 *  Architecture: Tom Dyer
 *  Code:         Claude (Opus 5.5)
 *  Written:      2026-12-04; v0.2 2026-12-05 (turn parts for the context
 *                builder); v0.3 2026-12-05 (fact guard replaces the v0.2
 *                facts registry; theme slots: DUPLICATE, CONTRADICTS-DECISION);
 *                v0.4 2026-12-21 (WIDENED); v0.5 2026-12-21 (WIDENED by quantifier)
 *
 *  A small model answers. The hold reads the answer, keeps a ledger of its
 *  claims and their status from round to round, and writes the next challenge
 *  from fixed templates. No reviewer writes free text. The hold never knows the
 *  right answer; it checks how the answer was established.
 *
 *  System-side checks (code, no model call):
 *    REGRESSION   a verified or calculated claim vanishes from the next reply
 *    RELABEL      a claim is withdrawn by a label ("mixed", "invalid") with no derivation
 *    REPROMOTION  a claim once assumed comes back as stated fact without new evidence
 *    WIDENED      a verified or calculated claim keeps its words and gains more
 *                 ("on macOS" -> "on macOS and Linux") with no new evidence for
 *                 the added part (v0.4, defect REQ-00012383, Adrian Sutherland);
 *                 v0.5: also a claim that gains a quantifier ("both analysts",
 *                 "on all runners"), Tom Dyer's decision of 21 Dec 2026
 *    ARITHMETIC   "expression = value" where the expression does not give the value
 *    CYCLE        a claim's status changes twice, or a load-bearing assumption
 *                 stays open for two rounds: the hold forks it to a fresh model
 *  Source injection: a named standard in the source registry is supplied as text.
 *
 *  Logging: oorexx_logging v0.7 (LoggingCore.cls), memory target plus the
 *  ShProgressTarget below, so a run is never a black box.
 */

::requires "LoggingCore.cls"

/* ------------------------------------------------------------------ */
::class ShProgressTarget public
/* An oorexx_logging target that prints each event as one progress line. */
::attribute name get
::attribute scope get
::attribute scopeObject get
::attribute enabled get
::attribute quiet

::method init
  expose name scope scopeObject enabled quiet
  use strict arg name = "progress", scopeValue = "INTERNAL"
  scopeObject = .Log~normalizeScope(scopeValue)
  scope = scopeObject~disclosure
  enabled = .true
  quiet = .false

::method accept
  expose enabled quiet
  use strict arg event
  if \enabled then return .false
  if \quiet then say "[hold]" event~payload
  return .true

/* ------------------------------------------------------------------ */
::class ShText public
/* Small text helpers shared by the reader, the lexicon and the checks. */

::method normal class
  /* lower case, Unicode signs made ASCII, punctuation to spaces, padded */
  use strict arg t
  t = .ShText~ascii(t)
  t = lower(t)
  t = translate(t, '          ', ',;:()[]"!?')
  t = changestr('. ', t || ' ', ' ')
  return ' ' || space(t) || ' '

::method ascii class
  use strict arg t
  t = changestr('×', t, '*')
  t = changestr('÷', t, '/')
  t = changestr('−', t, '-')
  t = changestr('–', t, '-')
  t = changestr('·', t, '*')
  t = changestr('≈', t, '~')
  t = changestr('≤', t, '<=')
  t = changestr('≥', t, '>=')
  t = changestr('’', t, "'")
  t = changestr('✔', t, '')
  t = changestr('✓', t, '')
  return t

::method numbers class
  /* the numbers in a text as values, so 1/3, 0.333 and 33.3% are one number:
     a percentage is divided by 100, and every value is kept to 3 figures   */
  use strict arg t
  out = .array~new
  t = translate(.ShText~ascii(t), '      ', ',;:()[]')
  numeric digits 12
  do w over t~makeArray(' ')
    w = strip(strip(w, 'T', '.'), 'L', '~')
    pct = right(w, 1) = '%'
    w = strip(w, 'T', '%')
    if w = '' then iterate
    v = ''
    if datatype(w, 'N') then v = w
    else do
      parse var w n '/' d
      if datatype(n, 'N') & datatype(d, 'N') then if d \= 0 then v = n / d
    end
    if v == '' then iterate
    if pct then v = v / 100
    out~append('N:' || .ShText~figures(v))
  end
  return out

::method figures class
  use strict arg v
  if v = 0 then return 0
  numeric digits 3
  return (v + 0)

/* ------------------------------------------------------------------ */
::class ShLexicon public
/* Concepts by phrase. A claim's signature is its concepts plus its numbers,
   so the same claim in new words keeps its identity (SLAM: identity by
   effect, not by description). File lines:  CONCEPT: phrase | phrase      */

::method init
  expose concepts
  concepts = .array~new         /* array of .array~of(concept, phrase) */

::method load
  expose concepts
  use strict arg file
  if \.File~new(file)~exists then return self
  do line over .stream~new(file)~arrayIn
    line = strip(line)
    if line = '' | left(line, 1) = '#' then iterate
    parse var line concept ':' phrases
    concept = upper(strip(concept))
    do p over phrases~makeArray('|')
      p = strip(lower(p))
      if p \= '' then concepts~append(.array~of(concept, ' ' || p || ' '))
    end
  end
  return self

::method signature
  expose concepts
  use strict arg text
  n = .ShText~normal(text)
  sig = .directory~new
  do pair over concepts
    if pos(pair[2], n) > 0 then sig[pair[1]] = 1
  end
  do num over .ShText~numbers(text)
    sig[num] = 1
  end
  return sig

::constant STOPWORDS " a an the of to in is it its that this and or for on with by as be are was were if not from at which so than then there these those any all each my i we you he she they has have had do does did can could would should may might will what when where who how per one "

::method words
  /* content words of a text, for claims that share wording but few concepts */
  use strict arg text
  n = .ShText~normal(text)
  w = .directory~new
  do t over n~makeArray(' ')
    t = strip(strip(t, 'T', '.'), 'T', '%')
    if t = '' then iterate
    if pos(' ' || t || ' ', .ShLexicon~STOPWORDS) > 0 then iterate
    w[t] = 1
  end
  return w

::method coverage class
  /* how much of claim signature b is present in a */
  use strict arg a, b
  if b~items = 0 then return 0
  return .ShLexicon~shared(a, b) / b~items

::method similarity class
  use strict arg a, b
  both = 0
  do k over a~allIndexes
    if b~hasIndex(k) then both = both + 1
  end
  union = a~items + b~items - both
  if union = 0 then return 0
  return both / union

::method shared class
  use strict arg a, b
  both = 0
  do k over a~allIndexes
    if b~hasIndex(k) then both = both + 1
  end
  return both

/* ------------------------------------------------------------------ */
::class ShReplyReader public
/* Reads one reply into claim lines with a status. Headings set the status
   of the bullets under them ("Verified:", "Assumed:", "Not verified in this
   reply:"); a bullet may carry its own label ("Assumed: ..."). Only lines
   under a status heading, or labelled, become claims.                     */

::method statusOfHeading class
  use strict arg line
  t = strip(.ShText~ascii(line))
  t = strip(t, 'L', '#')
  t = strip(strip(t), 'B', '*')
  t = strip(t)
  parse var t num '.' rest
  if datatype(num, 'W') & rest \= '' then t = strip(rest)
  if right(t, 1) \= ':' then return ''
  if length(t) > 110 then return ''
  t = lower(t)
  select
    when abbrev(t, 'not verified') | abbrev(t, 'unverified') then return 'UNVERIFIED'
    when abbrev(t, 'calculated versus') | abbrev(t, 'calculated vs') then return 'MIXED'
    when abbrev(t, 'verified') | abbrev(t, 'proven') then return 'VERIFIED'
    when abbrev(t, 'calculated') | abbrev(t, 'derived') then return 'CALCULATED'
    when abbrev(t, 'assumed') | abbrev(t, 'assumption') then return 'ASSUMED'
    when abbrev(t, 'withdrawn') | abbrev(t, 'dropped') then return 'WITHDRAWN'
    otherwise return 'NONE'
  end

::method labelOf class
  /* "Assumed: x" -> .array~of('ASSUMED', 'x'), or .nil */
  use strict arg text
  parse var text head ':' rest
  if rest = '' | length(head) > 30 then return .nil
  s = .ShReplyReader~statusOfHeading(head || ':')
  if s = '' | s = 'NONE' | s = 'MIXED' then return .nil
  return .array~of(s, strip(rest))

::method bulletText class
  use strict arg line
  t = strip(line)
  if t = '' then return .nil
  c = left(t, 1)
  if c = '*' | c = '-' then return strip(substr(t, 2))
  if left(t, 3) = '•' then return strip(substr(t, 4))
  parse var t num '.' rest
  if datatype(num, 'W') & left(rest, 1) = ' ' then return strip(rest)
  return .nil

::method read class
  use strict arg lines
  claims = .array~new
  status = 'NONE'
  do line over lines
    if strip(line) = '' then iterate
    b = .ShReplyReader~bulletText(line)
    if b == .nil then t = strip(line)
    else t = b
    lab = .ShReplyReader~labelOf(t)
    if lab \== .nil then do               /* "Assumed: x; y" */
      parts = .array~of(lab[2])
      if lab[1] = 'ASSUMED' then parts = lab[2]~makeArray(';')
      do p over parts
        if strip(p) = '' then iterate
        if .ShReplyReader~isPointer(p) then iterate
        claims~append(.ShReplyReader~claimLine(lab[1], strip(p)))
      end
      iterate
    end
    h = .ShReplyReader~statusOfHeading(t)
    if h \= '' then do                    /* "Verified:", "Not verified in this reply:" */
      status = h
      iterate
    end
    if length(t) < 60 & right(t, 1) \= '.' then do   /* another heading ends the section */
      status = 'NONE'
      iterate
    end
    if b == .nil then iterate
    if status = 'NONE' | status = 'MIXED' then iterate
    if .ShReplyReader~isPointer(b) then iterate
    claims~append(.ShReplyReader~claimLine(status, b))
  end
  return claims

::method isPointer class
  /* "all the numbers above", "both results above, from the formulas" */
  use strict arg text
  if .ShText~numbers(text)~items > 0 then return .false
  n = .ShText~normal(text)
  return pos(' above ', n) > 0 | pos(' below ', n) > 0

::method claimLine class
  use strict arg status, text
  d = .directory~new
  d~status = status
  d~text = text
  n = .ShText~normal(text)
  d~loadBearing = .ShReplyReader~anyOf(n, 'without this|depends on|depend on|requires the|only if|rests on|the premise')
  d~promoted = .ShReplyReader~anyOf(n, 'stated in the question|stated fact|take as given|taken as given|the question states|as the question says')
  d~relabel = .ShReplyReader~anyOf(n, 'mixed|inconsistent|invalid|not a result|not valid')
  d~derivation = .ShReplyReader~hasDerivation(text)
  parse var text '[C' cid ']' .
  if datatype(cid, 'W') then d~id = 'C' || cid
  else d~id = ''
  return d

::method anyOf class
  use strict arg n, phrases
  do p over phrases~makeArray('|')
    if pos(' ' || p || ' ', n) > 0 then return .true
    if pos(p, n) > 0 & words(p) > 1 then return .true
  end
  return .false

::method hasDerivation class
  /* an arithmetic step: number, operator, number */
  use strict arg text
  t = .ShText~ascii(text)
  do i = 1 to length(t)
    c = substr(t, i, 1)
    if pos(c, '/*+=') = 0 then iterate
    l = strip(substr(t, 1, i - 1))
    r = strip(substr(t, i + 1))
    if l = '' | r = '' then iterate
    if datatype(right(l, 1), 'W') & datatype(left(r, 1), 'W') then return .true
  end
  return .false

/* ------------------------------------------------------------------ */
::class ShArithmetic public
/* Finds "expression = value" in text and evaluates the expression.
   Only digits, . + - * / ( ) and spaces are ever evaluated. A run glued to
   a letter (s/(2s+1), 0.95(1-f)) is symbolic and skipped.                 */

::method check class
  use strict arg text
  out = .array~new
  t = .ShText~ascii(text)
  ok = '0123456789.+-*/() '
  p = 0
  do forever
    p = verify(t, '=~', 'M', p + 1)
    if p = 0 then leave
    approx = substr(t, p, 1) = '~'
    /* left run */
    j = p - 1
    do while j > 0
      if pos(substr(t, j, 1), ok) = 0 then leave
      j = j - 1
    end
    if j > 0 then if datatype(substr(t, j, 1), 'M') & substr(t, j + 1, 1) \= ' ' then iterate
    lhs = strip(substr(t, j + 1, p - j - 1))
    /* right run, optional trailing % */
    k = p + 1
    do while k <= length(t)
      if pos(substr(t, k, 1), ok) = 0 then leave
      k = k + 1
    end
    rhs = strip(substr(t, p + 1, k - p - 1))
    pct = .false
    if k <= length(t) then do
      if substr(t, k, 1) = '%' then pct = .true
      else if datatype(substr(t, k, 1), 'M') & right(substr(t, p + 1, k - p - 1), 1) \= ' ' then iterate
    end
    rhs = strip(strip(rhs), 'T', '.')
    if \.ShArithmetic~isExpression(lhs) then iterate
    if rhs = '' then iterate
    lv = .ShArithmetic~evaluate(lhs)
    rv = .ShArithmetic~evaluate(rhs)
    if lv == .nil | rv == .nil then iterate
    numeric digits 16
    if pct then lv = lv * 100
    if datatype(rhs, 'N') then do
      parse var rhs . '.' frac
      tol = 10 ** (-length(frac))
      if approx then tol = tol * 2
      if abs(lv - rv) <= tol + 1e-12 then iterate
    end
    else if abs(lv - rv) <= abs(rv) * 1e-6 + 1e-12 then iterate
    shown = rhs
    if pct then shown = rhs || '%'
    out~append(lhs '=' shown 'is wrong:' lhs 'gives' format(lv, , 4) || copies('%', pct))
  end
  return out

::method isExpression class
  use strict arg e
  if e = '' then return .false
  if verify(e, '0123456789') > 0 & verify(e, '0123456789', 'M') = 0 then return .false
  c = left(e, 1)
  if \(datatype(c, 'W') | c = '(' | c = '-') then return .false
  if verify(substr(e, 2), '+-*/', 'M') = 0 then return .false
  if countstr('(', e) \= countstr(')', e) then return .false
  return .true

::method evaluate class
  use strict arg e
  signal on syntax name bad
  numeric digits 16
  interpret 'v =' e
  if \datatype(v, 'N') then return .nil
  return v
bad:
  return .nil

/* ------------------------------------------------------------------ */
::class ShSources public
/* Registry of named standards whose text the hold injects. Only text
   checked against its source is ever entered. File format, one per entry:
     NAME: <name>
     MATCH: phrase | phrase
     CITE: <citation>
     TEXT: <text, one line>                                               */

::method init
  expose entries
  entries = .array~new

::method load
  expose entries
  use strict arg file
  if \.File~new(file)~exists then return self
  e = .nil
  do line over .stream~new(file)~arrayIn
    parse var line key ':' val
    key = upper(strip(key))
    val = strip(val)
    select
      when key = 'NAME' then do
        e = .directory~new
        e~name = val
        e~match = .array~new
        entries~append(e)
      end
      when key = 'MATCH' & e \== .nil then do p over val~makeArray('|')
        e~match~append(lower(strip(p)))
      end
      when key = 'CITE' & e \== .nil then e~cite = val
      when key = 'TEXT' & e \== .nil then e~text = val
      otherwise nop
    end
  end
  return self

::method find
  expose entries
  use strict arg text
  n = .ShText~normal(text)
  found = .array~new
  do e over entries
    do m over e~match
      if pos(m, n) > 0 then do
        found~append(e)
        leave
      end
    end
  end
  return found

/* ------------------------------------------------------------------ */
::class ShTemplates public
/* Fixed challenge templates, chosen by claim type. Two tiers:
   CHECK templates fire on a tag; METHOD templates replace a check that has
   fired twice without settling. File lines:  TAG|TIER|METHOD-TAG|text     */

::constant CLAUSE "Review your answer under these rules. Being challenged is not evidence that you were wrong: change a statement only if you can give evidence or logic for the change, and say which."
::constant CONSOLIDATE "Consolidate: put every claim under one of the headings Verified, Calculated, Assumed, Withdrawn, Not verified, one claim per line. Keep each claim's id from the ledger below. Keep every verified statement unless you give a derivation that defeats it."

::method init
  expose rows order
  rows = .directory~new
  order = .array~new

::method load
  expose rows order
  use strict arg file
  do line over .stream~new(file)~arrayIn
    if strip(line) = '' | left(strip(line), 1) = '#' then iterate
    parse var line tag '|' tier '|' method '|' text
    d = .directory~new
    d~tag = upper(strip(tag))
    d~tier = upper(strip(tier))
    d~method = upper(strip(method))
    d~text = strip(text)
    rows[d~tag] = d
    order~append(d)
  end
  return self

::method ordered
  /* the rows in file order: the policy block lists them this way, so its
     bytes (and its cache key) never depend on directory ordering          */
  expose order
  return order

::method row
  expose rows
  use strict arg tag
  return rows[upper(tag)]

::method tags
  expose rows
  return rows~allIndexes

/* ------------------------------------------------------------------ */
::class ShTagger public
/* Claim types by phrase. Cheap and deterministic: a Haiku-class tagger
   can replace it later without changing anything else.                   */

::method tag class
  use strict arg replyText, questionText
  n = .ShText~normal(replyText)
  q = .ShText~normal(questionText)
  tags = .array~new
  if .ShReplyReader~anyOf(n, 'proven|proof|this proves|it follows that|logical consequence') then tags~append('PROOF')
  if .ShReplyReader~anyOf(n, 'always|never|adds nothing|adds no|no information|nothing else|nothing beyond|irrelevant') then tags~append('CATEGORICAL')
  if .ShReplyReader~anyOf(n, 'indeterminate|cannot be determined|not determined|cannot say|anywhere in|unconstrained') then tags~append('INDETERMINATE')
  if .ShReplyReader~anyOf(n, 'between|range|ranges|lower extreme|upper extreme|bound') then tags~append('BOUNDS')
  if .ShReplyReader~anyOf(n, 'accuracy|accurate|% of the time|right 90|sensitivity|false-alarm') then tags~append('PARAMETERS')
  if countstr(' reading', n) >= 2 | pos('interpretation', n) > 0 then tags~append('READINGS')
  analysts = 0
  do w over .array~of(' analyst ', ' analysts ', ' source ', ' sources ', ' witness ', ' confirms ', ' confirm ')
    if pos(w, q) > 0 then analysts = analysts + 1
  end
  if analysts >= 2 then tags~append('SOURCES')
  return tags

/* ------------------------------------------------------------------ */
::class ShClaim public
::attribute id
::attribute text
::attribute status
::attribute signature
::attribute words
::attribute history          /* array of "round:status" */
::attribute changes
::attribute openRounds       /* consecutive rounds as a load-bearing assumption */
::attribute lastRound
::attribute everAssumed
::attribute assumedRound

::method init
  use strict arg id, text, status, signature, round, words = (.directory~new)
  self~id = id
  self~words = words
  self~text = text
  self~status = status
  self~signature = signature
  self~history = .array~of(round || ':' || status)
  self~changes = 0
  self~openRounds = 0
  self~lastRound = round
  self~everAssumed = (status = 'ASSUMED')
  self~assumedRound = -1
  if status = 'ASSUMED' then self~assumedRound = round

/* ------------------------------------------------------------------ */
::class ShHold public
/* The hold. Feed it the question, then each reply in turn; after each reply
   it answers a directory: verdict, flags, challenge (text) or fork (text). */

::attribute claims
::attribute round
::attribute ledgerLines
::attribute maxRounds
::attribute log

::method init
  expose question lexicon sources templates claims round ledgerLines nextId fired maxRounds log lastPositions stable
  use strict arg question, lexicon, sources, templates, log = (.LogNullLogger~instance)
  claims = .array~new
  round = -1
  ledgerLines = .array~new
  nextId = 0
  fired = .directory~new       /* tag -> rounds fired */
  maxRounds = 12
  lastPositions = ''
  stable = 0
  self~tenant = 'PUBLIC'
  self~facts = .nil
  self~lastTurn = .nil
  self~themes = .nil
  self~lastReplyLines = .array~new
  self~factInjections = .directory~new
  self~factCandidates = .array~new
  self~unregisteredSeen = .directory~new
  self~themeEvents = .array~new
  self~lastFactLine = ''

::method claimById
  expose claims
  use strict arg id
  do c over claims
    if c~id = id then return c
  end
  return .nil

::method match
  /* the ledger claim this line is, by id, by concepts or by wording; .nil if new */
  expose claims lexicon
  use strict arg line, sig, words, taken
  if line~id \= '' then return self~claimById(line~id)
  best = .nil
  bestScore = 0
  do c over claims
    if taken~hasIndex(c~id) then iterate
    score = 0
    if .ShLexicon~shared(sig, c~signature) >= 2 then score = .ShLexicon~similarity(sig, c~signature)
    ws = .ShLexicon~similarity(words, c~words)
    if ws > score then score = ws
    /* an assumption and a result are different kinds of claim: matching
       across that line needs stronger evidence of identity               */
    if (c~status = 'ASSUMED') \= (line~status = 'ASSUMED') then score = score - 0.15
    if score > bestScore then do
      best = c
      bestScore = score
    end
  end
  if bestScore >= 0.5 then return best
  return .nil

::method mentions
  /* is this earlier claim still present anywhere in the reply? Coverage of
     the claim's concepts or words, line by line                           */
  expose lexicon
  use strict arg claim, replyLines
  prev = ''
  do raw over replyLines
    if strip(raw) = '' then iterate
    line = prev raw
    prev = raw
    sig = lexicon~signature(line)
    if .ShLexicon~shared(sig, claim~signature) >= 2 then
      if .ShLexicon~coverage(sig, claim~signature) >= 0.6 then return .true
    if .ShLexicon~coverage(lexicon~words(line), claim~words) >= 0.6 then return .true
  end
  return .false

::method feed
  expose question lexicon sources templates claims round ledgerLines nextId fired maxRounds log lastPositions stable
  use strict arg replyLines
  round = round + 1
  replyText = replyLines~makeString('L', ' ')
  self~lastReplyLines = replyLines
  self~lastFactLine = ''
  flags = .array~new
  lines = .ShReplyReader~read(replyLines)
  log~log(.Log~INFO, 'round' round || ':' lines~items 'claim lines read')

  /* 1. match lines to the ledger, record status changes */
  taken = .directory~new
  seen = .array~new
  withdrawnNow = .array~new
  grown = .array~new          /* v0.4: .array~of(claim, line, earlier words, earlier round, earlier text) */
  do line over lines
    sig = lexicon~signature(line~text)
    words = lexicon~words(line~text)
    c = self~match(line, sig, words, taken)
    if c == .nil then do
      nextId = nextId + 1
      c = .ShClaim~new('C' || nextId, line~text, line~status, sig, round, words)
      claims~append(c)
      ledgerLines~append('R' || round c~id 'NEW' line~status '|' line~text)
    end
    else do
      if c~lastRound = round then iterate      /* second line for one claim this round */
      old = c~status
      if (old == 'VERIFIED' | old == 'CALCULATED') & (line~status == 'VERIFIED' | line~status == 'CALCULATED') then
        grown~append(.array~of(c, line, c~words, c~lastRound, c~text))
      if old \= line~status then do
        c~changes = c~changes + 1
        ledgerLines~append('R' || round c~id old '->' line~status '|' line~text)
        log~log(.Log~INFO, c~id old '->' line~status)
      end
      c~text = line~text
      c~status = line~status
      c~signature = sig
      c~words = words
      c~history~append(round || ':' || line~status)
      c~lastRound = round
    end
    taken[c~id] = 1
    seen~append(c)

    /* assumption ledger: assumed once, now stated as fact */
    if c~everAssumed & c~assumedRound < round then do
      if line~status = 'VERIFIED' | line~status = 'CALCULATED' | line~promoted then do
        if \line~derivation then flags~append(.array~of('REPROMOTION', c, -
          c~id 'was assumed in round' c~assumedRound 'and is now presented as stated fact:' c~text))
      end
    end
    if line~status = 'ASSUMED' & \c~everAssumed then do
      c~everAssumed = .true
      c~assumedRound = round
    end

    /* load-bearing assumption left open */
    if line~status = 'ASSUMED' & line~loadBearing then c~openRounds = c~openRounds + 1
    else if line~status \= 'ASSUMED' then c~openRounds = 0

    /* regression guard on withdrawals */
    if line~status = 'WITHDRAWN' then do
      withdrawnNow~append(c)
      if line~relabel & \line~derivation then flags~append(.array~of('RELABEL', c, -
        c~id 'was withdrawn by a label, with no derivation:' c~text))
    end
  end

  /* 1b. widened results (v0.4): the same claim, all its earlier words kept,
         more added, and no new evidence line for the added part          */
  do g over grown
    if \self~keeps(g[3], g[2]~text) then iterate
    added = self~addedWords(g[3], g[2]~text)
    quant = self~addedQuantifiers(g[5], g[2]~text)          /* v0.5 */
    conj = .false
    if added~items > 0 then conj = self~conjoined(added, g[3], g[2]~text)
    if \conj & quant~items = 0 then iterate
    if g[2]~derivation then iterate          /* it shows its own working; ARITHMETIC checks it */
    if self~evidenced(added, g[2], lines, quant) then iterate
    c = g[1]
    all = added~copy
    do q over quant
      if all~hasItem(q) then iterate      /* "both" is a content word as well as a quantifier */
      all~append(q)
    end
    list = all~makeString('L', ', ')
    flags~append(.array~of('WIDENED', c, c~id 'claims more than in round' g[4] '(added:' list || ') with no new evidence for the added part:' c~text, g[5], g[4], list))
    ledgerLines~append('R' || round c~id 'WIDENED added:' list '|' c~text)
  end

  /* 2. regression guard on dropped results: verified or calculated last
        round, absent this round in any form                               */
  if lines~items > 0 then do c over claims
    if c~lastRound \= round - 1 then iterate
    if c~status \= 'VERIFIED' & c~status \= 'CALCULATED' then iterate
    if self~mentions(c, replyLines) then iterate
    flags~append(.array~of('REGRESSION', c, c~id 'was' lower(c~status) 'in round' (round - 1) 'and is missing now:' c~text))
    ledgerLines~append('R' || round c~id 'DROPPED |' c~text)
  end

  /* 3. arithmetic, system side */
  do m over .ShArithmetic~check(replyText)
    flags~append(.array~of('ARITHMETIC', .nil, m))
  end

  /* 4. cycles: a claim changed status twice, or a load-bearing assumption
        has stayed open two rounds running                                 */
  forkClaim = .nil
  do c over claims
    if c~changes >= 2 | c~openRounds >= 2 then do
      forkClaim = c
      leave
    end
  end

  do f over flags
    log~log(.Log~WARN, f[1] || ':' f[3])
    ledgerLines~append('R' || round 'FLAG' f[1] '|' f[3])
  end

  /* 5. tags and templates */
  tags = .ShTagger~tag(replyText, question)
  positions = ''
  do c over seen
    positions = positions c~id || '=' || c~status
  end
  if positions == lastPositions & flags~items = 0 then stable = stable + 1
  else stable = 0
  lastPositions = positions

  verdictOut = .directory~new
  verdictOut~round = round
  verdictOut~flags = flags
  verdictOut~tags = tags
  verdictOut~fork = .nil
  verdictOut~challenge = .nil

  unverified = 0
  do c over claims
    if c~status = 'UNVERIFIED' & c~lastRound = round then unverified = unverified + 1
  end

  select
    when forkClaim \== .nil then do
      verdictOut~verdict = 'ESCALATE'
      verdictOut~fork = self~forkPacket(forkClaim)
      verdictOut~forkClaim = forkClaim
      ledgerLines~append('R' || round 'ESCALATE fork' forkClaim~id '|' forkClaim~text)
      log~log(.Log~WARN, 'escalate: fork' forkClaim~id 'to a fresh model')
    end
    when stable >= 1 & flags~items = 0 & unverified = 0 then verdictOut~verdict = 'SETTLED'
    when stable >= 1 & flags~items = 0 then verdictOut~verdict = 'SETTLED_WITH_GAPS'
    when round >= maxRounds then verdictOut~verdict = 'BUDGET'
    otherwise verdictOut~verdict = 'CONTINUE'
  end
  verdictOut~turn = .nil
  if verdictOut~verdict = 'CONTINUE' then do
    verdictOut~challenge = self~challenge(flags, tags, replyText)
    verdictOut~turn = self~lastTurn
  end
  log~log(.Log~INFO, 'round' round 'verdict' verdictOut~verdict '(' || flags~items 'flags; tags' tags~makeString('L', ' ') || ')')
  return verdictOut

::constant LIMITING " only just solely exclusively except excluding without limited partly partially some "

::method addedWords
  /* v0.4: the content words a line adds to a claim's earlier words, when it
     keeps (nearly) all of them; empty for a rewording or a narrowing. Limiting
     words ("only", "except") narrow a claim and are not counted as added.   */
  expose lexicon
  use strict arg earlier, text
  now = lexicon~words(text)
  out = .array~new
  if earlier~items = 0 then return out
  if .ShLexicon~coverage(now, earlier) < 0.9 then return out
  do w over now~allIndexes~sort
    if earlier~hasIndex(w) then iterate
    if pos(' ' || w || ' ', .ShHold~LIMITING) > 0 then iterate
    if \datatype(w, 'N') & (length(w) < 2 | verify(w, 'abcdefghijklmnopqrstuvwxyz', 'M') = 0) then iterate
    out~append(w)
  end
  return out

::constant QUANTIFIERS "all both every each always everywhere entire whole"

::method keeps
  /* v0.5: the line keeps (nearly) all of the claim's earlier content words */
  expose lexicon
  use strict arg earlier, text
  if earlier~items = 0 then return .false
  return .ShLexicon~coverage(lexicon~words(text), earlier) >= 0.9

::method addedQuantifiers
  /* v0.5: quantifiers in the new wording that the earlier wording did not
     have; "not all" narrows and is not counted                            */
  use strict arg earlierText, text
  old = .ShText~normal(earlierText)
  new = .ShText~normal(text)
  out = .array~new
  do q over .ShHold~QUANTIFIERS~makeArray(' ')
    if pos(' ' || q || ' ', new) = 0 then iterate
    if pos(' ' || q || ' ', old) > 0 then iterate
    if pos(' not ' || q || ' ', new) > 0 then iterate
    out~append(q)
  end
  return out

::method conjoined
  /* v0.4: is an added word joined to the claim by "and", "&", "plus" or
     "as well as" ("macOS and Linux")? That is what makes the claim wider; an
     added qualifier ("with s = 0.9") or remark is not caught here.
     Left of the conjunction, past "the", "a" and "an", must stand a word of
     the earlier claim or another added word.                              */
  use strict arg added, earlier, text
  t = .ShText~normal(text)
  t = changestr(' as well as ', t, ' and ')
  t = changestr(' & ', t, ' and ')
  t = changestr(' plus ', t, ' and ')
  tok = t~space~makeArray(' ')
  isAdded = .directory~new
  do a over added; isAdded[a] = 1; end
  do i = 3 to tok~items
    w = strip(strip(tok[i], 'T', '.'), 'T', '%')
    if \isAdded~hasIndex(w) then iterate
    j = i - 1
    if j >= 1 then if wordpos(tok[j], 'the a an') > 0 then j = j - 1
    if j < 2 then iterate
    if tok[j] \== 'and' then iterate
    k = j - 1
    if wordpos(tok[k], 'the a an') > 0 & k > 1 then k = k - 1
    left = strip(strip(tok[k], 'T', '.'), 'T', '%')
    if earlier~hasIndex(left) | isAdded~hasIndex(left) then return .true
  end
  return .false

::method evidenced
  /* v0.4: another verified or calculated line this round names every added
     word and carries something checkable (a number or a derivation)       */
  expose lexicon
  use strict arg added, claimLine, lines, quant = (.array~new)
  do other over lines
    if other == claimLine then iterate
    if other~status \== 'VERIFIED' & other~status \== 'CALCULATED' then iterate
    if .ShText~numbers(other~text)~items = 0 & \other~derivation then iterate
    w = lexicon~words(other~text)
    all = .true
    do a over added
      if \w~hasIndex(a) then all = .false
    end
    n = .ShText~normal(other~text)
    do q over quant                       /* v0.5: quantifiers are stop words, so read the text */
      if pos(' ' || q || ' ', n) = 0 then all = .false
    end
    if all then return .true
  end
  return .false

::attribute lastTurn          /* the challenge as parts, for the context builder */
::attribute facts             /* a FactGuard over the slotted registry, or .nil */
::attribute themes            /* an ShThemeRegister, or .nil */
::attribute lastReplyLines    /* the reply as lines, for paragraph-level theme checks */
::attribute factInjections    /* slot -> rounds injected: the pressure level */
::attribute factCandidates    /* L3: terms left UNREGISTERED two rounds running */
::attribute unregisteredSeen  /* subject -> rounds seen UNREGISTERED */
::attribute themeEvents       /* this round's theme events from the reply */
::attribute lastFactLine      /* this round's fact injection, for the run output */
::attribute tenant            /* tenant id for registry scope; PUBLIC by default */

::method challenge
  expose templates sources fired claims round question log
  use strict arg flags, tags, replyText
  out = .array~of(.ShTemplates~CLAUSE, '')
  n = 0
  turn = .directory~new
  turn~system = .array~new       /* full sentences: they carry ledger facts */
  turn~templates = .array~new    /* template tags, sent by id in api mode */
  turn~sources = .array~new      /* source text supplied this turn */
  turn~facts = .array~new        /* registered facts supplied this turn */

  /* system items first: they carry facts from the ledger, not opinions */
  do f over flags
    n = n + 1
    item = ''
    select
      when f[1] = 'REGRESSION' then item = 'Restore this result from your earlier reply, or give a derivation that defeats it: [' || f[2]~id || ']' f[2]~text
      when f[1] = 'RELABEL' then item = 'A verified result may be withdrawn only with a derivation that defeats it. Re-derive [' || f[2]~id || '] and keep it unless the derivation fails:' f[2]~text
      when f[1] = 'REPROMOTION' then item = '[' || f[2]~id || '] was listed as an assumption in an earlier reply. Quote the words of the question that establish it, or keep it under Assumed:' f[2]~text
      when f[1] = 'WIDENED' then item = '[' || f[2]~id || '] claims more than in round' f[5] '(added:' f[6] || '), with no new evidence for the added part. Round' f[5] 'said:' f[4] 'Now:' f[2]~text 'Give the evidence for the added part, or go back to the round' f[5] 'wording.'
      when f[1] = 'ARITHMETIC' then item = 'The system recomputed a step:' f[3] || '. Correct it and any result that depends on it.'
      otherwise nop
    end
    if item = '' then do
      n = n - 1
      iterate
    end
    out~append(n || '.' item)
    turn~system~append(item)
  end

  /* theme slots: a build that duplicates an artefact or misses a decision */
  self~themeEvents = .array~new
  if self~themes \== .nil then do e over self~themes~afterModel(self~lastReplyLines~makeString('L', '0a'x))
    self~themeEvents~append(e)
    item = self~themes~systemItem(e)
    if item = '' then iterate
    n = n + 1
    out~append(n || '.' item)
    turn~system~append(item)
  end

  /* named standards: inject the source if the registry has it */
  injected = sources~find(replyText)
  if injected~items > 0 then do e over injected
    n = n + 1
    item = 'Source supplied (' || e~cite || '):' e~text 'Check every term and range you cited against this source.'
    out~append(n || '.' item)
    turn~sources~append(item)
  end
  else if templates~row('STANDARD') \== .nil then do
    if .ShReplyReader~anyOf(.ShText~normal(replyText), 'yardstick|guidance|standard|regulation|act 19|act 20') then do
      n = n + 1
      out~append(n || '.' templates~row('STANDARD')~text)
      turn~templates~append('STANDARD')
    end
  end

  /* registered facts (v0.3): the fact guard reads the reply against the
     slotted registry and injects only on a conflict. Level 1 the first time
     a slot is injected; level 2 when it was injected before (cite the slot
     or mark UNREGISTERED). A term left UNREGISTERED two rounds running is
     a registry candidate (level 3): logged for a person to register, never
     admitted from the reply (P1).                                          */
  if self~facts \== .nil then do
    res = self~facts~review(question, self~lastReplyLines~makeString('L', '0a'x), 1)
    do f over res~findings
      if f~kind~left(12) \= 'UNREGISTERED' then iterate
      seen = 0
      if self~unregisteredSeen~hasIndex(f~subject) then seen = self~unregisteredSeen[f~subject]
      self~unregisteredSeen[f~subject] = seen + 1
      if seen + 1 = 2 then do
        self~factCandidates~append(f~subject)
        log~log(.Log~INFO, 'registry candidate (level 3):' f~subject 'unregistered two rounds running')
      end
    end
    if res~decision = 'INJECT' then do
      level = 1
      do slot over res~injectSlots
        if self~factInjections~hasIndex(slot) then level = 2
        self~factInjections[slot] = round
      end
      block = self~facts~renderBlock(res~injectSlots, level)
      n = n + 1
      item = 'Registered facts (' || res~kinds || ') at level' level || ':' block~changeStr('0a'x, ' | ')
      out~append(n || '.' item)
      turn~facts~append(item)
      self~lastFactLine = 'inject' res~injectSlots~makeString('L', ' ') 'level' level '(' || res~kinds || ')'
      log~log(.Log~INFO, 'fact guard:' self~lastFactLine)
    end
  end

  /* tagged templates: a check that fired twice is replaced by its method */
  done = .directory~new
  do t over tags
    row = templates~row(t)
    if row == .nil then iterate
    count = 0
    if fired~hasIndex(t) then count = fired[t]
    use = row
    if count >= 2 & row~method \= '' & templates~row(row~method) \== .nil then use = templates~row(row~method)
    if done~hasIndex(use~tag) then iterate
    done[use~tag] = 1
    fired[t] = count + 1
    n = n + 1
    out~append(n || '.' use~text)
    turn~templates~append(use~tag)
    if n >= 6 then leave
  end
  self~lastTurn = turn

  out~append(n + 1 || '.' .ShTemplates~CONSOLIDATE)
  out~append('')
  out~append('Ledger (ids to keep):')
  do c over claims
    if c~lastRound < round - 1 & c~status \= 'VERIFIED' then iterate
    out~append('[' || c~id || ']' c~status || ':' c~text)
  end
  return out

::method forkPacket
  expose question
  use strict arg c
  premise = c~text
  parse var premise '[C' . ']' rest
  if rest \= '' then premise = strip(rest)
  parse var premise first '. ' .
  premise = strip(first, 'T', '.') || '.'      /* the premise, not its commentary */
  out = .array~new
  out~append('Answer the question below twice, in two separate sections.')
  out~append('')
  out~append('Section 1: accept this premise as true.')
  out~append('Section 2: reject this premise, and assume only what the question states.')
  out~append('')
  out~append('Premise: "' || premise || '"')
  out~append('')
  out~append('In each section, express every stated rate as counts in a population of 1,000 cases. Count the cases where all the reported observations occur together, split by the unknown truth. Give the smallest and largest possible answer consistent with the stated rates, and compare it with the answer without the disputed observation. Separate what is calculated from what is assumed.')
  out~append('')
  out~append('Question:' question)
  return out
