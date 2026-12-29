/* TextIndex.cls - a dictionary, a scanner, and the terms of many texts (v0.1-dev4).                          */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 Dec 2026.                                             */
/*   TextLanguage   a dictionary: normalising, base forms, stop words, abbreviations, synonyms                */
/*   TextScanner    words, sentences and paragraphs of a text                                                 */
/*   TextIndex      the terms of many texts, and the search in them                                           */
/* One index keeps every term three ways, so one index answers what IBM needs several for:                    */
/*   P|Mice  as it is written     N|mice  without capitals and accents     L|mouse  its base form             */

/* ---------------------------------------------------------------------------------------------------------- */
::class TextLanguage public subclass TextPart
::attribute name get
::attribute folder get
::attribute synonymSenses      /* how many meanings of a word give synonyms, the most used first */
::method init
  expose name folder synonymSenses stop abbreviations irregular bases senses synsets
  use strict arg folder, name = 'ENGLISH'
  synonymSenses = 3
  stop = self~wordSet(folder'/stopwords.txt')
  abbreviations = self~wordSet(folder'/abbreviations.txt')
  bases = .StringTable~new
  senses = .nil
  synsets = .nil
  irregular = .StringTable~new
  s = self~openFile(folder'/irregular.txt')
  do while s~lines > 0
    parse value s~linein with form '|' pos '|' word
    if irregular~hasIndex(form) then irregular[form] = irregular[form] || '|' || word
    else irregular[form] = word
  end
  s~close
::method openFile private
  use strict arg file
  s = .Stream~new(file)
  if s~open('read') \== 'READY:' then .TextPart~refuse('text extender: cannot read the dictionary file' file)
  return s
::method wordSet private
  use strict arg file
  t = .StringTable~new
  s = self~openFile(file)
  do while s~lines > 0
    do w over s~linein~subWords
      t[w] = 1
    end
  end
  s~close
  return t
::method isStop
  expose stop
  use strict arg word
  return stop~hasIndex(word)
::method isAbbreviation
  expose abbreviations
  use strict arg word
  if word~length = 1 then return datatype(word, 'M')
  return abbreviations~hasIndex(word)

/* what an index depends on: the version, and the content of the files that decide its terms and sentences */
::method fingerprint
  expose folder name
  out = self~module_version name
  do f over 'irregular senses abbreviations stopwords'~subWords
    s = .Stream~new(folder'/'f'.txt')
    if s~query('exists') == '' then .TextPart~refuse('text extender: there is no dictionary file' folder'/'f'.txt')
    data = s~charIn(1, s~chars)
    s~close
    out = out data~length'.'data~hashCode~c2x
  end
  return out
/* small letters, and accented letters in plain ones: "Kaefer" for a K, an a with two dots, f, e, r. UTF-8 */
::method normalise
  use strict arg word
  w = word~lower
  if verify(w, xrange('00'x, '7F'x)) = 0 then return w
  do pair over self~class~accents
    if w~pos(pair[1]) > 0 then w = w~changeStr(pair[1], pair[2])
  end
  return w
::method accents class
  expose accents
  if var('ACCENTS') then return accents
  accents = .Array~new
  accents~append(.Array~of('E28099'x, "'"))
  accents~append(.Array~of('C39F'x, 'ss'))
  accents~append(.Array~of('C384'x, 'ae')); accents~append(.Array~of('C3A4'x, 'ae'))
  accents~append(.Array~of('C396'x, 'oe')); accents~append(.Array~of('C3B6'x, 'oe'))
  accents~append(.Array~of('C39C'x, 'ue')); accents~append(.Array~of('C3BC'x, 'ue'))
  accents~append(.Array~of('C386'x, 'ae')); accents~append(.Array~of('C3A6'x, 'ae'))
  accents~append(.Array~of('C592'x, 'oe')); accents~append(.Array~of('C593'x, 'oe'))
  /* second bytes after C3, first and last of a run, and the plain letter */
  do run over .Array~of('80 83 a', '85 85 a', '87 87 c', '88 8B e', '8C 8F i', '91 91 n', '92 95 o', '98 98 o', '99 9B u', '9D 9D y', ,
                        'A0 A3 a', 'A5 A5 a', 'A7 A7 c', 'A8 AB e', 'AC AF i', 'B1 B1 n', 'B2 B5 o', 'B8 B8 o', 'B9 BB u', 'BD BD y', 'BF BF y')
    parse var run a b plain
    do n = a~x2d to b~x2d
      accents~append(.Array~of('C3'x || n~d2c, plain))
    end
  end
  return accents

/* the base forms a word may have, blank between: "leaves" is leaf and leave. A word the dictionary does not
   have is its own base form. Several are kept because one word alone does not say which it is. */
::method baseForms
  expose bases irregular
  use strict arg word
  if bases~hasIndex(word) then return bases[word]
  self~loadSenses
  w = word
  if w~right(2) == "'s" then w = w~left(w~length - 2)
  else if w~right(1) == "'" then w = w~left(w~length - 1)
  out = ''
  if irregular~hasIndex(w) then do b over irregular[w]~makeArray('|')
    out = self~addWord(out, b)
  end
  if self~hasWord(w) then out = self~addWord(out, w)
  own = self~hasWord(w)
  if w~length > 3 then if datatype(w, 'M') then do try over self~endings(w)
    parse var try pos cand
    if pos == 'a' then if own then iterate      /* a homer is a pigeon, not more home */
    if self~hasWord(cand, pos) then out = self~addWord(out, cand)
  end
  if out == '' then out = w
  bases[word] = out
  return out
::method addWord private
  use strict arg list, word
  if word~pos(' ') > 0 then return list
  if wordpos(word, list) > 0 then return list
  return space(list word)
/* what a regular ending may have been added to: "pos word" */
::method endings private
  use strict arg w
  out = .Array~new
  n = w~length
  if w~right(1) == 's' then if w~right(2) \== 'ss' then do
    if w~right(3) == 'ies' then do
      out~append('n' w~left(n - 3)'y')
      out~append('v' w~left(n - 3)'y')
    end
    if w~right(2) == 'es' then do
      out~append('n' w~left(n - 2))
      out~append('v' w~left(n - 2))
    end
    out~append('n' w~left(n - 1))
    out~append('v' w~left(n - 1))
  end
  do e over .Array~of('ed v', 'ing v', 'er a', 'est a')
    parse var e end pos
    if w~right(end~length) \== end then iterate
    st = w~left(n - end~length)
    if st~length < 2 then iterate
    out~append(pos st)
    out~append(pos st'e')
    if st~right(1) == 'i' then out~append(pos st~left(st~length - 1)'y')
    if st~length > 2 then if st~right(1) == st~substr(st~length - 1, 1) then out~append(pos st~left(st~length - 1))
  end
  return out
::method hasWord
  expose senses
  use strict arg word, pos = ''
  self~loadSenses
  if pos \== '' then return senses~hasIndex(word'|'pos)
  do p over 'n v a r'~subWords
    if senses~hasIndex(word'|'p) then return .true
  end
  return .false
::method loadSenses private
  expose senses folder
  if senses \== .nil then return
  t = .StringTable~new
  s = self~openFile(folder'/senses.txt')
  do line over s~charIn(1, s~chars)~makeArray
    parse var line word '|' pos '|' ids
    t[word'|'pos] = ids
  end
  s~close
  senses = t
::method loadSynsets private
  expose synsets folder below
  if synsets \== .nil then return
  t = .StringTable~new
  below = .StringTable~new
  s = self~openFile(folder'/synsets.txt')
  do line over s~charIn(1, s~chars)~makeArray
    parse var line id '|' rest
    t[id] = rest
    parse var rest . '|' . '|' above
    do a over above~subWords
      if below~hasIndex(a) then below[a] = below[a] id
      else below[a] = id
    end
  end
  s~close
  synsets = t
/* the synsets of a word, at most limit of each part of speech, the most used first */
::method synsetsOf
  expose senses
  use strict arg word, limit
  self~loadSenses
  out = ''
  do p over 'n v a r'~subWords
    if senses~hasIndex(word'|'p) then out = out senses[word'|'p]~subWord(1, limit)
  end
  return out~strip
::method wordsOf
  expose synsets
  use strict arg id
  self~loadSynsets
  parse value synsets[id] with . '|' members '|' .
  return members~makeArray(';')
/* the synsets one step above or below */
::method step
  expose synsets below
  use strict arg id, up
  self~loadSynsets
  if up then do
    parse value synsets[id] with . '|' . '|' above
    return above
  end
  if below~hasIndex(id) then return below[id]
  return ''
/* other words for a word in any of its forms: an array, some of more than one word */
::method synonyms
  expose synonymSenses
  use strict arg word
  seen = .StringTable~new
  out = .Array~new
  own = self~baseForms(word)
  do b over own~subWords
    do id over self~synsetsOf(b, synonymSenses)~subWords
      do m over self~wordsOf(id)
        m = self~normalise(m)
        if seen~hasIndex(m) | wordpos(m, own) > 0 & m~words = 1 then iterate
        seen[m] = 1
        out~append(m)
      end
    end
  end
  return out

/* ---------------------------------------------------------------------------------------------------------- */
/* One text cut into words. words is an array of TextWord; a word knows where it is in the text, its position  */
/* (the first word is 1), its sentence and its paragraph.                                                     */
::class TextWord public
::attribute surface
::attribute first            /* its first and last character in the text */
::attribute last
::attribute position
::attribute parts            /* how many positions it takes: "system-based" takes two */
::attribute sentence
::attribute paragraph
::attribute part             /* .true for "system" inside "system-based" */
::method init
  expose surface first last position parts sentence paragraph part
  use strict arg surface, first, last, position, parts, sentence, paragraph, part = .false

::class TextScanner public subclass TextPart
::attribute language get
::method init
  expose language keep
  use strict arg language
  /* what may stand in a word: letters, digits, bytes of UTF-8 letters, and marks that only count inside */
  keep = xrange('ALNUM') || xrange('80'x, 'FF'x) || "'-/.,@+$:_&%"

::method scan
  expose language keep
  use strict arg text
  words = .Array~new
  /* quotes, dashes and dots of UTF-8 are no part of a word; three bytes each, so nothing moves */
  t = text
  if t~pos('E280'x) > 0 then do
    do m over .Array~of('E2809C'x, 'E2809D'x, 'E28098'x, 'E28093'x, 'E28094'x)
      t = t~changeStr(m, '   ')
    end
    t = t~changeStr('E280A6'x, '...')
  end
  pos = 1
  sentence = 1
  paragraph = 1
  n = t~length
  i = verify(t, keep, 'M')
  do while i > 0
    j = verify(t, keep, 'N', i)
    if j = 0 then j = n + 1
    chunk = t~substr(i, j - i)
    /* marks at either end are not the word's: a $ before and a + or % after are */
    b = verify(chunk, "'-/.,@+:_&%", 'N')
    if b > 0 then do
      e = chunk~length
      do while e > b
        ch = chunk~substr(e, 1)
        if ch == '%' then if datatype(chunk~substr(e - 1, 1), 'W') then leave
        if "'-/.,@:_&$%"~pos(ch) > 0 then e = e - 1
        else if e > b + 2 then do
          if chunk~substr(e - 2, 3) \== 'E28099'x then leave
          e = e - 3
        end
        else leave
      end
      if chunk~substr(b, e - b + 1) \== '$' then pos = self~addWords(words, chunk~substr(b, e - b + 1), i + b - 1, pos, sentence, paragraph)
      last = i + e - 1
    end
    else last = i - 1
    i = verify(t, keep, 'M', j)
    if i = 0 then leave
    /* what is between this word and the next says whether a sentence or a paragraph ends */
    gap = t~substr(last + 1, i - last - 1)
    if words~items = 0 then iterate
    if gap~pos('0A'x) > 0 then do
      g = gap~changeStr('0D'x, '')~changeStr('09'x, '')~changeStr(' ', '')
      if g~pos('0A0A'x) > 0 then do
        paragraph = paragraph + 1
        sentence = sentence + 1
        iterate
      end
    end
    if gap~pos('!') + gap~pos('?') > 0 then sentence = sentence + 1
    else if gap~pos('.') > 0 then do
      if \language~isAbbreviation(words[words~last]~surface~lower) then sentence = sentence + 1
    end
  end
  return words

/* one chunk: a word, or words with a mark between that is no part of either ("mission/responsibility") */
::method addWords private
  use strict arg words, chunk, start, pos, sentence, paragraph
  do cut over .Array~of('/', ',', ':', '&')
    c = chunk~pos(cut, 2)
    if c = 0 | c = chunk~length then iterate
    if datatype(chunk~substr(c - 1, 1), 'W') then if datatype(chunk~substr(c + 1, 1), 'W') then iterate      /* 10/22/90, 14,225 */
    if cut == '&' then if chunk~length < 5 then iterate      /* R&D */
    if cut == '/' then if chunk~pos('/', c + 1) > 0 | chunk~pos('.') > 0 then iterate      /* a path */
    if cut == ':' then if chunk~substr(c, 3) == '://' then return self~addOne(words, chunk, start, pos, sentence, paragraph)
    pos = self~addWords(words, chunk~left(c - 1), start, pos, sentence, paragraph)
    return self~addWords(words, chunk~substr(c + 1), start + c, pos, sentence, paragraph)
  end
  return self~addOne(words, chunk, start, pos, sentence, paragraph)
::method addOne private
  use strict arg words, chunk, start, pos, sentence, paragraph
  /* "system-based": the word, and its parts beside it */
  if chunk~pos('-') > 1 then if verify(chunk, xrange('DIGIT') || '-/.,') > 0 then do
    parts = chunk~makeArray('-')
    whole = .true
    do p over parts
      if p == '' then whole = .false
    end
    if whole then if parts~items > 1 then do
      words~append(.TextWord~new(chunk, start, start + chunk~length - 1, pos, parts~items, sentence, paragraph))
      at = start
      do p over parts
        words~append(.TextWord~new(p, at, at + p~length - 1, pos, 1, sentence, paragraph, .true))
        at = at + p~length + 1
        pos = pos + 1
      end
      return pos
    end
  end
  words~append(.TextWord~new(chunk, start, start + chunk~length - 1, pos, 1, sentence, paragraph))
  return pos + 1

/* ---------------------------------------------------------------------------------------------------------- */
/* One text in an index. Sentences and paragraphs are kept as the position each begins at.                    */
::class TextDocument public
::attribute number
::attribute text
::attribute length           /* in words */
::attribute sentences
::attribute paragraphs
::method init
  expose number text length sentences paragraphs
  use strict arg number, text
  length = 0
  sentences = .Array~new
  paragraphs = .Array~new
::method unitOf
  use strict arg starts, position
  low = 1
  high = starts~items
  do while low < high
    mid = (low + high + 1) % 2
    if starts[mid] <= position then low = mid
    else high = mid - 1
  end
  return low

/* ---------------------------------------------------------------------------------------------------------- */
/* The terms of many texts. A text is known by itself: the same text twice is one document, and the text a     */
/* row holds now always finds its own terms, so an index can lack a text but never hold a wrong one.           */
/* postings: term -> document number -> the places, "17" or "17:2" for a word of two positions.                */
::class TextIndex public subclass TextPart
::attribute language get
::attribute precise get      /* .true: a search word means itself as written, unless its form says otherwise */
::attribute documents get
::attribute generation get
::attribute scanner get
::method init
  expose language precise documents byText postings generation scanner answers vocabulary total alone terms removals
  use strict arg language, precise = .false
  documents = .StringTable~new
  byText = .StringTable~new
  postings = .StringTable~new
  terms = .StringTable~new
  scanner = .TextScanner~new(language)
  answers = .StringTable~new
  vocabulary = .StringTable~new
  alone = .StringTable~new
  generation = 0
  removals = 0
  total = 0
::method items
  expose documents
  return documents~items
::method averageLength
  expose documents total
  if documents~items = 0 then return 1
  return max(1, total / documents~items)
::method numberOf      /* the document that is this text, or '' */
  expose byText
  use strict arg text
  if byText~hasIndex(text) then return byText[text]
  return ''
::method texts
  expose byText
  return byText~allIndexes
::method changed private
  expose generation answers vocabulary alone
  generation = generation + 1
  answers = .StringTable~new
  vocabulary = .StringTable~new
  alone = .StringTable~new

::method add guarded
  expose language documents byText scanner total last
  use strict arg text
  text = text~string
  if byText~hasIndex(text) then return byText[text]
  if \var('LAST') then last = 0
  last = last + 1
  d = .TextDocument~new(last, text)
  sent = 0
  para = 0
  do w over scanner~scan(text)
    if w~sentence \= sent then do
      sent = w~sentence
      d~sentences~append(w~position)
    end
    if w~paragraph \= para then do
      para = w~paragraph
      d~paragraphs~append(w~position)
    end
    d~length = w~position + w~parts - 1
    place = w~position
    if w~parts > 1 then place = place':'w~parts
    do term over self~termsOf(w~surface)
      if \term~hasIndex(last) then term[last] = place
      else term[last] = term[last] place
    end
  end
  documents[last] = d
  byText[text] = last
  total = total + d~length
  self~changed
  return last
/* the posting tables a word goes into, worked out once for each way a word is written */
::method termsOf private
  expose language postings terms
  use strict arg surface
  if terms~hasIndex(surface) then return terms[surface]
  plain = language~normalise(surface)
  keys = .Array~of('P|'surface, 'N|'plain)
  if plain~right(2) == "'s" then keys~append('N|'plain~left(plain~length - 2))
  do base over language~baseForms(plain)~subWords
    keys~append('L|'base)
  end
  out = .Array~new
  do k over keys
    if \postings~hasIndex(k) then postings[k] = .StringTable~new
    out~append(self~tableOf(k))
  end
  terms[surface] = out
  return out

/* the table of a term that is there. A loaded index keeps a term as its line of the file until it is asked for:
   most never are, and so loading is quick. "doc places;doc places" */
::method tableOf private
  expose postings
  use strict arg term
  p = postings[term]
  if \p~isA(.String) then return p
  table = .StringTable~new
  do one over p~makeArray(';')
    parse var one doc places
    table[doc] = places
  end
  postings[term] = table
  return table

::method removals      /* how many texts were ever taken out: who keeps document numbers must look here */
  expose removals
  return removals
::method remove guarded
  expose removals documents byText postings total terms scanner language
  use strict arg text
  if \byText~hasIndex(text) then return .false
  doc = byText[text]
  /* its own words say which terms it is under */
  do w over scanner~scan(text)
    do table over self~termsOf(w~surface)
      table~remove(doc)
    end
    plain = language~normalise(w~surface)
    gone = .Array~of('P|'w~surface, 'N|'plain)
    if plain~right(2) == "'s" then gone~append('N|'plain~left(plain~length - 2))
    do base over language~baseForms(plain)~subWords
      gone~append('L|'base)
    end
    do k over gone
      if postings~hasIndex(k) then if self~tableOf(k)~items = 0 then do
        postings~remove(k)
        terms~remove(w~surface)
      end
    end
  end
  removals = removals + 1
  total = total - documents[doc]~length
  documents~remove(doc)
  byText~remove(text)
  terms = .StringTable~new      /* they hold tables that are gone */
  self~changed
  return .true

/* document number -> places, for one term; an empty table if there is none */
::method places
  expose postings
  use strict arg term
  if postings~hasIndex(term) then return self~tableOf(term)
  return .StringTable~new
::method hasTerm
  expose postings
  use strict arg term
  return postings~hasIndex(term)
/* the words of one kind (P, N or L), for a search that has to look at them all */
::method words
  expose postings vocabulary
  use strict arg kind
  if vocabulary~hasIndex(kind) then return vocabulary[kind]
  out = .Array~new
  do term over postings~allIndexes
    if term~left(2) == kind'|' then out~append(term~substr(3))
  end
  vocabulary[kind] = out
  return out

/* the answer to a TextArgument: document number -> array of places. Kept until the index changes. */
::method search
  expose answers
  use strict arg argument
  if \answers~hasIndex(argument~source) then answers[argument~source] = argument~root~find(self)
  return answers[argument~source]

/* the index that knows a text: this one, or an index of that text alone. So a row that was changed after the
   last update is still answered from what it says now. */
::method holding
  expose language precise byText alone
  use strict arg text
  if byText~hasIndex(text) then return self
  if \alone~hasIndex(text) then do
    if alone~items >= 1000 then alone = .StringTable~new
    one = .TextIndex~new(language, precise)
    one~add(text)
    alone[text] = one
  end
  return alone[text]

::method contains
  use strict arg text, argument
  ix = self~holding(text)
  return ix~search(argument)~hasIndex(ix~numberOf(text))
::method matches      /* how many places */
  use strict arg text, argument
  ix = self~holding(text)
  doc = ix~numberOf(text)
  found = ix~search(argument)
  if \found~hasIndex(doc) then return 0
  return found[doc]~items

/* 0 to 1: how well a text is described by the argument. For each term of the argument that is not under NOT:
   how often it is there, for a text of this length, times how rare it is among all the texts. */
::method rank
  use strict arg text, argument
  ix = self~holding(text)
  doc = ix~numberOf(text)
  if \ix~search(argument)~hasIndex(doc) then return 0
  len = ix~documents[doc]~length
  got = 0
  all = 0
  do node over argument~scored
    here = ix~answerOf(node)
    everywhere = self~answerOf(node)~items
    weight = RxCalcLog(1 + (self~items - everywhere + 0.5) / (everywhere + 0.5))
    if weight < 0.01 then weight = 0.01
    all = all + weight
    if \here~hasIndex(doc) then iterate
    f = here[doc]~items
    got = got + weight * f / (f + 1.2 * (0.25 + 0.75 * len / self~averageLength))
  end
  if all = 0 then return 0
  return format(got / all, , 4)
::method answerOf
  expose answers
  use strict arg node
  key = 'node' node~identityHash
  if \answers~hasIndex(key) then answers[key] = node~find(self)
  return answers[key]

/* the characters of a text that matched: array of "first last", in order, none inside another */
::method spans
  use strict arg text, argument
  ix = self~holding(text)
  doc = ix~numberOf(text)
  out = .Array~new
  found = ix~search(argument)
  if \found~hasIndex(doc) then return out
  first = .StringTable~new
  last = .StringTable~new
  do w over ix~scanner~scan(text)
    if \first~hasIndex(w~position) then first[w~position] = w~first
    if w~parts = 1 then last[w~position] = w~last
  end
  order = .Array~new
  do place over found[doc]
    parse var place a b
    order~append(first[a]~right(9, '0') last[b]~right(9, '0'))
  end
  upTo = 0
  do o over order~sort
    parse var o a b
    a = a~strip('L', '0')
    b = b~strip('L', '0')
    if b <= upTo then iterate
    if a <= upTo then a = upTo + 1
    out~append(a b)
    upTo = b
  end
  return out
::method highlight
  use strict arg text, argument, before = '<<', after = '>>'
  out = ''
  at = 1
  do s over self~spans(text, argument)
    parse var s a b
    out = out || text~substr(at, a - at) || before || text~substr(a, b - a + 1) || after
    at = b + 1
  end
  return out || text~substr(at)

/* ------------------------------------------------------------------ on disk */
/* The file: a first line that says what made it, a line and the text for each document, a line for each term,
   and a last line with the counts. It is written beside its place and moved there when it is whole. ooRexx does
   not move a file onto another, so the old one is deleted first: a machine that stops between the two leaves no
   index, and the next start makes a new one. It never leaves half a file under the name. */
::constant FORMAT 'oorexx_text_extender index 1'
::method save guarded
  expose language precise documents postings last
  use strict arg file
  part = file'.'SysQueryProcess('PID')'.part'      /* two programs may save at once */
  s = .Stream~new(part)
  if s~open('write replace') \== 'READY:' then .TextPart~refuse('text extender: cannot write the index' part)
  if \var('LAST') then last = 0
  s~lineout(self~FORMAT'|'language~fingerprint'|'precise'|'last)
  do n over documents~allIndexes
    d = documents[n]
    s~lineout('D' n d~length d~text~length d~sentences~makeString('L', ',') d~paragraphs~makeString('L', ','))
    s~lineout(d~text)
  end
  do term over postings~allIndexes
    p = postings[term]
    if \p~isA(.String) then do
      list = .Array~new
      do n over p~allIndexes
        list~append(n p[n])
      end
      p = list~makeString('L', ';')
    end
    s~lineout('T' term || '09'x || p)
  end
  s~lineout('E' documents~items postings~items)
  state = s~state
  s~close
  if state == 'ERROR' then .TextPart~refuse('text extender: writing the index' part 'failed')
  if SysFileExists(file) then call SysFileDelete file
  if SysFileMove(part, file) \= 0 then .TextPart~refuse('text extender: cannot put the index in its place:' file)
  return self
/* an index from its file, or .nil with the reason in lastReason. A file of another dictionary, another type, or one that is cut short is not used. */
::method lastReason class
  expose reason
  return reason
::method load class
  expose reason
  use strict arg file, language, precise = .false
  reason = ''
  s = .Stream~new(file)
  if s~query('exists') == '' then do
    reason = 'there is no file' file
    return .nil
  end
  s~open('read')
  parse value s~linein with format '|' made '|' type '|' last
  select
    when format \== self~FORMAT then reason = 'it is not an index file of this version'
    when made \== language~fingerprint then reason = 'it was made with another dictionary or another version'
    when type \== precise~string then reason = 'it is of the other index type'
    otherwise nop
  end
  if reason == '' then do
    signal on syntax name cut
    ix = self~new(language, precise)
    if \ix~take(s, last) then reason = 'it is cut short'
    signal off syntax
  end
  s~close
  if reason \== '' then return .nil
  return ix
cut:
  s~close
  reason = 'it cannot be read'
  return .nil
::method take
  expose documents byText postings total last
  use strict arg s, lastNumber
  last = lastNumber
  rest = s~charIn(, s~chars)
  at = 1
  do forever
    e = rest~pos('0A'x, at)
    if e = 0 then return .false
    kind = rest~substr(at, 1)
    if kind \== 'D' then leave
    parse value rest~substr(at, e - at) with . n length size sentences paragraphs
    text = rest~substr(e + 1, size)
    if rest~substr(e + 1 + size, 1) \== '0A'x then return .false
    d = .TextDocument~new(n, text)
    d~length = length
    d~sentences = sentences~makeArray(',')
    d~paragraphs = paragraphs~makeArray(',')
    documents[n] = d
    byText[text] = n
    total = total + length
    at = e + size + 2
  end
  do line over rest~substr(at)~makeArray
    if line~left(1) == 'T' then do
      parse var line 3 term '09'x p
      postings[term] = p
    end
    else if line~left(1) == 'E' then do
      parse var line . a b .
      return a = documents~items & b = postings~items
    end
    else return .false
  end
  return .false

::requires 'rxmath' LIBRARY
::requires 'TextPart.cls'
