/* TextArgument.cls - a search argument, read into a tree (v0.1-dev2).                                        */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 Dec 2026.                                             */
/*                                                                                                            */
/*   "compress"                          the word, in any form if the index is linguistic                     */
/*   "hard disk"                         words beside each other                                              */
/*   "a" & "b"   "a" | "b"   "a" ! "b"   both; either (! is the manual's older sign). & binds first           */
/*   ("a", "b")                          either                                                               */
/*   "a" & NOT "b"                       without                                                              */
/*   "a" IN SAME SENTENCE AS "b" AND "c"      also IN SAME PARAGRAPH AS                                       */
/*   PRECISE FORM OF "Mice"   STEMMED FORM OF "mice"   SYNONYM FORM OF "book"                                 */
/*   FUZZY FORM OF 2 "compress"   SOUNDS LIKE "Meyer"                                                         */
/*   "comp%"   "_LOB"   "100!% sure" ESCAPE "!"                                                               */
/*   THESAURUS "wordnet" COUNT "3" EXPAND "NT" TERM OF "animal"                                               */
/*   IS ABOUT "how to install a printer"                                                                      */
/*   SAID "the dog chased the cat"       what is said, whatever the words (our own; see TextSaid.cls)         */

::class TextArgument public subclass TextPart
::constant MAXLENGTH 32700      /* the longest search argument, the length of a Db2 LONG VARCHAR */
::attribute source get
::attribute root get
::attribute scored get       /* the terms that count for the rank: all but those under NOT */
::attribute limit get        /* RESULT LIMIT, or '' */
::method init
  expose source root scored limit extender tokens at thesaurus depth under
  use strict arg source, extender
  if source~length > self~MAXLENGTH then .TextPart~refuse('text extender: a search argument has at most' self~MAXLENGTH 'characters, not' source~length)
  scored = .Array~new
  limit = ''
  thesaurus = ''
  depth = 1
  under = 0
  tokens = self~cut(source)
  at = 1
  if tokens~items = 0 then .TextPart~refuse('text extender: the search argument is empty')
  do forever      /* what holds for the whole argument, said first */
    if self~peek == 'THESAURUS' then do
      self~take
      thesaurus = self~quoted('the name of a thesaurus')
      if self~peek == 'COUNT' then do
        self~take
        depth = self~quoted('a number after COUNT')
        if \datatype(depth, 'W') then .TextPart~refuse('text extender: COUNT needs a number, not "'depth'"')
      end
    end
    else if self~peek == 'RESULT' then do
      self~take
      self~expect('LIMIT')
      limit = self~take
      if \datatype(limit, 'W') then .TextPart~refuse('text extender: RESULT LIMIT needs a number')
    end
    else leave
  end
  root = self~either
  if at <= tokens~items then .TextPart~refuse('text extender: "'self~show(tokens[at])'" is not expected here:' source)

/* quoted strings keep a leading " so that no word of the language is taken for one */
::method cut private
  use strict arg text
  out = .Array~new
  i = 1
  n = text~length
  do while i <= n
    ch = text~substr(i, 1)
    select
      when ch == ' ' | ch == '09'x | ch == '0A'x | ch == '0D'x then i = i + 1
      when ch == '"' then do
        s = ''
        i = i + 1
        do forever
          j = text~pos('"', i)
          if j = 0 then .TextPart~refuse('text extender: a " is not closed:' text)
          s = s || text~substr(i, j - i)
          i = j + 1
          if i > n then leave
          if text~substr(i, 1) \== '"' then leave
          s = s || '"'
          i = i + 1
        end
        out~append('"' || s)
      end
      when '&|!,()'~pos(ch) > 0 then do
        out~append(ch)
        i = i + 1
      end
      otherwise do
        j = verify(text, ' "&|!,()' || '09'x || '0A'x || '0D'x, 'M', i)
        if j = 0 then j = n + 1
        out~append(text~substr(i, j - i)~upper)
        i = j
      end
    end
  end
  return out
::method show private
  use strict arg token
  if token~left(1) == '"' then return token || '"'
  return token
::method peek private
  expose tokens at
  use strict arg ahead = 0
  if at + ahead > tokens~items then return ''
  return tokens[at + ahead]
::method take private
  expose tokens at
  if at > tokens~items then return ''
  at = at + 1
  return tokens[at - 1]
::method expect private
  expose source
  use strict arg what
  got = self~take
  if got \== what then .TextPart~refuse('text extender:' what 'is expected, not "'self~show(got)'":' source)
::method quoted private
  expose source
  use strict arg what
  got = self~take
  if got~left(1) \== '"' then .TextPart~refuse('text extender:' what 'in double quotes is expected, not "'got'":' source)
  return got~substr(2)

::method either private
  kids = .Array~of(self~both)
  do while wordpos(self~peek, '| ! ,') > 0
    self~take
    kids~append(self~both)
  end
  if kids~items = 1 then return kids[1]
  return .TextEither~new(kids)
::method both private
  kids = .Array~of(self~factor)
  do while self~peek == '&'
    self~take
    kids~append(self~factor)
  end
  if kids~items = 1 then do
    if kids[1]~isA(.TextWithout) then .TextPart~refuse('text extender: NOT needs something beside it: "a" & NOT "b"')
    return kids[1]
  end
  with = 0
  do k over kids
    if \k~isA(.TextWithout) then with = with + 1
  end
  if with = 0 then .TextPart~refuse('text extender: NOT needs something beside it: "a" & NOT "b"')
  return .TextBoth~new(kids)
::method factor private
  expose under
  if self~peek == 'SECTION' | self~peek == 'SECTIONS' | self~peek == 'MODEL' then .TextPart~refuse('text extender: sections of structured documents are not supported yet')
  if self~peek == 'NOT' then do
    self~take
    under = under + 1
    k = self~primary
    under = under - 1
    return .TextWithout~new(k)
  end
  first = self~primary
  if self~peek \== 'IN' then return first
  self~take
  self~expect('SAME')
  unit = self~take
  if wordpos(unit, 'SENTENCE PARAGRAPH') = 0 then .TextPart~refuse('text extender: IN SAME SENTENCE AS or IN SAME PARAGRAPH AS is expected, not "'unit'"')
  self~expect('AS')
  kids = .Array~of(first, self~primary)
  do while self~peek == 'AND'
    self~take
    kids~append(self~primary)
  end
  return .TextTogether~new(kids, unit)
::method primary private
  if self~peek == '(' then do
    self~take
    k = self~either
    self~expect(')')
    return k
  end
  return self~atom

::method atom private
  expose source extender scored thesaurus depth under
  form = ''
  level = ''
  relation = ''
  language = ''
  select
    when wordpos(self~peek, 'PRECISE STEMMED FUZZY SYNONYM') > 0 then do
      form = self~take
      self~expect('FORM')
      self~expect('OF')
      if form == 'FUZZY' then do
        level = self~take
        if wordpos(level, '1 2 3 4 5') = 0 then .TextPart~refuse('text extender: FUZZY FORM OF needs a level from 1 to 5, not "'self~show(level)'"')
      end
    end
    when self~peek == 'SOUNDS' then do
      self~take
      self~expect('LIKE')
      form = 'SOUNDS'
    end
    when self~peek == 'IS' then do
      self~take
      self~expect('ABOUT')
      form = 'ABOUT'
    end
    when self~peek == 'SAID' then do
      self~take
      form = 'SAID'
    end
    when self~peek == 'EXPAND' then do
      self~take
      relation = self~quoted('a relation')~upper
      self~expect('TERM')
      self~expect('OF')
      form = 'EXPAND'
      if thesaurus == '' then .TextPart~refuse('text extender: EXPAND needs THESAURUS "name" at the beginning')
    end
    when self~peek == 'TERM' then do
      self~take
      self~expect('OF')
    end
    when self~peek == 'BOUND' then self~take      /* word boundaries are always respected here */
    otherwise nop
  end
  if self~peek \== '' then if self~peek~left(1) \== '"' then if datatype(self~peek~changeStr('_', ''), 'M') then language = self~take
  if language \== '' then if language~right(7) \== 'ENGLISH' then .TextPart~refuse('text extender: there is no dictionary for "'language'", only for ENGLISH')
  text = self~quoted('a word or phrase')
  mask = ''
  if self~peek == 'ESCAPE' then do
    self~take
    mask = self~quoted('one character after ESCAPE')
    if mask~length \= 1 then .TextPart~refuse('text extender: ESCAPE needs one character')
  end
  select
    when form == 'ABOUT' then node = .TextAbout~new(text, extender~language)
    when form == 'SAID' then node = extender~said(text)
    when form == 'EXPAND' then do
      terms = extender~thesaurus(thesaurus)~expand(text, relation, depth)
      kids = .Array~of(.TextAtom~new(text, '', '', '', extender~language, .true))
      do t over terms
        kids~append(.TextAtom~new(t, '', '', '', extender~language, .true))
      end
      node = .TextEither~new(kids)
    end
    otherwise node = .TextAtom~new(text, form, level, mask, extender~language)
  end
  if under = 0 then scored~append(node)
  return node

/* ---------------------------------------------------------------------------------------------------------- */
/* The tree. find(index) gives document number -> array of places "first last", in positions.                 */
::class TextNode public subclass TextPart
::method find abstract

::class TextEither public subclass TextNode
::method init
  expose kids
  use strict arg kids
::method find
  expose kids
  use strict arg index
  out = .StringTable~new
  do k over kids
    found = k~find(index)
    do doc over found~allIndexes
      if out~hasIndex(doc) then out[doc] = self~class~merge(out[doc], found[doc])
      else out[doc] = found[doc]
    end
  end
  return out
/* two lists of places as one, each place once */
::method merge class
  use strict arg a, b
  seen = .StringTable~new
  out = .Array~new
  do list over .Array~of(a, b)
    do p over list
      if seen~hasIndex(p) then iterate
      seen[p] = 1
      out~append(p)
    end
  end
  return out

::class TextWithout public subclass TextNode
::attribute kid get
::method init
  expose kid
  use strict arg kid
::method find
  expose kid
  use strict arg index
  return kid~find(index)

::class TextBoth public subclass TextNode
::method init
  expose kids
  use strict arg kids
::method find
  expose kids
  use strict arg index
  out = .nil
  do k over kids
    if k~isA(.TextWithout) then iterate
    found = k~find(index)
    if out == .nil then do
      out = .StringTable~new
      do doc over found~allIndexes
        out[doc] = found[doc]
      end
      iterate
    end
    do doc over out~allIndexes
      if found~hasIndex(doc) then out[doc] = .TextEither~merge(out[doc], found[doc])
      else out~remove(doc)
    end
  end
  do k over kids
    if \k~isA(.TextWithout) then iterate
    found = k~find(index)
    do doc over out~allIndexes
      if found~hasIndex(doc) then out~remove(doc)
    end
  end
  return out

/* all of them in one sentence, or in one paragraph; the places are those of the units where all meet */
::class TextTogether public subclass TextNode
::method init
  expose kids unit
  use strict arg kids, unit
::method find
  expose kids unit
  use strict arg index
  tables = .Array~new
  do k over kids
    tables~append(k~find(index))
  end
  out = .StringTable~new
  do doc over tables[1]~allIndexes
    d = index~documents[doc]
    starts = d~sentences
    if unit == 'PARAGRAPH' then starts = d~paragraphs
    count = .StringTable~new
    places = .Array~new
    do t over tables
      if \t~hasIndex(doc) then iterate doc
      here = .StringTable~new
      do p over t[doc]
        u = d~unitOf(starts, p~word(1))
        here[u] = 1
        places~append(u p)
      end
      do u over here~allIndexes
        if count~hasIndex(u) then count[u] = count[u] + 1
        else count[u] = 1
      end
    end
    keep = .Array~new
    do p over places
      if count[p~word(1)] = tables~items then keep~append(p~subWord(2))
    end
    if keep~items > 0 then out[doc] = .TextEither~merge(keep, .Array~new)
  end
  return out

/* ---------------------------------------------------------------------------------------------------------- */
/* a word or phrase */
::class TextAtom public subclass TextNode
::attribute text get
::method init
  expose text form level language words phrases stemmed
  use strict arg text, form, level, escape, language, stemmed = .false
  /* masks: % and _ become characters no text has, unless ESCAPE says they are meant */
  t = text
  if escape \== '' then t = t~changeStr(escape || escape, '01'x)~changeStr(escape'%', '02'x)~changeStr(escape'_', '03'x)
  masked = t~pos('%') + t~pos('_') > 0
  if form == 'SYNONYM' & masked then .TextPart~refuse('text extender: SYNONYM FORM OF cannot have % or _')
  if form == 'FUZZY' & masked then .TextPart~refuse('text extender: FUZZY FORM OF cannot have % or _')
  words = .Array~new
  /* each blank-separated piece with a mask stays whole; the rest is cut as a text is */
  scanner = .TextScanner~new(language)
  do piece over t~subWords
    m = .Directory~new
    if piece~pos('%') + piece~pos('_') > 0 then do
      /* an open % is '1C'x from here and an open _ is '1D'x; the escaped ones are themselves */
      m['MASK'] = piece~changeStr('%', '1C'x)~changeStr('_', '1D'x)~changeStr('01'x, escape)~changeStr('02'x, '%')~changeStr('03'x, '_')
      words~append(m)
      iterate
    end
    do w over scanner~scan(piece~changeStr('01'x, escape)~changeStr('02'x, '%')~changeStr('03'x, '_'))
      if w~part then iterate
      m = .Directory~new
      m['WORD'] = w~surface
      words~append(m)
    end
  end
  if words~items = 0 then .TextPart~refuse('text extender: there is no word in "'text'"')
  only = .true
  do m over words
    if \m~hasIndex('MASK') then only = .false
    else if m['MASK'] \== '1C'x then only = .false
  end
  if only then .TextPart~refuse('text extender: "'text'" has no word, only masks')
::method find
  expose text form words language
  use strict arg index
  current = .nil
  optional = .false
  do m over words
    if m~hasIndex('MASK') then if m['MASK'] == '1C'x then do      /* a % alone: a word, or none */
      if current \== .nil then optional = .true
      iterate
    end
    here = self~placesOf(index, m)
    if current == .nil then do
      current = here
      iterate
    end
    /* each place so far, carried on by one that begins where it ends */
    next = .StringTable~new
    do doc over current~allIndexes
      if \here~hasIndex(doc) then iterate
      from = .StringTable~new
      do p over here[doc]
        parse var p a b
        if from~hasIndex(a) then from[a] = from[a] b
        else from[a] = b
      end
      got = .Array~new
      do p over current[doc]
        parse var p a b
        do s = b + 1 to b + 1 + optional
          if from~hasIndex(s) then do e over from[s]~subWords
            got~append(a e)
          end
        end
      end
      if got~items > 0 then next[doc] = .TextEither~merge(got, .Array~new)
    end
    current = next
    optional = .false
  end
  if form == 'SYNONYM' then if words~items = 1 then do
    /* synonyms of more than one word are phrases of their own */
    do s over language~synonyms(language~normalise(words[1]['WORD']))
      if s~words < 2 then iterate
      more = .TextAtom~new(s~changeStr('%', '')~changeStr('_', ' '), 'STEMMED', '', '', language)~find(index)
      do doc over more~allIndexes
        if current~hasIndex(doc) then current[doc] = .TextEither~merge(current[doc], more[doc])
        else current[doc] = more[doc]
      end
    end
  end
  return current

/* where one word of the phrase stands: document -> array of "first last" */
::method placesOf private
  expose form level language stemmed
  use strict arg index, m
  terms = .Array~new
  precise = form == 'PRECISE' | (form == '' & index~precise & \stemmed)
  if m~hasIndex('MASK') then do
    kind = 'N'
    if precise then kind = 'P'
    mask = m['MASK']
    if \precise then mask = language~normalise(mask)
    do w over index~words(kind)
      if self~class~fits(w, mask) then terms~append(kind'|'w)
    end
  end
  else do
    word = m['WORD']
    plain = language~normalise(word)
    select
      when precise then terms~append('P|'word)
      when form == 'FUZZY' then do
        want = word('20 38 55 73 90', level)
        do w over index~words('N')
          if self~class~likeness(w, plain, want) >= want then terms~append('N|'w)
        end
      end
      when form == 'SOUNDS' then do
        sound = self~class~soundex(plain)
        do w over index~words('N')
          if w~left(1) \== plain~left(1) then iterate
          if w \== plain then if language~isAbbreviation(w) then iterate      /* Mr is not Maier */
          if self~class~soundex(w) == sound then terms~append('N|'w)
        end
        terms~append('N|'plain)
      end
      when stemmed & language~hasWord(plain) then terms~append('L|'plain)      /* a thesaurus gives base forms */
      otherwise do
        do b over language~baseForms(plain)~subWords
          terms~append('L|' || b)
        end
        if form == 'SYNONYM' then do s over language~synonyms(plain)
          if s~words = 1 then do b over language~baseForms(s)~subWords
            terms~append('L|' || b)
          end
        end
      end
    end
  end
  out = .StringTable~new
  do term over terms
    found = index~places(term)
    do doc over found~allIndexes
      list = .Array~new
      do p over found[doc]~subWords
        parse var p a ':' n
        if n == '' then n = 1
        list~append(a (a + n - 1))
      end
      if out~hasIndex(doc) then out[doc] = .TextEither~merge(out[doc], list)
      else out[doc] = .TextEither~merge(list, .Array~new)
    end
  end
  return out

/* does a word fit a mask? '1C'x is any characters, '1D'x is one */
::method fits class
  use strict arg word, mask
  p = mask~pos('1C'x)
  if p = 0 then return self~fitsHere(word, mask)
  if mask~pos('1D'x) = 0 then do      /* only %: the fixed pieces must come in this order */
    pieces = mask~makeArray('1C'x)
    if mask~right(1) == '1C'x then pieces~append('')
    if word~left(pieces[1]~length) \== pieces[1] then return .false      /* startsWith('') is .false */
    at = pieces[1]~length + 1
    do i = 2 to pieces~items - 1
      if pieces[i] == '' then iterate
      j = word~pos(pieces[i], at)
      if j = 0 then return .false
      at = j + pieces[i]~length
    end
    tail = pieces[pieces~items]
    if word~length - tail~length + 1 < at then return .false
    return word~right(tail~length) == tail
  end
  if word~length < p - 1 then return .false
  if \self~fitsHere(word~left(p - 1), mask~left(p - 1)) then return .false
  rest = mask~substr(p + 1)
  if rest == '' then return .true
  do i = p to word~length + 1
    if self~fits(word~substr(i), rest) then return .true
  end
  return .false
::method fitsHere class private
  use strict arg word, mask
  if word~length \= mask~length then return .false
  if mask~pos('1D'x) = 0 then return word == mask
  do i = 1 to mask~length
    if mask~substr(i, 1) == '1D'x then iterate
    if mask~substr(i, 1) \== word~substr(i, 1) then return .false
  end
  return .true

/* how alike two words are, in per cent: 100 less the letters to change, add or drop (two that changed
   places count as one), over the longer word. The first letter must be the same. The manual asks for three
   letters, but its own example, conpress for compress, has only two; the example is what we follow. */
::method likeness class
  use strict arg a, b, want
  if a == b then return 100
  if a~left(1) \== b~left(1) then return 0
  la = a~length
  lb = b~length
  long = max(la, lb)
  if 100 * abs(la - lb) / long > 100 - want then return 0
  before. = 0
  row. = 0
  do j = 0 to lb
    row.j = j
  end
  do i = 1 to la
    do j = 0 to lb
      older.j = before.j
      before.j = row.j
    end
    row.0 = i
    ca = a~substr(i, 1)
    do j = 1 to lb
      k = j - 1
      cb = b~substr(j, 1)
      best = before.k + (ca \== cb)
      if before.j + 1 < best then best = before.j + 1
      if row.k + 1 < best then best = row.k + 1
      if i > 1 then if j > 1 then if ca == b~substr(k, 1) then if a~substr(i - 1, 1) == cb then do
        k2 = j - 2
        if older.k2 + 1 < best then best = older.k2 + 1
      end
      row.j = best
    end
  end
  return 100 - 100 * row.lb / long

/* Soundex (Russell and Odell, 1918): Meyer, Mayer and Maier are all M600 */
::method soundex class
  use strict arg word
  w = word~upper~translate('', xrange('00'x, '40'x) || xrange('5B'x, 'FF'x))~space(0)
  if w == '' then return word
  codes = w~translate('01230120022455012623010202', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')
  out = w~left(1)
  prev = codes~left(1)
  do i = 2 to w~length while out~length < 4
    c = codes~substr(i, 1)
    if 'HW'~pos(w~substr(i, 1)) > 0 then iterate
    if c \== '0' then if c \== prev then out = out || c
    prev = c
  end
  return out~left(4, '0')

/* ---------------------------------------------------------------------------------------------------------- */
/* IS ABOUT: the words that carry the subject, in any order. A text is about it when the words it has carry at  */
/* least half of the weight, a rare word weighing more than a common one; two of them within five words of    */
/* each other count as a third. (The manual gives the five words, not a limit; the half is ours.)              */
::class TextAbout public subclass TextNode
::method init
  expose atoms
  use strict arg text, language
  atoms = .Array~new
  seen = .StringTable~new
  do w over .TextScanner~new(language)~scan(text)
    if w~part then iterate
    plain = language~normalise(w~surface)
    if language~isStop(plain) | seen~hasIndex(plain) then iterate
    seen[plain] = 1
    atoms~append(.TextAtom~new(w~surface~changeStr('%', ' ')~changeStr('_', ' '), 'STEMMED', '', '', language))
  end
  if atoms~items = 0 then .TextPart~refuse('text extender: IS ABOUT "'text'" has no word to search for')
::method find
  expose atoms
  use strict arg index
  all = 0
  score = .StringTable~new
  places = .StringTable~new
  do a over atoms
    found = a~find(index)
    weight = RxCalcLog(1 + (index~items - found~items + 0.5) / (found~items + 0.5))
    if weight < 0.01 then weight = 0.01
    all = all + weight
    do doc over found~allIndexes
      if \score~hasIndex(doc) then do
        score[doc] = 0
        places[doc] = found[doc]
      end
      else do
        if self~near(places[doc], found[doc]) then score[doc] = score[doc] + weight / 2
        places[doc] = .TextEither~merge(places[doc], found[doc])
      end
      score[doc] = score[doc] + weight
    end
  end
  out = .StringTable~new
  do doc over score~allIndexes
    if score[doc] >= all / 2 then out[doc] = places[doc]
  end
  return out
::method near private
  use strict arg a, b
  do p over a
    do q over b
      if abs(p~word(1) - q~word(1)) <= 5 then return .true
    end
  end
  return .false

::requires 'rxmath' LIBRARY
::requires 'TextPart.cls'
::requires 'TextIndex.cls'
