/* wn_import.rex - grow the lexicon from WordNet, only for words a text uses */
/* For each word the reader does not know: find its lemma (forms table and  */
/* regular endings), take the first sense of each part of speech, and       */
/* follow "kind of" up WordNet until it meets an anchor. Every concept on    */
/* the way is written to concepts_wn.src with its WordNet id and definition */
/* so each imported line can be audited. Names are skipped.                 */
/* Usage: rexx wn_import.rex story.txt [readerdir]                          */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
/* Data: Open English WordNet 2025 (CC BY 4.0).                             */
parse arg story rdir
/* the reader folder is the one above this program's own */
parse source . . me
if rdir == '' then rdir = filespec('L', me)'..'
rdir = rdir~strip('T', '/')
here = rdir'/wordnet'
ws = .WordStore~new(here'/oewn.db')
lex = .Lexicon~new(rdir'/lexicon.words')
/* gloss of each compiled concept id, so a form of a hand word can point at it */
glossOf = .StringTable~new
s = .Stream~new(rdir'/concepts.words')~~open('read')
do while s~lines > 0
  parse value s~linein with cid '|' g '|' .
  glossOf[cid] = g
end
s~close

/* glosses already taken, and what is already imported */
taken = .StringTable~new
call takeGlosses rdir'/concepts.src', taken
call takeGlosses here'/concepts_wn.src', taken
/* the hand lexicon's own words: only a form of one of these keeps the hand
   concept (v0.29; before, any known word did, so what was imported depended
   on what an earlier import had left in lexicon.words) */
handWords = .StringTable~new
s = .Stream~new(rdir'/lexicon.src')~~open('read')
do while s~lines > 0
  parse value s~linein with hwLabel '|' hwPos '|' . '|' hwFeats
  if hwLabel~strip == '' then iterate
  /* said, not read (v0.84): "checks" is imported like any other word */
  if hwPos == 'sayverb' then iterate
  if hwLabel~left(1) == '#' then iterate
  /* wn=also: one more reading; WordNet's own stay (v0.112, "opposite") */
  if hwFeats~pos('wn=also') > 0 then iterate
  handWords[hwLabel~strip] = 1
end
s~close
imported = .StringTable~new
if SysFileExists(here'/wn_map.words') then do
  s = .Stream~new(here'/wn_map.words')~~open('read')
  do while s~lines > 0
    parse value s~linein with id '|' g
    if \imported~hasIndex(id) then imported[id] = g
  end
  s~close
end
sayOf = .StringTable~new
sayGloss = .StringTable~new
s = .Stream~new(here'/../lexicon.src')~~open('read')
do while s~lines > 0
  parse value s~linein with sLemma '|' sPos '|^' sGloss '|' .
  if sPos == 'sayverb' then do
    sayOf[sLemma] = sGloss
    sayGloss[sGloss] = ''
  end
end
s~close
/* how the story verb is used goes with it: "told" brings in what was said
   and is hearsay, and so are "tell" and "tells" */
s = .Stream~new(here'/../lexicon.src')~~open('read')
do while s~lines > 0
  parse value s~linein with sLemma '|' sPos '|^' sGloss '|' sFeats
  if sPos \== 'verb' then iterate
  if \sayGloss~hasIndex(sGloss) then iterate
  if sayGloss[sGloss] \== '' then iterate
  do while sFeats \== ''
    parse var sFeats sF ';' sFeats
    if sF~left(7) == 'speech=' | sF~left(7) == 'report=' then sayGloss[sGloss] = sayGloss[sGloss]';'sF
  end
end
s~close
anchors = .StringTable~new
s = .Stream~new(here'/anchors.src')~~open('read')
do while s~lines > 0
  ln = s~linein
  if ln~strip == '' | ln~left(1) == '#' then iterate
  parse var ln lemma '|' pos '|' rank '|' g
  id = ws~senseOf(lemma, pos, rank)
  if id == '' then say 'anchor not found:' ln
  else anchors[id] = g
end
s~close

/* senses beyond the first, by rank (v0.40): "engagement|n|3" also imports
   engagement's third sense, a mutual promise to marry. The first sense
   stays first in the lexicon, so it stays the default reading. */
extraSenses = .StringTable~new
extraFeats = .StringTable~new
/* first.src (v0.76): which sense comes first, where WordNet's is not the
   everyday one; rank 0 leaves that part of speech out */
firstOf = .StringTable~new
if SysFileExists(here'/first.src') then do
  s = .Stream~new(here'/first.src')~~open('read')
  do while s~lines > 0
    ln = s~linein~strip
    if ln == '' | ln~left(1) == '#' then iterate
    parse var ln fLemma '|' fPos '|' fRank .
    firstOf[fLemma'|'fPos] = fRank
  end
  s~close
end
if SysFileExists(here'/senses.src') then do
  s = .Stream~new(here'/senses.src')~~open('read')
  do while s~lines > 0
    ln = s~linein
    if ln~strip == '' | ln~left(1) == '#' then iterate
    parse var ln xLemma '|' xPos '|' xRank '|' xFeat
    xKey = xLemma~strip'|'xPos~strip
    if \extraSenses~hasIndex(xKey) then extraSenses[xKey] = ''
    extraSenses[xKey] = (extraSenses[xKey] xRank~strip)~strip
    /* v0.65: a fourth field gives the extra sense features of its own,
       "pass|v|14|subj=^abstraction": the reader chooses that sense when
       the subject meets the need */
    if xFeat~strip \== '' then extraFeats[xKey'|'xRank~strip] = xFeat~strip
  end
  s~close
end

/* the words of the text, and which are names */
words = .Array~new
seenW = .StringTable~new
capMid = .StringTable~new
lowAny = .StringTable~new
capStart = .StringTable~new
nextOf = .StringTable~new
prevStart = ''
s = .Stream~new(story)~~open('read')
/* a cast list beside the story declares names outright */
cast = .StringTable~new
castFile = filespec('L', story)'cast.words'
castGiven = SysFileExists(castFile)
if castGiven then do
  cs = .Stream~new(castFile)~~open('read')
  do while cs~lines > 0
    nm = cs~linein~strip~lower
    if nm \== '' then cast[nm] = 1
  end
  cs~close
end
do while s~lines > 0
  t = s~linein~changeStr('’', "'")~changeStr('“', '"')~changeStr('”', '"')
  t = t~changeStr('"', ' . ')~changeStr('.', ' . ')~changeStr('!', ' . ')~changeStr('?', ' . ')~changeStr(',', ' ')~changeStr('—', ' ')
  start = .true
  /* a heading is title case: its capitals say nothing about names */
  heading = (t~strip~left(1) == '#')
  do w over t~subWords
    if w == '#' then iterate
    if heading then do
      lw = w~lower
      if \seenW~hasIndex(lw) then do
        seenW[lw] = 1
        words~append(lw)
      end
      iterate
    end
    if w == '.' then do
      start = .true
      iterate
    end
    w = w~changeStr("'s", '')
    lw = w~lower
    /* HUGE, BIG: emphasis, not a capital */
    if w~length > 1 then if w == w~upper then w = lw
    if prevStart \== '' then do
      nextOf[prevStart] = (nextOf[prevStart] lw)~strip
      prevStart = ''
    end
    if w~left(1) \== lw~left(1) then do
      if start then do
        capStart[lw] = 1
        prevStart = lw
      end
      else capMid[lw] = 1
    end
    else lowAny[lw] = 1
    start = .false
    if \seenW~hasIndex(lw) then do
      seenW[lw] = 1
      words~append(lw)
    end
  end
end
s~close

cOut = .Stream~new(here'/concepts_wn.src')~~open('write append')
lOut = .Stream~new(here'/lexicon_wn.src')~~open('write append')
mOut = .Stream~new(here'/wn_map.words')~~open('write append')
newWords = 0
newConcepts = 0
skipped = ''
do w over words
  /* the hand lexicon is authoritative for every word it lists */
  /* v0.80: but a word listed only as a heading or before a number ("message",
     "record", "number") is still an ordinary word */
  if lex~known(w) then do
    only = .true
    do c over lex~candidates(.array~of(w), 1)
      if c['E']['FEATS']['wn'] \== 'also' then if wordpos(c['E']['POS'], 'section numword sayverb') = 0 then only = .false
    end
    if \only then iterate
  end
  if verify(w, "abcdefghijklmnopqrstuvwxyz-'") \= 0 then iterate
  if cast~hasIndex(w) then iterate
  /* a capital mid-sentence is a name, unless WordNet has the word as an
     adjective: British, Russian, French are proper adjectives, not people.
     A character called Frank goes in cast.words. */
  if capMid~hasIndex(w) then if morph(ws, w, 'a') == '' then iterate
  /* a capital only at sentence starts is a name unless WordNet knows the
     word, and even then a name if a past-tense verb follows it directly
     ("Pip dropped"): a common noun there would need "the" or "a" */
  /* with a cast list the people are named there, so a word capitalised
     only at sentence starts is a word ("Warmth flowed"), v0.35 */
  if \castGiven then if capStart~hasIndex(w) then if \lowAny~hasIndex(w) then do
    known = 0
    do pz over .array~of('n', 'v', 'a')
      if morph(ws, w, pz) \== '' then known = 1
    end
    if known = 0 then iterate
    if morph(ws, w, 'a') == '' then do
      nameLike = 0
      nxl = nextOf[w]
      if nxl == .nil then nxl = ''
      do nx over nxl~subWords
        /* the hand lexicon decides for words it knows ("are" is present);
           otherwise only a regular -ed past counts */
        if lex~known(nx) then do c over lex~candidates(.array~of(nx), 1)
          if c['E']['FEATS']['form'] == 'past' then nameLike = 1
        end
        else if nx~right(2) == 'ed' then if morph(ws, nx, 'v')~pos('form=past') > 0 then nameLike = 1
      end
      if nameLike then iterate
    end
  end
  got = 0
  /* acorns, wags: a form of a word the hand lexicon lists keeps the hand
     concept, and nothing more is imported for it (WordNet's other parts of
     speech for a plural noun are mostly wrong: dogs, noses, trees as verbs) */
  handPos = ''
  do pos over .array~of('n', 'v')
    lp = word('noun verb', pos(pos, 'nv'))
    hfDone = .false
    do c over stemsOf(w, pos)
      parse var c stem '|' feats
      if stem == w then iterate
      if \handWords~hasIndex(stem) then iterate
      if \lex~known(stem) then iterate
      do e over lex~candidates(.array~of(stem), 1)
        if e['E']['POS'] \== lp then iterate
        if \glossOf~hasIndex(e['E']['CONCEPT']) then iterate
        lOut~lineout(w'|'lp'|^'glossOf[e['E']['CONCEPT']]'|'feats)
        hfDone = .true
        leave
      end
      if hfDone then leave
    end
    if hfDone then handPos = handPos pos
    if hfDone then leave
  end
  if handPos \== '' then do
    newWords = newWords + 1
    iterate
  end
  do pos over .array~of('n', 'v', 'a', 'r')
    m = morph(ws, w, pos)
    if m == '' then iterate
    parse var m lemma '|' feats
    fRank = firstOf[lemma'|'pos]
    if fRank == .nil then fRank = 1
    if fRank = 0 then iterate
    id = ws~senseOf(lemma, pos, fRank)
    if id == '' then do
      say 'first.src:' lemma pos 'has no sense' fRank
      exit 1
    end
    if pos == 'r' then g = importAdverb(id)
    else do
      /* v0.84: a verb with a sayverb line has the meaning of that line in
         every form. "tell" shares its WordNet meaning with "state", so the
         word is tied, not the meaning. */
      g = ''
      if pos == 'v' then if sayOf~hasIndex(lemma) then g = sayOf[lemma]
      /* v0.108: a form of a verb the hand lexicon lists is that verb, however
         it is made: "hid", "seen", "running" had concepts of their own, apart
         from hide, see and run (stemsOf knows only the regular endings) */
      if g == '' then if pos == 'v' then if lemma \== w then if handWords~hasIndex(lemma) then if lex~known(lemma) then do hv over lex~candidates(.array~of(lemma), 1)
        if hv['E']['POS'] \== 'verb' then iterate
        if hv['E']['FEATS']['form'] \== 'base' then iterate      /* laid is not lie, for its "lay" */
        if \glossOf~hasIndex(hv['E']['CONCEPT']) then iterate
        g = glossOf[hv['E']['CONCEPT']]
        leave
      end
      if g == '' then g = import(id, pos)
    end
    lpos = word('noun verb adj adv', pos(pos, 'nvar'))
    /* a verb whose chain reaches the "say" anchor introduces speech */
    if pos == 'v' then do
      if sayGloss~hasIndex(g) then feats = (feats || sayGloss[g])~strip('L', ';')
      else if reaches(id, 'say') then feats = (feats';speech=yes')~strip('L', ';')
    end
    /* v0.75: "every evening" was said back "every even": "even" is an old
       noun for evening. Nouns to be read and never said, by hand. */
    if pos == 'n' then if wordpos(w, 'even') > 0 then feats = 'nosay=yes'
    if pos == 'v' then if lemma == 'acquire' then feats = (feats';nosay=yes')~strip('L', ';')      /* get is said, not acquire (v0.108) */
    lOut~lineout(w'|'lpos'|^'g'|'feats)
    got = got + 1
    if extraSenses~hasIndex(lemma'|'pos) then do xRank over extraSenses[lemma'|'pos]~subWords
      xId = ws~senseOf(lemma, pos, xRank)
      if xId == '' then do
        say 'extra sense not found:' lemma pos xRank
        iterate
      end
      if pos == 'r' then xG = importAdverb(xId)
      else xG = import(xId, pos)
      xF = feats
      if extraFeats~hasIndex(lemma'|'pos'|'xRank) then xF = (xF';'extraFeats[lemma'|'pos'|'xRank])~strip('L', ';')
      lOut~lineout(w'|'lpos'|^'xG'|'xF)
    end
  end
  if got > 0 then newWords = newWords + 1
  else skipped = skipped w
end
cOut~close
lOut~close
mOut~close
say 'imported' newWords 'words,' newConcepts 'new concepts'
if skipped \== '' then say 'not in WordNet (left for the hand lexicon):' skipped~strip
exit 0

/* lemma and lexicon features for a surface word as part of speech pos */
morph: procedure
  use arg ws, w, pos
  cands = .Array~new
  do f over ws~formsOf(w)
    if f[2] == pos then do
      /* fell / fallen: both are irregular forms; a -en, -wn or -ne form is the
         participle, so the realiser never says "nuts fallen" (declared heuristic) */
      if pos == 'v' then do
        pp = ''
        if w \== f[1] then if wordpos(right(w, 2), 'en wn ne') > 0 then pp = ';pp=yes'
        /* v0.76: "getting" is irregular in its spelling only: it is the -ing
           form, not a past ("Kim got ten books" was said "Kim getting") */
        if w~right(3) == 'ing' then cands~append(f[1]'|form=ing')
        else cands~append(f[1]'|form=past'pp)
      end
      if pos == 'n' then cands~append(f[1]'|num=pl')
    end
  end
  if pos == 'n' then do
    /* v0.77: a plural is a plural before it is a word of its own. WordNet
       lists many plurals as lemmas with an odd sense of their own, and those
       came first: "crabs" were lice, "clocks" a plant, "shoes" a place,
       "letters" literature, "cards" a card game, and "eggs" were one egg.
       The words here are not the plural of the word without the -s. */
    ownPl = 'news pants jeans means shorts woods savings headquarters customs surroundings goods physics economics athletics gymnastics ethics odds gallows glasses spectacles greens overalls dominoes checkers darts billiards thanks congratulations series species whiskers steps stairs things chips'
    if w~length > 3 then if w~right(1) == 's' then if wordpos(w~right(2), 'ss us is') = 0 then if wordpos(w, ownPl) = 0 then do
      if ws~hasLemma(w~left(w~length - 1), 'n') then cands~append(w~left(w~length - 1)'|num=pl')
    end
    cands~append(w'|')
    call ending cands, w, 'ves', 'f', 'num=pl'
    /* -s before -ies and -es (v0.75): "miles" are miles, not mils, and
       "cookies" have the sense of "cookie", not of "cooky"; "boxes" and
       "cities" still find box and city, as "boxe" and "citie" are no words */
    call ending cands, w, 's', '', 'num=pl'
    call ending cands, w, 'ies', 'y', 'num=pl'
    call ending cands, w, 'es', '', 'num=pl'
  end
  if pos == 'v' then do
    cands~append(w'|form=base')
    call ending cands, w, 'ied', 'y', 'form=past'
    /* v0.82: "hoped" is hope, not hop (that is "hopped"): one short vowel
       between consonants doubles its last letter, so without the double the
       verb is the one in -e. "hated" was "hat", "rated" was "rat". */
    if shortStem(w, 'ed') then call ending cands, w, 'ed', 'e', 'form=past'
    if shortStem(w, 'ing') then call ending cands, w, 'ing', 'e', 'form=ing'
    call ending cands, w, 'ed', '', 'form=past'
    call ending cands, w, 'ed', 'e', 'form=past'
    call ending cands, w, 'ing', '', 'form=ing'
    call ending cands, w, 'ing', 'e', 'form=ing'
    call ending cands, w, 'ies', 'y', 'form=pres3'
    call ending cands, w, 's', '', 'form=pres3'      /* "hopes" is hope; "hopes" from hop is no spelling */
    call ending cands, w, 'es', '', 'form=pres3'
    /* stopped -> stop, running -> run */
    do sfx over .array~of('ed', 'ing')
      if w~length > sfx~length + 2 then if w~right(sfx~length) == sfx then do
        stem = w~left(w~length - sfx~length)
        if stem~right(1) == stem~substr(stem~length - 1, 1) then do
          ff = 'form=past'
          if sfx == 'ing' then ff = 'form=ing'
          cands~append(stem~left(stem~length - 1)'|'ff)
        end
      end
    end
  end
  if pos == 'a' then cands~append(w'|')
  if pos == 'r' then cands~append(w'|')
  do c over cands
    parse var c lemma '|' .
    if lemma \== '' then if ws~hasLemma(lemma, pos) then return c
  end
  return ''

/* candidate stems by regular endings only (no WordNet needed) */
stemsOf: procedure
  use arg w, pos
  cands = .Array~new
  if pos == 'n' then do
    call ending cands, w, 'ies', 'y', 'num=pl'
    call ending cands, w, 'es', '', 'num=pl'
    call ending cands, w, 's', '', 'num=pl'
  end
  if pos == 'v' then do
    call ending cands, w, 'ied', 'y', 'form=past'
    call ending cands, w, 'ed', '', 'form=past'
    call ending cands, w, 'ed', 'e', 'form=past'
    call ending cands, w, 'ing', '', 'form=ing'
    call ending cands, w, 'ing', 'e', 'form=ing'
    call ending cands, w, 's', '', 'form=pres3'
  end
  return cands

/* is w a stem of consonants, one vowel and one consonant, and then sfx? */
shortStem: procedure
  use arg w, sfx
  if w~length < sfx~length + 3 then return .false
  if w~right(sfx~length) \== sfx then return .false
  st = w~left(w~length - sfx~length)
  n = st~length
  if 'aeiouwxy'~pos(st~right(1)) > 0 then return .false
  if 'aeiou'~pos(st~substr(n - 1, 1)) = 0 then return .false
  return st~left(n - 2)~verify('aeiouy', 'M') = 0

ending: procedure
  use arg cands, w, sfx, add, feats
  if w~length > sfx~length + 1 then if w~right(sfx~length) == sfx then cands~append(w~left(w~length - sfx~length)||add'|'feats)
  return

/* the gloss for a synset, importing it and its chain if needed */
import: procedure expose ws anchors imported taken cOut mOut newConcepts
  use arg id, pos
  if anchors~hasIndex(id) then return anchors[id]
  if imported~hasIndex(id) then return imported[id]
  mg = ws~members(id)
  parse value mg[1] with first ';' .
  base = first~lower~changeStr(' ', '-')~changeStr("'", '')
  g = base
  if taken~hasIndex(g) then g = base'~'id
  taken[g] = 1
  imported[id] = g
  defs = ''
  if pos == 'a' then do
    /* an adjective is a value; its parent is the slot it is a value of */
    at = ws~first(id, 'attr')
    if at == '' then do
      head = ws~first(id, 'similar')
      if head \== '' then at = ws~first(head, 'attr')
    end
    if at == '' then parent = 'quality'
    else parent = import(at, 'n')
  end
  else do
    h = ws~first(id, 'hyper')
    if h == '' then do
      if pos == 'v' then parent = 'event'
      else parent = 'thing'
    end
    else parent = import(h, pos)
    if pos == 'n' then do
      wh = ws~wholeOf(id)
      if wh \== '' then do
        if anchors~hasIndex(wh) then defs = 'part-of=^'anchors[wh]
        else if imported~hasIndex(wh) then defs = 'part-of=^'imported[wh]
      end
    end
  end
  cOut~lineout('# wn' id':' mg[2]~left(min(100, mg[2]~length)))
  cOut~lineout(g'|'parent'|'defs)
  mOut~lineout(id'|'g)
  newConcepts = newConcepts + 1
  return g

/* does the first-hypernym chain of id reach the anchor with this gloss? */
reaches: procedure expose ws anchors sayGloss
  use arg id, gloss
  do 30
    if id == '' then return .false
    if anchors~hasIndex(id) then do
      if anchors[id] == gloss then return .true
      /* v0.84: a story verb is not the end of the chain: giggling is a way
         of laughing and laughing a way of saying */
      if \sayGloss~hasIndex(anchors[id]) then return .false
    end
    id = ws~first(id, 'hyper')
  end
  return .false

/* adverbs have no "kind of" chain: each is a plain concept */
importAdverb: procedure expose ws anchors imported taken cOut mOut newConcepts
  use arg id
  if imported~hasIndex(id) then return imported[id]
  mg = ws~members(id)
  parse value mg[1] with first ';' .
  base = first~lower~changeStr(' ', '-')~changeStr("'", '')
  g = base
  if taken~hasIndex(g) then g = base'~'id
  taken[g] = 1
  imported[id] = g
  cOut~lineout('# wn' id':' mg[2]~left(min(100, mg[2]~length)))
  cOut~lineout(g'|thing|')
  mOut~lineout(id'|'g)
  newConcepts = newConcepts + 1
  return g

takeGlosses: procedure
  use arg file, taken
  if \SysFileExists(file) then return
  s = .Stream~new(file)~~open('read')
  do while s~lines > 0
    ln = s~linein
    if ln~strip == '' | ln~left(1) == '#' then iterate
    parse var ln g '|' .
    taken[g~strip] = 1
  end
  s~close
  return

::requires 'wordstore.cls'
::requires 'reader.cls'
