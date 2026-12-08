/* vocab_probe.rex - self-discovery for Boston Crab vocabulary.             */
/* Reads a story's out/reading.json (v0.46; out/unread.txt before) and    */
/* turns every unread item into a                                          */
/* worklist entry: the word, the sentence it came from, what is missing,    */
/* and a proposed fix. Proposals come from the WordNet store already in     */
/* the package (wordnet/wn_map.words, wordnet/lexicon_wn.src) or from      */
/* regular inflection of a known base. Anything it cannot propose is       */
/* marked HUMAN NEEDED, with the sentence as context. It never changes a   */
/* lexicon; it only proposes.                                               */
/* Usage: rexx vocab_probe.rex <storydir> [worklist-file]                   */
/* Architecture: Tom Dyer. Code: Muse (Meta Muse).                          */
parse arg storydir outfile
if storydir = '' then do
  say 'usage: rexx vocab_probe.rex <storydir> [worklist-file]'
  exit 1
end
if outfile = '' then outfile = storydir'/out/vocab_worklist.txt'

unreadF = storydir'/out/reading.json'
lexF = storydir'/lexicon.words'
conF = storydir'/concepts.words'
wnMapF = 'wordnet/wn_map.words'
wnLexF = 'wordnet/lexicon_wn.src'

/* --- load the lexicon: word -> pos:cid list --- */
lex = .StringTable~new
s = .Stream~new(lexF)~~open('read')
if s~state \= 'READY' then do
  say 'cannot open lexicon: 'lexF
  exit 1
end
do while s~lines > 0
  ln = s~linein
  if ln~strip = '' then iterate
  parse var ln w '|' pos '|' cid '|' .
  w = w~strip~lower
  entry = pos~strip':'cid~strip
  if lex~hasIndex(w) then lex[w] = lex[w]','entry
  else lex[w] = entry
end
s~close

/* --- load concepts: id -> gloss --- */
con = .StringTable~new
s = .Stream~new(conF)~~open('read')
if s~state = 'READY' then do
  do while s~lines > 0
    ln = s~linein
    if ln~strip = '' then iterate
    parse var ln id '|' gloss '|' .
    con[id~strip] = gloss~strip
  end
  s~close
end

/* --- load the WordNet map: word -> synset list (synset-pos) --- */
wn = .StringTable~new
s = .Stream~new(wnMapF)~~open('read')
if s~state = 'READY' then do
  do while s~lines > 0
    ln = s~linein
    if ln~strip = '' then iterate
    parse var ln syn '|' w
    w = w~strip~lower
    if w = '' then iterate
    if wn~hasIndex(w) then wn[w] = wn[w]','syn
    else wn[w] = syn
  end
  s~close
end

/* --- load the WordNet lexicon: word -> concept gloss --- */
wnlex = .StringTable~new
s = .Stream~new(wnLexF)~~open('read')
if s~state = 'READY' then do
  do while s~lines > 0
    ln = s~linein
    if ln~strip = '' then iterate
    if ln~left(1) = '#' then iterate
    parse var ln w '|' pos '|' cid '|' .
    w = w~strip~lower
    if cid~left(1) = '^' then do
      g = cid~substr(2)
      if wnlex~hasIndex(w) then wnlex[w] = wnlex[w]','g
      else wnlex[w] = g
    end
  end
  s~close
end

/* --- load the cast list, if the story has one --- */
cast = .StringTable~new
s = .Stream~new(storydir'/cast.words')~~open('read')
if s~state = 'READY' then do
  do while s~lines > 0
    ln = s~linein~strip~lower
    if ln = '' then iterate
    cast[ln] = 1
  end
  s~close
end
nums = .StringTable~new
numlist = 'one two three four five six seven eight nine ten eleven twelve zero'
do ni = 1 to numlist~words
  nums[numlist~word(ni)] = 1
end

/* --- read the unread file and build the worklist --- */
seen = .StringTable~new
linesSeen = .StringTable~new
items = .Array~new
lines = .Array~new
s = .Stream~new(unreadF)~~open('read')
if s~state \= 'READY' then do
  say 'cannot open reading: 'unreadF
  say 'run read_story.rex on the story first.'
  exit 1
end
/* v0.46 (Claude (Opus 5.5)): the unread sentences come from the reading's
   lines, each as "text  [reason]", as unread.txt had them */
reading = .json~fromJson(s~charIn(1, s~chars))
s~close
unreadLines = .Array~new
do ld over reading['lines']
  if ld~hasIndex('unread') then do x over ld['unread']
    unreadLines~append(x)
  end
end
do ln over unreadLines
  if ln~strip = '' then iterate
  /* split off the [note] */
  note = ''
  p = ln~pos('[')
  if p > 0 then do
    note = ln~substr(p + 1, ln~length - p - 1)~strip
    ln = ln~left(p - 1)~strip
  end
  sent = ln~strip
  /* the words the note blames, or the whole sentence */
  if note~left(13) = 'unread words:' then target = note~substr(14)~strip
  else if note~left(14) = 'unread copula:' then target = note~substr(15)~strip
  else target = sent
  /* classify the line itself */
  kind = 'WORD'
  if sent~pos('says') > 0 & sent~pos(':') > 0 then kind = 'DIALOGUE'
  else if note = '' then do
    if isNumList(sent) then kind = 'NUMBER-LIST'
    else kind = 'WHOLE-SENTENCE'
  end
  else if note~left(14) = 'unread copula:' then kind = 'COPULA'
  /* record the line itself, deduped, for the coverage section */
  if \linesSeen~hasIndex(kind'|'sent) then do
    linesSeen[kind'|'sent] = 1
    lines~append(kind'|'sent)
  end
  /* every word in the target */
  lowt = target~lower
  do wi = 1 to lowt~words
    w = lowt~word(wi)
    w = w~strip('B', '.,:;?')
    if w = '' then iterate
    if w = '.' | w = ',' | w = ':' | w = '?' then iterate
    if seen~hasIndex(w'|'kind) then iterate
    seen[w'|'kind] = 1
    items~append(w'|'kind'|'sent'|'classify(w))
  end
end

/* --- write the worklist: gaps first, then coverage by kind --- */
o = .Stream~new(outfile)~~open('write replace')
o~lineout('# vocab worklist for 'storydir)
o~lineout('# generated by vocab_probe.rex; proposals only, nothing applied.')
o~lineout('#')
o~lineout('## GAPS -- words the lexicon does not know')
gapSeen = .StringTable~new
gaps = 0
do it over items
  parse var it w '|' kind '|' sent '|' st
  if st~left(13) = 'status: KNOWN' then iterate
  if gapSeen~hasIndex(w) then iterate
  gapSeen[w] = 1
  gaps = gaps + 1
  o~lineout('WORD: 'w)
  o~lineout('  kind: 'kind)
  o~lineout('  sentence: 'sent)
  o~lineout('  'st)
  o~lineout('')
end
if gaps = 0 then o~lineout('(none -- every unread word is already in the lexicon)')
o~lineout('')
o~lineout('## COVERAGE -- unread lines by kind (reader deficits, not vocab)')
do ln over lines
  parse var ln kind '|' sent
  o~lineout(kind': 'sent)
end
o~close
say 'worklist written: 'outfile' ('gaps' gaps, 'lines~items' unread lines)'
exit 0

/* --- helpers --- */
isNumList: procedure expose nums
  use arg sent
  n = 0
  lows = sent~lower
  do wi = 1 to lows~words
    w = lows~word(wi)
    w = w~strip('B', '.,')
    if w = '' then iterate
    if \nums~hasIndex(w) then return .false
    n = n + 1
  end
  return n > 0

classify: procedure expose lex con wn wnlex cast
  use arg w
  /* a cast name is known, by declaration */
  if cast~hasIndex(w) then return 'status: KNOWN (cast) -- declared in cast.words'
  /* known word: the unread is syntax or coverage, not vocab */
  if lex~hasIndex(w) then return 'status: KNOWN ('lex[w]') -- syntax/coverage, not a vocab gap'
  /* inflection of a known base? */
  sufs = 's es ed d ing'
  do si = 1 to sufs~words
    suf = sufs~word(si)
    if w~right(suf~length) = suf then do
      base = w~left(w~length - suf~length)
      if base \= '' & lex~hasIndex(base) then do
        form = 'pres3'
        if suf = 'es' then form = 'pres3'
        if suf = 'ed' | suf = 'd' then form = 'past'
        if suf = 'ing' then form = 'ing'
        if suf = 's' | suf = 'es' then do
          if lex[base]~pos('verb') > 0 then form = 'pres3'
          else form = 'plural'
        end
        return 'status: MISSING-INFLECTION -- propose: 'w'|'posOf(base)'|'conceptOf(base)'|form='form'  (base: 'base')'
      end
    end
  end
  /* -ies -> -y */
  if w~right(3) = 'ies' then do
    base = w~left(w~length - 3)'y'
    if lex~hasIndex(base) then return 'status: MISSING-INFLECTION -- propose: 'w'|'posOf(base)'|'conceptOf(base)'|form=plural  (base: 'base')'
  end
  /* WordNet store? */
  if wn~hasIndex(w) then do
    syn = wn[w]
    return 'status: WORDNET -- synset(s): 'syn' -- check wordnet/concepts_wn.src for the concept, propose a lexicon line pointing at it (new concept if the synset is not yet a concept)'
  end
  if wnlex~hasIndex(w) then do
    return 'status: WORDNET-LEXICON -- concept gloss: 'wnlex[w]' -- propose a lexicon line pointing at that concept if it exists in concepts.words'
  end
  return 'status: HUMAN NEEDED -- no lexicon entry, no inflection of a known base, no WordNet hit; supply the concept and the entry'

posOf: procedure expose lex
  use arg w
  p = lex[w]
  if p~pos('verb') > 0 then return 'verb'
  if p~pos('noun') > 0 then return 'noun'
  if p~pos('adj') > 0 then return 'adj'
  return 'noun'

conceptOf: procedure expose lex
  use arg w
  /* lex[w] is a comma list of pos:cid; return the cid for the pos posOf picks */
  want = posOf(w)
  do entry over lex[w]~split(',')
    parse var entry p ':' cid
    if p = want then return cid
  end
  tmp = lex[w]
  parse var tmp p ':' cid
  return cid

::requires 'json.cls'
