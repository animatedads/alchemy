/* realiser.cls - English out, from concepts only.                         */
/* Every word comes from a reverse lookup in the lexicon, keyed by concept */
/* id. No gloss is read and nothing is predicted.                          */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                        */

::class Realiser public
/* Boston Crab version and date this class last changed */
::method module_version class
  return "0.119"
::method module_lastChanged class
  return "2027-01-02"
::method module_version
  return "0.119"
::method module_lastChanged
  return "2027-01-02"
::attribute rd unguarded
::attribute seen unguarded
/* v0.43: with marking on, the words for an entity or an event carry an
   invisible marker naming it, so a sentence can be cut into segments that
   each keep their meaning (~segments). Off by default: the text is then
   exactly as before. */
::attribute marking unguarded

::method init
  expose rd seen marking
  use arg rd
  seen = .StringTable~new
  marking = .false

/* ---- markers (v0.43) -------------------------------------------------
   start: '1E'x, kind (E entity, C concept), the id, '1F'x; end: '1D'x */
::method mark
  expose marking
  use arg kind, id, text
  if \marking then return text
  if text == '' then return text
  return '1E'x||kind||id||'1F'x||text||'1D'x

/* the text without markers */
::method plain
  use arg s
  out = ''
  do while s \== ''
    a = s~pos('1E'x)
    z = s~pos('1D'x)
    if a = 0 & z = 0 then leave
    if a > 0 & (z = 0 | a < z) then do
      b = s~pos('1F'x, a)
      out = out||s~left(a - 1)
      s = s~substr(b + 1)
    end
    else do
      out = out||s~left(z - 1)
      s = s~substr(z + 1)
    end
  end
  return out||s

/* a marked sentence cut into runs: each a Directory with TEXT (no leading
   space), SEP (the spaces before it), ENTITY and CONCEPT (the innermost of
   each kind around it, or ''), and WITHIN (entity ids further out) */
::method segments
  use arg s
  out = .Array~new
  stack = .Array~new
  buf = ''
  carry = ''
  i = 1
  do while i <= s~length
    ch = s~substr(i, 1)
    if ch == '1E'x | ch == '1D'x then do
      call flush
      if ch == '1E'x then do
        b = s~pos('1F'x, i)
        stack~append(s~substr(i + 1, b - i - 1))
        i = b + 1
      end
      else do
        if stack~items > 0 then stack~delete(stack~items)
        i = i + 1
      end
      iterate
    end
    buf = buf||ch
    i = i + 1
  end
  call flush
  return out

flush:
  if buf == '' then return
  /* spaces between runs belong to the run after them */
  buf = carry||buf
  carry = ''
  t = buf~strip('B')
  if t == '' then do
    carry = buf
    buf = ''
    return
  end
  sep = buf~left(buf~pos(t) - 1)
  carry = buf~substr(buf~pos(t) + t~length)
  d = .Directory~new
  d['TEXT'] = t
  d['SEP'] = sep
  d['ENTITY'] = ''
  d['CONCEPT'] = ''
  d['WITHIN'] = ''
  do k = stack~items to 1 by -1
    m = stack[k]
    if m~left(1) == 'E' then do
      if d['ENTITY'] == '' then d['ENTITY'] = m~substr(2)
      else d['WITHIN'] = (d['WITHIN'] m~substr(2))~strip
    end
    if m~left(1) == 'C' then if d['CONCEPT'] == '' then if d['ENTITY'] == '' then d['CONCEPT'] = m~substr(2)
  end
  out~append(d)
  buf = ''
  return

::method lex
  expose rd
  return rd~lex

::method reader
  expose rd
  return rd

/* v0.70: the words of a comparison after the verb */
::method cmpText
  expose rd
  use arg p, c, isBe
  roles = p['ROLES']
  kindW = ''
  if roles~hasIndex('counted') then do
    parse value roles['counted'] with 'KINDS:' kc
    kindW = self~noun(kc, .true)
    /* v0.78: "five more cups of flour than sugar" */
    if roles~hasIndex('unit') then kindW = self~noun(roles['unit']~substr(7), .true) 'of' self~noun(kc, .false)
  end
  th = roles['than']
  if th~pos('KINDS:') = 1 & th~pos('/') = 0 then thanW = self~noun(th~substr(7), \roles~hasIndex('unit'))
  else do
    oc = c~copy
    oc['CASE'] = 'obj'
    thanW = self~ent(th, oc)
  end
  s = ''
  if roles~hasIndex('times') then do
    f = roles['times']
    select
      when f = 1 then s = ''      /* as tall as (v0.108) */
      when f = 2 then s = 'twice'
      when f = 0.5 then s = 'half'
      otherwise s = f 'times'
    end
    if p~hasIndex('CMPADJ') then return (s 'as' p['CMPADJ'])~space 'as' thanW
    return (s 'as many' kindW)~space 'as' thanW
  end
  by = ''
  if roles~hasIndex('by') then by = roles['by']
  cw = p['CMPWORD']
  if isBe then return (by kindW cw)~space 'than' thanW
  return (by cw kindW)~space 'than' thanW

::method w
  use arg key
  t = self~lex~label(key)
  /* v0.79: the text said "will walk", the say-back needs "walks" */
  if t == '' then if key~left(2) == 'V/' then if key~right(6) == '/pres3' then do
    b = self~lex~label(key~left(key~length - 5)'base')
    if b \== '' then do
      parse var b b1 b2
      if b1 == 'have' then return ('has' b2)~strip
      if wordpos(b1~right(2), 'ch sh ss') > 0 | wordpos(b1~right(1), 'x z o') > 0 then b1 = b1'es'
      else if b1~right(1) == 'y' then if pos(b1~substr(b1~length - 1, 1), 'aeiou') = 0 then b1 = b1~left(b1~length - 1)'ies'
      else b1 = b1's'
      else b1 = b1's'
      return (b1 b2)~strip
    end
  end
  if t == '' then if key~left(2) == 'V/' then if key~right(4) == '/ing' then do
    b = self~lex~label(key~left(key~length - 3)'base')
    if b \== '' then do
      if b~right(1) == 'e' then if wordpos(b~right(2), 'ee ye oe ie') = 0 then return b~left(b~length - 1)'ing'
      if b~length = 3 then if pos(b~substr(2, 1), 'aeiou') > 0 then if pos(b~right(1), 'aeiouwxy') = 0 then return b||b~right(1)'ing'
      return b'ing'
    end
  end
  if t == '' then if key~left(2) == 'V/' then if key~right(6) == '/pres3' then do
    b = self~lex~label(key~left(key~length - 5)'pres')      /* has */
    if b \== '' then return b
    b = self~lex~label(key~left(key~length - 5)'base')
    if b \== '' then do
      if wordpos(b~right(2), 'ss sh ch') > 0 | wordpos(b~right(1), 'x z o') > 0 then return b'es'
      if b~right(1) == 'y' then if pos(b~substr(max(1, b~length - 1), 1), 'aeiou') = 0 then return b~left(b~length - 1)'ies'
      return b's'
    end
  end
  /* v0.60: a verb whose only past the lexicon holds is marked as a
     participle ("shone", which the WordNet import's -ne rule marks) is
     said with that form, not as [?] */
  if t == '' then if key~left(2) == 'V/' then if key~right(5) == '/past' then do
    t = self~lex~label(key'/pp')
    /* never a form that is only a participle: "the claw been a long week"
       is worse than [?] */
    if wordpos(t, self~lex~ppOnly) > 0 then t = ''
  end
  return t

::method cap
  expose rd
  use arg s
  if s == '' then return s
  /* a name as it was written ("ooRexx", "README"), else capitalised */
  if rd~spelling~hasIndex(s) then return rd~spelling[s]
  /* marked text (v0.43): the first letter after any opening markers */
  if s~left(1) == '1E'x then do
    k = 1
    do while s~substr(k, 1) == '1E'x
      k = s~pos('1F'x, k) + 1
    end
    pl = self~plain(s)
    if rd~spelling~hasIndex(pl) then return s~changeStr(pl, rd~spelling[pl], 1)
    return s~left(k - 1)||s~substr(k, 1)~upper||s~substr(k + 1)
  end
  return s~left(1)~upper||s~substr(2)

::method adj
  use arg a
  if a~left(2) == 'D:' then return a~substr(3)      /* v0.83 */
  if a~left(2) == 'W:' then return a~substr(3)~changeStr('_', ' ')      /* "first", "revised" (v0.81) */
  /* a name used to say which one: the KLM aircraft */
  if a~left(2) == 'N:' then do
    nm = ''
    do wd over a~substr(3)~changeStr('_', ' ')~subWords
      nm = nm self~cap(wd)
    end
    return nm~strip
  end
  t = self~w('A/'||a)
  if t == '' then t = self~noun(a, .false)
  return t

/* "cool and wet", "dark, warm and damp" */
::method adjList
  use arg list
  /* "some green peaches", not "some and green" (v0.78) */
  lead = ''
  do while words(list) > 1
    if wordpos(self~plain(self~adj(word(list, 1))), 'some more many too most any every') = 0 then leave
    lead = lead self~adj(word(list, 1))
    list = subword(list, 2)
  end
  if lead \== '' then return lead~strip self~adjList(list)
  /* "different water bottles": a thing named to say which sort stands next to
     the noun, with no "and" before it (v0.81) */
  tail = ''
  do while words(list) > 1
    lw = word(list, words(list))
    if lw~pos(':') > 0 then leave
    if word(list, words(list) - 1)~left(2) == 'D:' then leave
    if self~w('A/'lw) \== '' then leave
    tail = self~adj(lw) tail
    list = subword(list, 1, words(list) - 1)
  end
  if tail \== '' then return self~adjList(list) tail~strip
  /* "free and pretty good" (v0.83): how good goes with good */
  if list~pos('D:') > 0 then do
    parts = .Array~new
    dg = ''
    do k = 1 to words(list)
      a = word(list, k)
      if a~left(2) == 'D:' then dg = dg a~substr(3)
      else do
        parts~append((dg self~adj(a))~strip)
        dg = ''
      end
    end
    out = ''
    do k = 1 to parts~items
      if k > 1 then if k = parts~items then out = out 'and'
      else out = out||','
      out = out parts[k]
    end
    return (out dg)~strip
  end
  n = words(list)
  out = ''
  do k = 1 to n
    if k > 1 then do
      if k = n then out = out 'and'
      else out = out||','
    end
    out = out self~adj(word(list, k))
  end
  return out~strip

::method noun
  use arg c, plural
  if plural then do
    t = self~w('N/'||c||'/pl')
    if t \== '' then return t
  end
  t = self~w('N/'||c||'/sg')
  if t == '' then t = self~w('N/'||c||'/pl')      /* "scissors" (v0.79) */
  if wordpos(t, 'monday tuesday wednesday thursday friday saturday sunday january february april june july august september october november december christmas') > 0 then t = t~left(1)~upper||t~substr(2)
  return t

/* how to say an entity or value. ctx: SPEAKER ADDRESSEE AGENT CASE */
::method ent
  use arg id, ctx
  text = self~entText(id, ctx)
  /* "all three of the cakes", "all the three cakes" (v0.85) */
  if ctx~hasIndex('ALLOF') then if ctx['ALLOF']~hasIndex(id) then do
    num = ctx['ALLOF'][id]
    w = self~plain(text)~space
    if num == '' then do
      if wordpos(w~word(1), 'us you them') > 0 then text = 'all of' text
      else if wordpos(w~word(1), 'the my your his her its our their') > 0 then text = 'all' text
    end
    else do
      nw = self~plain(self~w('NUM/'num))
      if nw \== '' then if wordpos(w~word(1), 'us you them the my your his her its our their') > 0 then do
        if wordpos(nw, w) > 0 then text = 'all' text
        else text = 'all' nw 'of' text
      end
    end
  end
  return self~mark('E', id, text)

::method entText
  expose rd seen
  use arg id, ctx
  if id == '' then return '[someone]'
  /* v0.79: the writer, the reader and "we" of a text */
  if rd~ents~hasIndex(id) then if rd~ents[id]~person \== '' then do
    same = .false
    if ctx['CASE'] == 'obj' then if ctx~hasIndex('AGENT') then same = id == ctx['AGENT']
    wh = wordpos(rd~ents[id]~person, 'writer reader we')
    if same then return word('myself yourself ourselves', wh)
    if ctx['CASE'] == 'obj' then return word('me you us', wh)
    return word('I you we', wh)
  end
  if rd~ents~hasIndex(id) then if rd~ents[id]~unnamed \== '' then do      /* v0.81 */
    wh = wordpos(rd~ents[id]~unnamed, 'he she it they')
    if ctx['CASE'] == 'obj' then do
      if ctx~hasIndex('AGENT') then if id == ctx['AGENT'] then return word('himself herself itself themselves', wh)
      return word('him her it them', wh)
    end
    return word('he she it they', wh)
  end
  if rd~ents~hasIndex(id) then if rd~ents[id]~demo \== '' then return rd~ents[id]~demo      /* v0.80 */
  if rd~ents~hasIndex(id) then if rd~ents[id]~restOf == 1 then return 'the rest'   /* v0.78 */
  /* "at 3:25 pm" (v0.76): said as a bare "at", so times never showed */
  if id~left(6) == 'CLOCK:' then do
    ckM = id~substr(7)
    if \datatype(ckM, 'W') then return ckM
    /* "at eight", "at six o'clock" (v0.84) */
    if rd~hoursSaid~hasIndex(ckM) then return rd~hoursSaid[ckM]
    /* as it is held: the reader does not keep am or pm */
    return (ckM % 60)':'right(ckM // 60, 2, '0')
  end
  if ctx~hasIndex('SPEAKER') then if id == ctx['SPEAKER'] then do
    if ctx['CASE'] == 'obj' then return 'me'
    return 'I'
  end
  if ctx~hasIndex('ADDRESSEE') then if id == ctx['ADDRESSEE'] then return 'you'
  /* v0.68: the subject again as an object is a reflexive, "Mara hurt
     herself"; a living thing of unknown gender keeps its name */
  if ctx['CASE'] == 'obj' then if ctx~hasIndex('AGENT') then if id == ctx['AGENT'] then if rd~ents~hasIndex(id) then do
    re = rd~ents[id]
    if re~plural then return 'themselves'
    g = rd~genderOf(id)
    if g == 'm' then return 'himself'
    if g == 'f' then return 'herself'
    if ctx['PLACE'] == 1 then return 'it'      /* "40 flowers in it" (v0.78) */
    if re~name == '' then return 'itself'
    if ctx['SELFWORD'] \== .nil then return ctx['SELFWORD']      /* "Kim cut herself": the text's word (v0.112) */
  end
  /* v0.71: a thing known by its number in a series, "the second school" */
  if rd~ents~hasIndex(id) then if rd~ents[id]~intro == 'ord' then if datatype(rd~ents[id]~ordval, 'W') then if rd~ents[id]~ordval >= 1 then if rd~ents[id]~ordval <= 10 then
    return 'the' word('first second third fourth fifth sixth seventh eighth ninth tenth', rd~ents[id]~ordval) self~noun(rd~ents[id]~concept, .false)
  if id~pos('COUNT:') = 1 then do
    parse var id 'COUNT:' cc ':' nc ':' nv
    return self~w('NUM/'nc) self~noun(cc, nv \= 1)
  end
  if id~pos('KINDS:') = 1 then do
    parse value id~substr(7) with kc '/' ka
    if ka == 'W:any' then do      /* v0.82 */
      nw = self~noun(kc, .false)
      if self~plain(nw) == 'person' then return 'anyone'
      if self~plain(nw) == 'thing' then return 'anything'
      return 'any' nw
    end
    if ka == 'W:no' then return 'no' self~noun(kc, .false)
    if ka \== '' then return self~adjList(ka~changeStr('+', ' '))~strip self~noun(kc, wordpos('W:any', ka~changeStr('+', ' ')) = 0 & wordpos('W:every', ka~changeStr('+', ' ')) = 0)
    return self~noun(kc, .true)
  end
  if id~pos('KIND:') = 1 then do
    nw = self~noun(id~substr(6), .false)
    if nw == 'thing' then nw = 'anything'      /* "does not have anything" (v0.80) */
    return nw
  end
  if id~pos('EVERY:') = 1 then return 'every' self~noun(id~substr(7), .false)
  if \rd~ents~hasIndex(id) then do
    /* a bare concept: here, now, tomorrow */
    t = self~w('DEIXIS/'||id)
    if t == '' then t = self~w('ADV/'||id)
    if t == '' then t = self~noun(id, .false)
    return t
  end
  e = rd~ents[id]
  /* a name is said with each word capitalised: Circular Quay */
  if e~name \== '' then do
    nm = ''
    /* the whole name the first time, "Jeff Sherrar", then "Jeff" (v0.79) */
    if e~fullName \== '' then if \seen~hasIndex('NAME'id) then do
      seen['NAME'id] = 1
      do wd over e~fullName~subWords
        nm = nm self~cap(wd)
      end
      return nm~strip
    end
    do wd over e~name~subWords
      nm = nm self~cap(wd)
    end
    /* "a dog called Rex", the first time only (v0.77) */
    if e~intro == 'called' then if \seen~hasIndex(id) then do
      seen[id] = 1
      ca = ''
      do a over e~introAttrs~subWords
        ca = ca self~adj(a)
      end
      return self~an(('a' ca self~noun(e~concept, .false))~space) 'called' nm~strip
    end
    return nm~strip
  end
  if e~intro == 'someone' then return 'someone'
  if e~intro == 'something' then return 'something'
  if e~intro == 'all' then if e~amount \== '' then return 'all' self~w('NUM/'e~amount) self~noun(rd~ents[e~members~word(1)]~concept, .true)
  if e~members \== '' then do
    if ctx~hasIndex('SPEAKER') then if wordpos(ctx['SPEAKER'], e~members) > 0 then do
      if ctx['CASE'] == 'obj' then return 'us'
      return 'we'
    end
    /* v0.60: "milk, water and bread", not "milk and water and bread" */
    out = ''
    nm = words(e~members)
    do k = 1 to nm
      if k > 1 then do
        if k = nm then do
          if e~choice == 1 then out = out 'or'      /* v0.82 */
          else out = out 'and'
        end
        else out = out||','
      end
      out = out self~ent(word(e~members, k), ctx)
    end
    return out~strip
  end
  first = \seen~hasIndex(id)
  seen[id] = 1
  /* v0.73: half of the acorns; two of the acorns */
  if e~ofWhole \== '' then do
    oc = ctx~copy
    oc['CASE'] = 'obj'
    if e~shareWords \== '' then return e~shareWords 'of' self~ent(e~ofWhole, oc)
    /* v0.107: "the first of the apples", each time it is said */
    if self~ordinalIn(e~introAttrs) \== '' then return 'the' self~ordinalIn(e~introAttrs) 'of' self~ent(e~ofWhole, oc)
    if first | e~plural == 1 then return self~w('NUM/'||e~amount) 'of' self~ent(e~ofWhole, oc)
  end
  adjs = ''
  if first then do a over e~introAttrs~subWords
    aw = self~adj(a)
    if aw == 'many' then if e~plural \== 1 then aw = 'much'      /* "much money" (v0.81) */
    adjs = adjs aw
  end
  /* "the north shore" again, when a south shore has been said too: the
     words that told them apart are said every time */
  /* "This is the best ball" of a ball already said: best is the news (v0.84) */
  if \first then if ctx~hasIndex('SAYATTRS') then do a over ctx['SAYATTRS']~subWords
    adjs = adjs self~adj(a)
  end
  if \first then if adjs == '' then if e~introAttrs \== '' then do
    twin = .false
    do other over seen~allIndexes
      if other == id then iterate
      if \rd~ents~hasIndex(other) then iterate
      if rd~ents[other]~concept == e~concept then twin = .true
    end
    if twin then do a over e~introAttrs~subWords
      if wordpos(self~plain(self~adj(a)), 'some more') > 0 then iterate   /* not "the some cakes" (v0.77) */
      adjs = adjs self~adj(a)
    end
  end
  /* v0.107: "the first two pages", not "two first pages" */
  ordw = ''
  if e~plural == 1 then if e~amount \== '' then ordw = self~ordinalIn(e~introAttrs)
  if ordw \== '' then if wordpos(ordw, self~plain(adjs)) > 0 then adjs = delword(adjs, wordpos(ordw, self~plain(adjs)), 1)
  else ordw = ''
  n = (adjs~strip self~noun(e~concept, e~plural))~strip
  if ordw \== '' then n = ordw self~w('NUM/'||e~amount) n
  if e~remaining == 1 then if e~saidLeft \== 1 then n = 'remaining' n
  if first then if e~amount \== '' then if ordw == '' then do
    /* "six cups of flour" (v0.76): of a stuff, not of a person */
    ofStuff = .false
    if e~owner~left(6) == 'KINDS:' then ofStuff = .true
    if e~owner \== '' then if rd~ents~hasIndex(e~owner) then ofStuff = \rd~cs~isa(rd~ents[e~owner]~concept, rd~lex~nameConcept)
    if e~intro == 'def' | e~intro == 'poss' | (e~intro == 'indef' & ofStuff) then n = self~w('NUM/'||e~amount) n
  end
  /* a body part known only as part of someone reads as theirs: his head */
  o = e~owner
  /* "A little nose appeared": whose it was is learnt later, so not said yet */
  if o == '' then if \(first & e~intro == 'indef') then if e~partOf \== '' then if rd~ents~hasIndex(e~partOf) then if rd~cs~isa(rd~ents[e~partOf]~concept, rd~lex~nameConcept) then o = e~partOf
  /* nor whose "two acorns" became (v0.73) */
  if first then if e~intro == 'indef' then if e~amount \== '' then if o \== '' then if rd~ents~hasIndex(o) then if rd~cs~isa(rd~ents[o]~concept, rd~lex~nameConcept) then o = ''
  if o \== '' then if rd~props~hasIndex(o) then return self~an('the' n) 'of' self~gerund(rd~props[o], ctx)     /* "the business of making lists" */
  if o \== '' then do
    if rd~ents~hasIndex(o) then if rd~ents[o]~person \== '' then return word('my your our', wordpos(rd~ents[o]~person, 'writer reader we')) n
    if rd~ents~hasIndex(o) then if rd~ents[o]~unnamed \== '' then return word('his her its their', wordpos(rd~ents[o]~unnamed, 'he she it they')) n      /* v0.81 */
    if ctx~hasIndex('SPEAKER') then if o == ctx['SPEAKER'] then return 'my' n
    if ctx~hasIndex('ADDRESSEE') then if o == ctx['ADDRESSEE'] then return 'your' n
    if ctx~hasIndex('AGENT') then if o == ctx['AGENT'] then do
      if rd~ents~hasIndex(o) then do
        if rd~ents[o]~plural == 1 | rd~ents[o]~members \== '' then return 'their' n      /* "the boys ate their lunch" (v0.113) */
        if rd~ents[o]~name == '' then return word('its his her', 1 + pos(rd~genderOf(o)~left(1), 'mf')) n      /* "a man lost his hat" (v0.117); it was its */
        if rd~genderOf(o) == 'f' then return 'her' n
      end
      return 'his' n
    end
    oc = ctx~copy
    oc['CASE'] = 'subj'
    alive = .true
    if rd~ents~hasIndex(o) then alive = rd~cs~isa(rd~ents[o]~concept, rd~lex~nameConcept)
    if o~left(6) == 'KINDS:' then alive = .false
    if \alive then do
      det = 'the'
      if first then if e~intro == 'indef' then det = 'a'
      oc['CASE'] = 'obj'
      /* "six cups of flour", "some baskets of peaches" (v0.76) */
      if first then if ordw == '' then if e~intro \== 'def' then if e~plural == 1 | e~amount \== '' then return n 'of' self~ent(o, oc)
      return self~an(det n) 'of' self~ent(o, oc)
    end
    return self~ent(o, oc)||"'s" n
  end
  if e~intro == 'bare' then if first then return n
  if e~intro == 'bare' then if \e~plural then return n
  if first then if e~intro == 'other' then return 'another' n
  if first then if e~intro == 'indef' then do
    if e~amount \== '' then return self~w('NUM/'||e~amount) n
    return self~an('a' n)
  end
  return 'the' n

/* v0.107: the ordinal among a thing's words, "first" of `W:first`, or '' */
::method ordinalIn
  expose rd
  use arg attrs
  do a over attrs~subWords
    if a~left(2) \== 'W:' then iterate
    if rd~lex~find(.Array~of(a~substr(3)), 1, 'ord') \== .nil then return a~substr(3)
  end
  return ''

/* "a earthworm" -> "an earthworm": by the next word's first letter */
::method an
  use arg text
  if word(text, 1) \== 'a' then return text
  nx = word(text, 2)~lower
  /* v0.61: a silent h ("an hour") and a vowel said as "you" ("a unit") */
  if wordpos(nx, 'hour hours honest honour honor heir heiress') > 0 then return 'an' subword(text, 2)
  if nx~left(3) == 'uni' | nx~left(3) == 'use' | nx~left(2) == 'eu' | nx~left(3) == 'one' then return text
  if pos(nx~left(1), 'aeiou') > 0 then return 'an' subword(text, 2)
  return text

/* verb text for a form; phrasal concepts come back as verb + word */
::method verb
  use arg c, form
  return self~mark('C', c, self~verbText(c, form))

::method verbText
  use arg c, form
  t = self~w('V/'||c||'/'||form)
  if t \== '' then return t
  ph = self~lex~reverse['PH/'||c]
  if ph == .nil then do
    do f2 over .array~of('base', 'past', 'pres3', 'ing')
      t = self~w('V/'||c||'/'||f2)
      if t \== '' then return t
    end
    /* v0.68: a sense known only by its participle ("seen" is
       see~02133754-v) is said with its parent's form: "Pip saw the dog" */
    par = self~reader~cs~parent(c)
    if par \== '' then do
      t = self~w('V/'||par||'/'||form)
      if t \== '' then return t
    end
    return '[?]'
  end
  parse value ph['LABEL'] with vid '+' word
  v = self~w('V/'||vid||'/'||form)
  /* v0.76: "to put in her vase": a phrase on the verb itself, in a form the
     lexicon lacks, called itself without end */
  if v == '' then if vid \== c then v = self~verbText(vid, form)
  if v == '' then do vf over 'base past ing pres3'~subWords
    v = self~w('V/'||vid||'/'||vf)
    if v \== '' then leave
  end
  if ph['FEATS']['pp'] == 'keep' then return v
  if ph['FEATS']['pp'] == 'none' then return v      /* the same word, another sense (v0.91) */
  return v word

/* the participle in a phrasal verb: "given" of "given up"; the word itself
   is said after it (v0.90). '' when EV is none. */
::method phrasalPart
  use arg ev
  /* v0.108: a verb with a word of its own is said with it: "should have
     left", not "gotten", for "get off" */
  if self~w('V/'||ev||'/base') \== '' then return ''
  ph = self~lex~reverse['PH/'||ev]
  if ph == .nil then return ''
  parse value ph['LABEL'] with vid '+' .
  part = self~lex~label('V/'||vid||'/past/pp')
  if part == '' then if wordpos(self~w('V/'||vid||'/base'), self~lex~ppBase) > 0 then part = self~w('V/'||vid||'/base')
  if part == '' then part = self~w('V/'||vid||'/past')
  return part

/* phrasal "pick up": the word goes after the patient */
::method splitVerb
  use arg c, form
  ph = self~lex~reverse['PH/'||c]
  d = .Directory~new
  d['V'] = self~verb(c, form)
  d['AFTER'] = ''
  d['BEFOREP'] = ''
  if self~w('V/'||c||'/'||form) \== '' then return d
  if ph == .nil then return d
  parse value ph['LABEL'] with vid '+' word
  vw = self~w('V/'||vid||'/'||form)
  if vw == '' then vw = self~verbText(vid, form)      /* "to put down" lost its put (v0.80) */
  d['V'] = self~mark('C', c, vw)
  if ph['FEATS']~hasIndex('pp') then do
    if ph['FEATS']['pp'] == 'patient' then d['BEFOREP'] = word
    return d
  end
  d['AFTER'] = word
  return d

::method pp
  expose rd
  use arg role, v, ctx
  oc = ctx~copy
  oc['CASE'] = 'obj'
  oc['PLACE'] = role == 'at'
  if role == 'like' then return ('like' self~ent(v~substr(v~pos('@') + 1), oc))~strip      /* v0.89 */
  if v~pos('@') > 0 then do
    parse var v rel '@' id
    if rd~ents~hasIndex(id) then if rd~ents[id]~demo == 'there' then return 'there'      /* v0.81 */
    pw = self~w('P/'||role||'/'||rel)
    if pw == '' then do r2 over 'at to path from time before after for with by about'~subWords
      pw = self~w('P/'||r2||'/'||rel)
      if pw \== '' then leave
    end
    /* v0.77: "for recycling", "on learning English": an act, not a thing */
    if self~reader~props~hasIndex(id) then return (pw self~gerund(self~reader~props[id], oc))~strip
    if role == 'instrument' then if pw == 'by' then if rd~ents~hasIndex(id) then return 'by' self~noun(rd~ents[id]~concept, .false)      /* "by bus" (v0.112) */
    if id == 'EVERY:thing' | id~left(6) == 'EVERY:' then if self~noun(id~substr(7), .false) == 'thing' | self~noun(id~substr(7), .false) == 'entity' then if pw == 'at' then return 'everywhere'      /* v0.115 */
    out = (pw self~ent(id, oc))~strip
    if self~plain(out)~strip == 'to home' then out = 'home'      /* "went home" (v0.115) */
    if self~plain(out)~strip == pw 'workplace' then out = pw 'work'      /* "walks to work" (v0.115) */
    return out
  end
  return (self~w('P/'||role||'/') self~ent(v, oc))~strip

/* a whole clause. mode: past (narration) or present (speech) */
/* v0.82: a kind said as one of it: any dog, every red dog, no dog */
::method oneOf
  use arg id
  parse var id '/' ka
  ka = ka~changeStr('+', ' ')
  return wordpos('W:any', ka) + wordpos('W:every', ka) + wordpos('W:no', ka) > 0

::method clause
  expose rd
  use arg p, ctx, mode
  roles = p['ROLES']
  ev = p['EVENT']
  if p~hasIndex('SAIDEVENT') then ev = p['SAIDEVENT']      /* said with the verb of the text; the sense is in the reading (v0.93) */
  c = ctx~copy
  c~remove('ALLOF')
  if p~hasIndex('ALLOF') then c['ALLOF'] = p['ALLOF']      /* v0.85 */
  subjId = ''
  if roles~hasIndex('agent') then subjId = roles['agent']
  if roles~hasIndex('holder') then subjId = roles['holder']
  if subjId == .nil then subjId = ''
  /* so that the verb agrees: "I am", "you are" (v0.79) */
  if rd~ents~hasIndex(subjId) then do
    if rd~ents[subjId]~person == 'writer' then c['SPEAKER'] = subjId
    if rd~ents[subjId]~person == 'reader' then c['ADDRESSEE'] = subjId
  end
  /* "No dog ran" (v0.82): said with the no before the dog */
  if p~hasIndex('NOSUBJ') then do
    q = p~copy
    q~remove('NOSUBJ')
    q['POL'] = '+'
    q['ROLES'] = roles~copy
    who = 'agent'
    if roles~hasIndex('holder') then who = 'holder'
    q['NOWHO'] = 1
    cl = self~clause(q, ctx, mode)~strip
    /* "no person" and "no thing" are nobody and nothing */
    pw = self~plain(cl)~word(1)~lower
    if pw == 'person' | pw == 'anything' | pw == 'thing' then do
      at = cl~caselessPos(pw)
      return cl~left(at - 1)||word('nobody nothing nothing', wordpos(pw, 'person anything thing'))||cl~substr(at + pw~length)
    end
    return 'no' cl
  end
  c['AGENT'] = subjId
  if p~hasIndex('SELFWORD') then c['SELFWORD'] = p['SELFWORD']
  c['CASE'] = 'subj'
  subj = ''
  /* It was Molly: the thing seen was part of her, so say "it" */
  identPart = .false
  if roles~hasIndex('ident') then if rd~ents~hasIndex(subjId) then if rd~ents[subjId]~partOf == roles['ident'] then identPart = .true
  if subjId \== '' then do
    if identPart then subj = 'it'
    else if rd~props~hasIndex(subjId) then subj = self~gerund(rd~props[subjId], c)
    else if mode == 'bare' then subj = self~ent(subjId, c~copy~~put('obj', 'CASE')~~put('', 'AGENT'))      /* "watched me run" (v0.80) */
    else subj = self~ent(subjId, c)
  end
  /* "All cats are black" was said "Every cat are black" (v0.113) */
  if p~hasIndex('ARE') then if subjId~left(6) == 'EVERY:' then subj = 'all' self~noun(subjId~substr(7), .true)
  /* v0.68: a passive with nobody named is said as a passive: "The door
     was opened.", "All twelve acorns are buried!" */
  passiveSay = .false
  if subjId == '' then if p~hasIndex('PASSIVE') then do
    /* v0.69: when the subject was who received or who was told, it is
       said active with nobody named: "Someone gave Tom a book." */
    if roles~hasIndex('recipient') then subj = 'someone'
    else if roles~hasIndex('patient') then if rd~ents~hasIndex(roles['patient']) then do
      passiveSay = .true
      subj = self~ent(roles['patient'], c)
    end
    /* "Calls are forwarded" (v0.79): a kind was left out, and the sentence
       was said as an order, "Forward calls" */
    else if roles['patient']~isA(.String) then if roles['patient']~pos('KINDS:') = 1 then do
      passiveSay = .true
      subj = self~ent(roles['patient'], c)
    end
    else if mode == 'inf' then if roles['patient']~isA(.String) then passiveSay = .true      /* "no customer to be found" (v0.116) */
  end
  /* "What was stolen?" (v0.86) */
  if subjId == '' then if p~hasIndex('PASSIVE') then if p['ASKSROLE'] == 'patient' then passiveSay = .true
  order = p['ACT'] == 'order'
  frag = p~hasIndex('FRAG')
  if order then subj = ''
  if frag then subj = ''
  if mode == 'inf' then subj = ''
  if mode == 'bare' then form = 'base'
  /* v0.83: the words the reading passes over ("still", "well") are said */
  how. = ''
  if p~hasIndex('HOW') then do hw over p['HOW']
    parse upper var hw hs .
    parse var hw . ht
    if hs == 'EARLY' then if p['POL'] \== '-' then hs = 'MID'
    if wordpos(hs, 'PP_COMPANY PP_TIME PP_TIME2 PP_PLACE') > 0 then hs = 'LAST'
    /* a phrase the clause does not have under that name: said at the end */
    if hs~left(3) == 'PP_' then if \p['ROLES']~hasIndex(hs~substr(4)~lower) then hs = 'LAST'
    how.hs = (how.hs ht)~strip
  end
  /* "Kim lives alone" was said "Kim lives" (v0.112) */
  if p~hasIndex('COMPANY') then if p['COMPANY'] \== '' then how.last = (word('alone together', 1 + (p['COMPANY'] == 'all')) how.last)~strip
  /* the verb group */
  isBe = roles~hasIndex('holder')
  if p~hasIndex('ASKSROLE') then if p['ASKSROLE'] == 'holder' then isBe = .true      /* v0.86 */
  vg = ''
  after = ''
  form = 'past'
  if mode == 'present' then do
    form = 'pres3'
    plural = .false
    if rd~ents~hasIndex(subjId) then plural = rd~ents[subjId]~plural
    if subjId~pos('KINDS:') = 1 & \self~oneOf(subjId) then plural = .true
    if p~hasIndex('ARE') then plural = .true      /* "the rest are boys" */
    if p~hasIndex('QPL') then plural = .true      /* "how many dogs are" (v0.86) */
    if isBe then do
      if subjId == c['SPEAKER'] then form = 'pres1'
      if subjId == c['ADDRESSEE'] | plural then form = 'pres2'
    end
    else if subjId == c['SPEAKER'] | subjId == c['ADDRESSEE'] | plural then form = 'base'
    else if self~w('V/'||ev||'/pres3') == '' then if rd~lex~reverse['PH/'||ev] == .nil then form = 'base'
  end
  pre = ''
  if p['MODAL'] \== '' then do
    pre = self~w('MODAL/'||p['MODAL'])
    if p~hasIndex('HAVETO') then if mode \== 'inf' then pre = p['HAVETO'] 'to'      /* v0.111 */
    if p~hasIndex('COULD') then pre = 'could'
    form = 'base'
  end
  if p['ASPECT'] \== '' then do
    pre = self~w('ASPECT/'||p['ASPECT'])
    form = 'base'
  end
  if order then form = 'base'
  if mode == 'bare' then form = 'base'
  if frag | mode == 'inf' then do
    pre = 'to'
    form = 'base'
  end
  if p~hasIndex('ASKS') then if \p~hasIndex('QWORDS') then do
    at = 'pres'
    if p['AUXT'] == 'past' then at = 'past'
    if p['PERF'] == 1 then do
      pre = self~w('AUX/'at'/perf')
      form = 'past'
    end
    else do
      pre = self~w('AUX/'at)
      form = 'base'
    end
  end
  if p['POL'] == '-' then do
    /* "did not feel sad", not "feel not sad" (v0.83) */
    linking = .false
    if isBe then linking = self~w('V/'||ev||'/base') \== 'be' & self~w('V/'||ev||'/base') \== ''
    if (isBe & \linking) | passiveSay then do
      after = word('not never', 1 + (p['NEVER'] == 1))
      if p['MODAL'] \== '' then do      /* "will not be late" (v0.83) */
        pre = pre after
        after = ''
      end
      else if pre == 'to' then do      /* "not to be late" (v0.113) */
        pre = after 'to'
        after = ''
      end
    end
    else do
      if p['NEVER'] == 1 then do     /* "never failed" (v0.79) */
        if pre == '' then pre = 'never'
        else pre = pre 'never'
      end
      else if pre == '' then do
        pre = self~w('AUX/past') 'not'
        /* "I do not agree" (v0.79) */
        if mode == 'present' then if form == 'pres3' then pre = 'does not'
        else pre = 'do not'
      end
      else if pre == 'to' then pre = 'not to'      /* v0.113 */
      else pre = pre 'not'
      if p['NEVER'] \== 1 | p['MODAL'] \== '' then form = 'base'
    end
  end
  sv = self~splitVerb(ev, form)
  vg = sv['V']
  /* "Get off my lawn": to leave, said with the off that is still there (v0.83) */
  kp = self~lex~reverse['PH/'||ev]
  if kp \== .nil then if kp['FEATS']['pp'] == 'keep' then do
    parse value kp['LABEL'] with kv '+' kw
    seenWas = self~seen~copy
    if self~w('V/'||kv||'/'||form) \== '' then do r over roles~allIndexes
      if \roles[r]~isA(.String) then iterate
      if roles[r]~pos('@') = 0 then iterate
      if self~plain(self~pp(r, roles[r], c))~word(1) == kw then vg = self~mark('C', ev, self~w('V/'||kv||'/'||form))
    end
    self~seen = seenWas      /* looked at, not said (v0.108): "for the whole night" had lost its whole */
  end
  if passiveSay then do
    pe = .Directory~new~~put(.true, 'PLURAL')~~put('', 'PERSON')
    if \roles~hasIndex('patient') then pe['PLURAL'] = p~hasIndex('QPL')
    else if rd~ents~hasIndex(roles['patient']) then pe = rd~ents[roles['patient']]
    bf = 'past'
    if pe~plural then bf = 'past/pl'
    if mode == 'present' then do
      bf = 'pres3'
      if pe~plural | pe~person == 'reader' | p~hasIndex('ARE') then bf = 'pres2'
      if pe~person == 'writer' then bf = 'pres1'
    end
    else if pe~person == 'reader' then bf = 'past/pl'
    if pre \== '' then bf = 'base'
    part = self~lex~label('V/'||ev||'/past/pp')
    /* run, put, cut: the participle is the base form */
    if part == '' then if wordpos(self~w('V/'||ev||'/base'), self~lex~ppBase) > 0 then part = self~w('V/'||ev||'/base')
    if part == '' then part = self~phrasalPart(ev)
    if part == '' then part = self~verbText(ev, 'past')
    beC = rd~lex~find(.Array~of('was'), 1, 'verb')['E']['CONCEPT']
    vg = self~w('V/'||beC||'/'bf)
    if p~hasIndex('GOT') then if p['MODAL'] == '' then vg = 'got'      /* v0.99 */
    if after \== '' then do
      vg = vg after
      after = ''
    end
    vg = vg self~mark('C', ev, part)
  end
  /* v0.77: under way: "was baking", "was not baking", "will be baking" */
  if p['PROG'] == 1 then if \passiveSay then do
    pl = subjId~pos('KINDS:') = 1 & \self~oneOf(subjId)
    if rd~ents~hasIndex(subjId) then pl = rd~ents[subjId]~plural == 1
    bf = 'past'
    if pl then bf = 'past/pl'
    if mode == 'present' then do
      bf = 'pres3'
      if pl | subjId == c['ADDRESSEE'] then bf = 'pres2'
      if subjId == c['SPEAKER'] then bf = 'pres1'
    end
    if p['MODAL'] == '' then pre = ''
    if p['MODAL'] \== '' | mode == 'inf' | mode == 'bare' then bf = 'base'
    if mode == 'inf' then pre = 'to'
    beC = rd~lex~find(.Array~of('was'), 1, 'verb')['E']['CONCEPT']
    vg = self~w('V/'||beC||'/'||bf)
    if p['POL'] == '-' then if p['MODAL'] == '' then vg = vg 'not'
    if mode == 'bare' then vg = ''
    vg = (vg self~mark('C', ev, p['INGWORD']))~strip
  end
  /* v0.87: "could have won" was said "could win" */
  if p['HASPERF'] == 1 then if p['MODAL'] \== '' then if mode \== 'inf' then if mode \== 'bare' then do
    first = self~plain(vg)~word(1)
    if first == 'be' then vg = 'have been' vg~subWord(2)
    else if \passiveSay then if p['PROG'] \== 1 then do
      part = self~lex~label('V/'||ev||'/past/pp')
      if part == '' then if wordpos(self~w('V/'||ev||'/base'), self~lex~ppBase) > 0 then part = self~w('V/'||ev||'/base')
      if part == '' then part = self~phrasalPart(ev)
        if part == '' then part = self~splitVerb(ev, 'past')['V']
      vg = 'have' self~mark('C', ev, self~plain(part))
    end
  end
  /* v0.111: "has lived here for ten years" was "lived": it is still so */
  if rd~stillSo(p) then if mode \== 'inf' then if mode \== 'bare' then do
    hw = 'has'
    if subjId == c['SPEAKER'] | subjId == c['ADDRESSEE'] | p~hasIndex('ARE') then hw = 'have'
    if rd~ents~hasIndex(subjId) then if rd~ents[subjId]~plural == 1 | rd~ents[subjId]~person \== '' then hw = 'have'
    if subjId~pos('KINDS:') = 1 & \self~oneOf(subjId) then hw = 'have'
    if p['POL'] == '-' then hw = hw word('not never', 1 + (p['NEVER'] == 1))
    select
      when p['PROG'] == 1 then vg = hw 'been' self~mark('C', ev, p['INGWORD'])
      when passiveSay then vg = hw 'been' vg~subWord(words(vg))
      when isBe & self~w('V/'||ev||'/base') == 'be' | self~plain(vg)~word(1) == 'was' | self~plain(vg)~word(1) == 'is' then vg = hw 'been'
      otherwise do
        part = self~lex~label('V/'||ev||'/past/pp')
        if part == '' then if wordpos(self~w('V/'||ev||'/base'), self~lex~ppBase) > 0 then part = self~w('V/'||ev||'/base')
        if part == '' then part = self~phrasalPart(ev)
        if part == '' then part = self~splitVerb(ev, 'past')['V']
        vg = hw self~mark('C', ev, self~plain(part))
      end
    end
    pre = ''
    after = ''
  end
  /* v0.108: "used to live in London", "never used to smoke" */
  if p~hasIndex('USEDTO') then if mode \== 'inf' then if mode \== 'bare' then do
    bw = self~w('V/'||ev||'/base')
    if bw == '' then bw = self~splitVerb(ev, 'base')['V']
    vg = 'used to' bw
    if p['POL'] == '-' then vg = 'never' vg
    pre = ''
  end
  if p~hasIndex('BEENTO') then do      /* "has never been to Paris" (v0.88) */
    if p['MODAL'] \== '' then vg = 'have been'
    else if mode == 'inf' then nop
    else if p~hasIndex('QPERF') then vg = 'been'
    else do
      neg = ''
      if p['POL'] == '-' then neg = word('not never', 1 + (p['NEVER'] == 1))
      vg = space(p['BEENTO'] neg 'been')
      pre = ''
    end
  end
  if isBe then if \rd~stillSo(p) then if form == 'past' then if subjId~isA(.String) then if subjId~pos('KINDS:') = 1 & \self~oneOf(subjId) then if self~w('V/'||ev||'/past/pl') \== '' then vg = self~w('V/'||ev||'/past/pl')   /* "oranges were" (v0.77) */
  if isBe then if \rd~stillSo(p) then if form == 'past' then if rd~ents~hasIndex(subjId) then if rd~ents[subjId]~plural | rd~ents[subjId]~person == 'reader' then do
    pl = self~w('V/'||ev||'/past/pl')
    if pl \== '' then vg = pl
  end
  if subj \== '' then subj = (how.fore subj)~strip
  if how.early \== '' then do      /* before the not */
    if isBe then if p['MODAL'] \== '' then pre = how.early pre
    else after = how.early after
    else pre = how.early pre
  end
  if how.mid \== '' then do
    if isBe | wordpos(self~plain(vg)~word(1), 'is are am was were') > 0 then do
      if isBe then if p['MODAL'] \== '' then pre = pre how.mid
      else after = (after how.mid)~strip
      else do
        cut = 1
        if self~plain(vg)~word(2) == 'not' then cut = 2
        vg = vg~subWord(1, cut) how.mid vg~subWord(cut + 1)
      end
    end
    else vg = how.mid vg
  end
  if p['EXIST'] == 1 then do
    neg = ''
    if p['POL'] == '-' then neg = 'no'
    pl = rd~ents~hasIndex(subjId)
    if pl then pl = rd~ents[subjId]~plural
    if subjId~pos('KINDS:') = 1 & \self~oneOf(subjId) then pl = .true
    if roles~hasIndex('than') then pl = .true
    if p~hasIndex('QWORDS') then if p['QWORDS']~pos('how many') = 1 then pl = .true
    /* "there were eight people" (v0.77) */
    if \pl then if rd~counts~hasIndex(subjId) then if datatype(rd~counts[subjId], 'N') then pl = rd~counts[subjId] \= 1
    w2 = vg
    if pl then if self~w('V/'||ev||'/past/pl') \== '' then w2 = self~w('V/'||ev||'/past/pl')
    if mode == 'present' then w2 = word('is are', 1 + pl)
    if p['MODAL'] \== '' then w2 = pre 'be'
    w2 = w2 how.mid how.obj
    /* "there is nothing to eat", "there is not enough milk" (v0.112) */
    if neg == 'no' then if self~plain(subj)~strip == 'anything' then out = 'there' w2 'nothing'
    else do
      if wordpos(self~plain(subj)~word(1), 'enough much many') > 0 then neg = 'not'
      out = 'there' w2 neg subj
    end
    else out = 'there' w2 subj
    if roles~hasIndex('than') then out = 'there' w2 neg self~cmpText(p, c, .false)
    if p['LEFT'] == 1 then out = out 'left'
    out = out how.near
    do r over .Array~of('about', 'for', 'to', 'without', 'from', 'at')      /* "a letter for Kim" (v0.90) */
      if roles~hasIndex(r) then if roles[r]~isA(.String) then if \rd~props~hasIndex(roles[r]) then out = out self~pp(r, roles[r], c)
    end
    if roles~hasIndex('purpose') then if rd~props~hasIndex(roles['purpose']) then out = out self~clause(rd~props[roles['purpose']], c, 'inf')~strip      /* v0.112 */
    out = out how.last
    if p['TOTAL'] == 1 then out = out 'in total'
    if p~hasIndex('WHENWORD') then out = out p['WHENWORD']
    if p~hasIndex('AGO') then out = out p['AGO']      /* "two years ago" (v0.80) */
    /* "is there a key", "how many keys are there" (v0.86) */
    if p~hasIndex('EMBED') then out = p['QWORDS'] out      /* "how many keys there were" (v0.87) */
    else if p~hasIndex('QWORDS') then out = p['QWORDS'] out~word(2) 'there' out~subWord(3)
    return space(out)
  end
  /* v0.77: "it took Kim ten days to finish the book" */
  if p['ITTOOK'] == 1 then do
    q = rd~props[roles['content']]
    oc = c~copy
    oc['CASE'] = 'obj'
    out = 'it' vg
    if p['POL'] == '-' then out = 'it' pre vg
    if q['ROLES']~hasIndex('agent') then out = out self~ent(q['ROLES']['agent'], oc)
    out = out self~ent(roles['patient'], oc) self~clause(q, c, 'inf')~strip
    if p~hasIndex('WHENWORD') then out = out p['WHENWORD']
    if p~hasIndex('AGO') then out = out p['AGO']      /* "two years ago" (v0.80) */
    return space(out)
  end
  out = ''
  if p~hasIndex('QPL') then do
    first = self~plain(vg)~word(1)
    if first == 'was' then vg = 'were' vg~subWord(2)
    if first == 'is' then vg = 'are' vg~subWord(2)
  end
  if p~hasIndex('SUBJTO') then if subj \== '' then subj = subj self~pp('to', roles['to'], c)      /* "your trip to Paris" (v0.87) */
  /* v0.86: the question's own order: "could Kim swim", "what did Kim open" */
  if p~hasIndex('QWORDS') then do
    /* "has Kim left": the have of the text, and the form that goes with it */
    if p~hasIndex('QPERF') then do
      pre = space(p['QPERF'] pre~changeStr('did not', 'not'))
      if \isBe then if \passiveSay then if p['PROG'] \== 1 then do
        part = self~lex~label('V/'||ev||'/past/pp')
        if part == '' then if wordpos(self~w('V/'||ev||'/base'), self~lex~ppBase) > 0 then part = self~w('V/'||ev||'/base')
        if part == '' then part = self~phrasalPart(ev)
        if part == '' then part = self~splitVerb(ev, 'past')['V']
        if p~hasIndex('BEENTO') then part = 'been'      /* v0.88 */
        vg = space(how.mid self~mark('C', ev, part))
      end
    end
    if p~hasIndex('DECL') then out = subj pre vg after
    else if p~hasIndex('HOWTO') then out = p['QWORDS'] 'to' self~splitVerb(ev, 'base')['V'] after
    else if p~hasIndex('EMBED') then out = p['QWORDS'] subj pre vg after
    else if (wordpos(p['ASKSROLE'], 'agent holder') > 0 | passiveSay) & subj == '' then out = p['QWORDS'] pre vg after
    else do
      first = self~plain(vg)~word(1)
      pre = pre~strip
      if pre \== '' & wordpos(self~plain(pre)~word(1), 'never still also just') = 0 then out = p['QWORDS'] pre~word(1) subj pre~subWord(2) vg after
      else if wordpos(first, 'is are am was were') > 0 then out = p['QWORDS'] vg~word(1) subj pre vg~subWord(2) after
      else do
        dov = 'did'
        if mode == 'present' then dov = word('do does', 1 + (form == 'pres3'))
        out = p['QWORDS'] dov subj pre how.mid self~splitVerb(ev, 'base')['V'] after
      end
    end
    out = space(out)
  end
  else if p~hasIndex('ASKS') then out = self~w('WH/'||p['ASKS']) pre subj vg
  else out = subj pre vg after
  dirw = ''
  if roles~hasIndex('dir') then do d over roles['dir']~subWords
    t2 = self~w('T/'||d)
    if t2 == '' then t2 = self~w('ADV/'||d)
    dirw = dirw t2
  end
  dirw = dirw~strip
  if p~hasIndex('DIRAND') then if words(dirw) = 2 then dirw = word(dirw, 1) 'and' word(dirw, 2)
  if dirw \== '' then if sv['BEFOREP'] \== '' | \roles~hasIndex('patient') then do
    out = out dirw
    dirw = ''
  end
  out = out sv['BEFOREP']
  /* v0.70: a comparison, "two more acorns than Pip", "twice as many
     acorns as Pip", "eight pounds lighter than Jim" */
  if roles~hasIndex('than') then if \p~hasIndex('MORE') then out = out self~cmpText(p, c, isBe)
  /* copula complements */
  if isBe then out = out how.obj      /* "are only the beginning" */
  if isBe then if \roles~hasIndex('than') | p~hasIndex('MORE') then do
    /* v0.74: a measure, "12 years old", "ten dollars" */
    if roles~hasIndex('amount') then do
      parse value roles['counted'] with 'KINDS:' mk
      out = out roles['amount'] self~noun(mk, roles['amount'] \= 1)
      if roles~hasIndex('measure') then out = out self~adj(roles['measure'])
    end
    else if p~hasIndex('ORDC') then out = out self~noun(roles['kind'], .false) 'number' self~w('NUM/'p['ORDC'])
    else if roles~hasIndex('kind') then do
      adjs = ''
      at = roles['attr']
      if at == .nil then at = ''
      do a over at~subWords
        adjs = adjs self~adj(a)
      end
      /* v0.60: a group or a plural subject takes the plural, with no
         article: "Tom and Mara were friends", not "were a friend". Only
         when the lexicon has the plural; otherwise as before. */
      kpl = ''
      if p~hasIndex('KINDSG') then kpl = ''      /* "they are a big part of it" (v0.81) */
      else if p~hasIndex('KINDPL') then kpl = self~w('N/'||roles['kind']||'/pl')
      else if rd~ents~hasIndex(subjId) then if rd~ents[subjId]~plural == 1 then kpl = self~w('N/'||roles['kind']||'/pl')
      if kpl \== '' then out = out (adjs~strip kpl)~space
      else if p~hasIndex('KINDBARE') then out = out (adjs~strip self~noun(roles['kind'], .false))~space      /* "good food" (v0.84) */
      else if p~hasIndex('ANOTHER') then out = out ('another' adjs~strip self~noun(roles['kind'], .false))~space      /* v0.90 */
      else out = out self~an(('a' adjs~strip self~noun(roles['kind'], .false))~space)
    end
    else if roles['attr'] \== .nil then do
      /* v0.63: the degree before the first adjective ("very happy") */
      if roles~hasIndex('degree') then out = out self~w('I/'roles['degree'])
      if p~hasIndex('MORE') then if \p~hasIndex('ERWORD') then out = out p['MORE']      /* v0.81 */
      if p~hasIndex('ATTROR') then out = out how.deg self~adj(word(roles['attr'], 1)) 'or' self~adj(word(roles['attr'], 2))      /* v0.83 */
      else if p~hasIndex('ISRIGHT') then out = out how.deg self~mark('C', roles['attr'], 'right')      /* "You are right" (v0.84) */
      else if p~hasIndex('ERWORD') then out = out how.deg self~mark('C', roles['attr'], p['ERWORD'])      /* "happier" (v0.88) */
      else out = out how.deg self~adjList(roles['attr'])
      if how.behind \== '' then out = out how.behind      /* "old enough to vote" (v0.111) */
      if p~hasIndex('MORE') then if roles~hasIndex('than') then out = out 'than' self~ent(roles['than'], c)
    end
    if roles~hasIndex('ident') then do
      ic = .Directory~new
      ic['CASE'] = 'obj'
      if p~hasIndex('IDATTRS') then ic['SAYATTRS'] = p['IDATTRS']
      /* it was Molly: the nose was Molly's */
      /* "Kim is the best cook I have met" of a cook already known: "Kim is
         Kim" says nothing (v0.84) */
      idText = ''
      if p~hasIndex('IDNOUN') then do
        idSame = roles['ident'] == roles['holder']
        if \idSame then if rd~ents~hasIndex(roles['ident']) then idSame = rd~ents[roles['ident']]~name \== ''
        if idSame then do
          idText = 'the'
          if p~hasIndex('IDATTRS') then do a over p['IDATTRS']~subWords
            idText = idText self~adj(a)
          end
          idPl = .false
          if rd~ents~hasIndex(roles['ident']) then idPl = rd~ents[roles['ident']]~plural
          idText = self~mark('E', roles['ident'], space(idText self~noun(p['IDNOUN'], idPl)))
        end
      end
      if idText == '' then idText = self~ent(roles['ident'], ic)
      out = out idText
    end
    if roles~hasIndex('content') then do
      cp = rd~props[roles['content']]
      if cp~hasIndex('THATCL') then do
        md2 = 'past'
        if cp['FORM'] \== .nil then if cp['FORM']~left(4) == 'pres' | cp['FORM'] == 'base' then md2 = 'present'
        out = out self~whWord(cp) self~clause(cp, c, md2)~strip
      end
      else if cp~hasIndex('TOING') then out = out 'to' self~ingClause(cp, c)
      else out = out self~clause(cp, c, 'inf')~strip
    end
  end
  skipPat = .false
  if \isBe then if roles~hasIndex('content') then if roles~hasIndex('patient') then do
    if rd~props[roles['content']]['ROLES']['agent'] == roles['patient'] then skipPat = .true
  end
  if passiveSay then skipPat = .true
  if p~hasIndex('GAP') then if p['GAP'] == 'patient' then skipPat = .true      /* "the food that I had" (v0.84) */
  /* "what did Kim give Tom" (v0.86) */
  if \roles~hasIndex('patient') then if p~hasIndex('QWORDS') then if \roles~hasIndex('content') then if roles~hasIndex('recipient') then if roles['recipient']~isA(.String) then out = out self~ent(roles['recipient'], c~copy~~put('obj', 'CASE'))
  if roles~hasIndex('patient') then if \skipPat then do
    oc = c~copy
    oc['CASE'] = 'obj'
    /* "Sal gave Barnaby a shrimp" (v0.37): the one given to, then the thing */
    if roles~hasIndex('recipient') then if \roles~hasIndex('content') then if roles['recipient']~isA(.String) then out = out self~ent(roles['recipient'], oc)
    pv = roles['patient']
    if rd~props~hasIndex(pv) then out = out how.obj self~gerund(rd~props[pv], oc)
    else do
      et = self~ent(pv, oc)
      /* "about three keys", then "the keys": there is no number to be about */
      if wordpos(self~plain(et)~word(1), 'the my your his her its our their') > 0 then if wordpos(how.obj, 'about nearly almost exactly') > 0 then how.obj = ''
      out = out how.obj et
    end
  end
  if \isBe then if roles~hasIndex('content') then if rd~props~hasIndex(roles['content']) then do
    cp = rd~props[roles['content']]
    /* v0.69: "Mara told Tom that the door was open": who was told, then
       the clause in its own tense. It was said "Mara told the door be
       open", the one told dropped. */
    /* also a clause in the past with no "that": "can prove I was at the
       supermarket" (a bare event, "watched Tom open the door", is base) */
    thatCl = cp~hasIndex('THATCL')
    cform = cp['FORM']
    if cform == .nil then cform = ''
    if \thatCl then if (cform == 'past' | cform~left(4) == 'pres') then if cp['ROLES']~hasIndex('agent') | cp['ROLES']~hasIndex('holder') then thatCl = .true
    if thatCl then do
      out = out sv['AFTER']      /* "found out who did it" (v0.88) */
      sv['AFTER'] = ''
      if roles~hasIndex('recipient') then if roles['recipient']~isA(.String) then do
        oc = c~copy
        oc['CASE'] = 'obj'
        out = out self~ent(roles['recipient'], oc)
      end
      md2 = 'past'
      if cform~left(4) == 'pres' | cform == 'base' then md2 = 'present'
      out = out self~whWord(cp) self~clause(cp, c, md2)
    end
    /* v0.79: "a bad experience buying": the -ing word stays one */
    else if cform == 'ing' then do
      cl = self~clause(cp, c, 'bare')~strip
      cev = cp['EVENT']
      if cp~hasIndex('SAIDEVENT') then cev = cp['SAIDEVENT']
      bw = self~verb(cev, 'base')
      at = cl~wordPos(bw)
      if at > 0 then cl = cl~subWord(1, at - 1) self~verb(cev, 'ing') cl~subWord(at + words(bw))
      out = out space(cl)
    end
    else do
      /* "let Tom go", not "allowed Tom go" (v0.112) */
      if self~plain(out)~strip~right(8) == ' allowed' then out = out~changeStr('allowed', 'let')
      out = out self~clause(cp, c, 'bare')
    end
  end
  out = out sv['AFTER'] dirw
  out = out how.res
  if roles~hasIndex('result') then out = out self~w('A/'||roles['result'])
  out = out how.near
  std = 'to at at2 path from source instrument manner about occasion duration for'
  /* v0.87: in the order of the text: "about painting the door at night" */
  seq = ''
  if p~hasIndex('PPORDER') then do r over p['PPORDER']~subWords
    if wordpos(r, std) > 0 then seq = seq r
    /* after, before, under ... */
    else if wordpos(r, 'time time2 company content purpose of') = 0 then if roles~hasIndex(r) then if roles[r]~isA(.String) then if roles[r]~pos('@') > 0 then seq = seq r
  end
  /* "left after eating the cake in the kitchen" */
  timeIn = .false
  if p~hasIndex('PPORDER') then if \p~hasIndex('LATE') then if roles~hasIndex('time') then if roles['time']~isA(.String) then if roles['time']~pos('@') > 0 then do
    k = wordpos('time', p['PPORDER'])
    if k > 0 then if k < words(p['PPORDER']) then do
      nextR = ''
      do m = k + 1 to words(p['PPORDER'])
        if nextR == '' then if wordpos(word(p['PPORDER'], m), seq) > 0 then nextR = word(p['PPORDER'], m)
      end
      if nextR \== '' then do
        timeIn = .true
        k = wordpos(nextR, seq)
        seq = seq~subWord(1, k - 1) 'time' seq~subWord(k)
      end
    end
  end
  do r over std~subWords
    if wordpos(r, seq) = 0 then seq = seq r
  end
  do r over seq~subWords
    if \roles~hasIndex(r) then iterate
    if r == 'to' then if p~hasIndex('SUBJTO') then iterate
    if p~hasIndex('LATE') then if wordpos(r, p['LATE']) > 0 then iterate
    v = roles[r]
    /* "some pieces of candy", and a later sentence says whose pieces they are:
       the candy is in the thing's own words already (v0.88) */
    if r == 'about' then if v~isA(.String) then if roles['patient']~isA(.String) then if rd~ents~hasIndex(roles['patient']) then do
      ow = rd~ents[roles['patient']]~owner
      if ow \== '' then if v == ow | v~substr(v~pos('@') + 1) == ow then iterate
    end
    hs = 'PP_'r~upper
    out = out how.hs
    if r == 'at' then if v~pos('@') = 0 then do
      out = out self~ent(v, c)
      iterate
    end
    /* "likes his way of writing" (v0.81) */
    if v~isA(.String) then if rd~props~hasIndex(v) then do
      if rd~props[v]~hasIndex('PREPWORD') then do      /* "proud of what we did" */
        md2 = 'past'
        vf = rd~props[v]['FORM']
        if vf \== .nil then if vf~left(4) == 'pres' | vf == 'base' then md2 = 'present'
        out = out rd~props[v]['PREPWORD'] rd~props[v]['WH'] self~clause(rd~props[v], c, md2)~strip
        iterate
      end
      out = out self~w('P/'||r||'/') self~gerund(rd~props[v], c)
      iterate
    end
    out = out self~pp(r, v, c)
  end
  /* v0.79: every other phrase of the clause: "until three", a second "for" */
  rest = .Array~new
  do r over roles~allIndexes
    if wordpos(r, 'to at at2 path from source instrument manner about occasion duration for time time2 company content purpose' seq) = 0 then if \p~hasIndex('LATE') then rest~append(r)
    else if wordpos(r, p['LATE']) = 0 then rest~append(r)
  end
  if roles~hasIndex('place') then if roles['place']~isA(.String) then if roles['place']~pos('@') = 0 then out = out self~ent(roles['place'], c)
  do r over rest~sort
    hs = 'PP_'r~upper
    out = out how.hs
    if roles[r]~isA(.String) then if roles[r]~pos('@') > 0 then out = out self~pp(r, roles[r], c)
  end
  /* v0.76: who with, and when, were in the reading and never said */
  if roles~hasIndex('company') then if roles['company']~isA(.String) then if roles['company']~pos('@') = 0 then do
    oc = c~copy
    oc['CASE'] = 'obj'
    out = out 'with' self~ent(roles['company'], oc)
  end
  if p['LEFT'] == 1 then out = out 'left'
  if p['TOTAL'] == 1 then out = out 'in total'
  if p~hasIndex('WHENWORD') then out = out p['WHENWORD']
  if p~hasIndex('AGO') then out = out p['AGO']      /* "two years ago" (v0.80) */
  /* v0.75: a rate, and "each" */
  if roles~hasIndex('per') then out = out 'per' self~noun(roles['per']~substr(7), .false)
  if roles~hasIndex('each') then out = out 'each'
  if roles~hasIndex('purpose') then do
    q = rd~props[roles['purpose']]
    if q['INF'] == 1 then do
      /* all of it: "to do with poverty" lost its poverty (v0.80) */
      if q~hasIndex('TOING') then out = out 'to' self~ingClause(q, c)      /* "look forward to seeing" (v0.81) */
      else out = out self~clause(q, c, 'inf')~strip
    end
    else out = out self~verb(q['EVENT'], 'base')
  end
  if p~hasIndex('LATE') then do r over p['LATE']~subWords      /* v0.82 */
    hs = 'PP_'r~upper
    out = out how.hs
    if roles[r]~isA(.String) then if roles[r]~pos('@') > 0 then out = out self~pp(r, roles[r], c)
    else out = out self~ent(roles[r], c)
  end
  out = out how.last
  t = ''
  if \timeIn then if roles~hasIndex('time') then do
    /* "on Monday", "in the morning" (v0.76): last; it was not said at all */
    if roles['time']~pos('@') > 0 then out = out self~pp('time', roles['time'], c)
    else t = self~ent(roles['time'], c)
  end
  if roles~hasIndex('time2') then t = t self~pp('time', roles['time2'], c)
  t = t~strip
  if t \== '' then do
    if p['ACT'] == 'narrate' then out = t',' out
    else out = t out
  end
  if p~hasIndex('EACH') then out = out~changeStr('themselves', p['EACH'])~changeStr('ourselves', p['EACH'])      /* v0.111 */
  /* "Kim told nobody": did not tell anybody (v0.119); it was "not tell person" */
  if p['POL'] == '-' then if p['ROLES']~hasIndex('patient') then if p['ROLES']['patient']~isA(.String) then if p['ROLES']['patient']~left(4) == 'KIND' then do
    pl = space(self~plain(out))
    if pl~right(7) == ' person' then return pl~left(pl~length - 6)'anybody'
    if pl~pos(' person ') > 0 then return pl~changeStr(' person ', ' anybody ')
  end
  /* v0.111: "a friend of mine": said in the text's words, so without the marks */
  if p~hasIndex('SAYAS') then do
    pl = space(self~plain(out))' '
    if pl~pos(p['SAYAS'][1]' ') > 0 then return pl~changeStr(p['SAYAS'][1]' ', p['SAYAS'][2]' ')~strip
  end
  return space(out)

/* "hearing from you": the whole clause, its verb in -ing (v0.81) */
::method ingClause
  use arg q, c
  cl = self~clause(q, c, 'bare')~strip
  bw = self~verb(q['EVENT'], 'base')
  at = cl~wordPos(bw)
  if at = 0 then return self~gerund(q, c)
  return space(cl~subWord(1, at - 1) self~verb(q['EVENT'], 'ing') cl~subWord(at + words(bw)))

/* "throwing leaves" */
::method gerund
  use arg q, ctx
  out = self~verb(q['EVENT'], 'ing')
  if q['ROLES']~hasIndex('patient') then out = out self~ent(q['ROLES']['patient'], ctx)
  return out

::method say
  expose rd
  use arg p
  act = p['ACT']
  speaker = p['SPEAKER']
  ctx = .Directory~new
  ctx['SPEAKER'] = speaker
  ctx['ADDRESSEE'] = p['ADDRESSEE']
  nc = .Directory~new
  nc['CASE'] = 'subj'
  who = self~ent(speaker, nc)
  sv = 'said'
  if p['SVERB'] \== '' then sv = self~verb(p['SVERB'], 'past')
  if p['SOURCE'] \== '' then sv = sv self~pp('source', p['SOURCE'], nc)
  voc = ''
  if p['VOC'] == 1 then if act \== 'farewell' then voc = self~ent(p['ADDRESSEE'], nc)'! '
  end1 = ','
  if p['EMPH'] == 1 then end1 = '!'
  /* a quote keeps its own tense: "We found them!"; "I did not rob the bank"
     is past though rob is not (v0.79) */
  md = 'present'
  if p['FORM'] == 'past' | p['DID'] == 1 then md = 'past'
  select
    when act == 'sound' then return '"'self~cap(self~w('SOUND/'||p['EVENT']))'!"' who sv'.'
    when act == 'fragment' then do
      t = self~ent(p['ROLES']['content'], ctx)
      if p['HYPO'] == 1 then t = 'maybe' t
      if p['NODET'] == 1 then t = 'no' t
      else if p['POL'] == '-' then t = 'not' t
      mark = '!'
      if p['Q'] == 1 then mark = '?'
      return '"'self~cap(t)||mark'"' who sv'.'
    end
    when act == 'exclaim' then return '"'self~cap(self~w('FORMULA/'||p['EVENT']))'!"' who sv'.'
    when act == 'farewell' then do
      t = self~w('FORMULA/'||p['EVENT'])
      return '"'self~cap(t)',' self~ent(p['ADDRESSEE'], nc)'," 'who sv'.'
    end
    when act == 'ask' then return '"'voc||self~cap(self~clause(p, ctx, md))'?"' who sv'.'
    when act == 'order' then return '"'voc||self~cap(self~clause(p, ctx, 'present'))'!"' who sv'.'
    otherwise return '"'voc||self~cap(self~clause(p, ctx, md))||end1'" 'who sv'.'
  end

/* "that", or the word of a clause left open: "if", "what" (v0.81) */
::method whWord
  use arg cp
  if cp~hasIndex('EMBED') then return ''      /* its clause has the words (v0.87) */
  if cp~hasIndex('WH') then return cp['WH']
  return 'that'

/* "you call Tom" asked is "please call Tom" (v0.81) */
::method askedSay
  use arg cl, p
  cl = cl~strip
  /* the word may be marked as standing for somebody: 1E id 1F word 1D */
  if cl~left(1) == '1E'x then do
    parse var cl . '1F'x w '1D'x rest
    if w~lower == 'you' then cl = rest~strip
  end
  else if cl~word(1)~lower == 'you' then cl = cl~subWord(2)
  if p~hasIndex('LETKNOW') then do
    parse value self~plain(cl) with w1 w2 .
    if w1 == 'tell' then if wordpos(w2, 'me us') > 0 then do
      k = cl~pos('1F'x||w2)
      if k = 0 then cl = 'let' w2 'know' cl~subWord(3)
      else do
        st = cl~lastPos('1E'x, k)
        at = cl~pos('1D'x, k)
        cl = 'let' cl~substr(st, at - st + 1) 'know' cl~substr(at + 1)~strip
      end
    end
  end
  return 'please' cl

::method sentence
  expose seen
  use arg p
  act = p['ACT']
  if act == 'narrate' then do
    ctx = .Directory~new
    md = 'past'
    if p~hasIndex('PRESENT') then md = 'present'
    if p['SUPPOSED'] == 1 then return 'If' self~clause(p, ctx, md)'.'
    if p['SUPPOSED'] == 'asked' then return self~cap(self~askedSay(self~clause(p, ctx, md), p))'.'
    if p['SUPPOSED'] == 'perhaps' then do
      hw = 'Perhaps'
      if p~hasIndex('HEDGE') then hw = self~cap(p['HEDGE'])
      return hw self~clause(p, ctx, md)'.'
    end
    if wordpos(p['SUPPOSED'], 'before until when whenever unless') > 0 then return self~cap(p['SUPPOSED']) self~clause(p, ctx, md)'.'
    if p~hasIndex('GIVEN') | p~hasIndex('LINK') then do
      intro = 'If'
      was = .nil
      heads = p['GIVEN']
      if heads == .nil then do
        intro = self~cap(p['LINK'])
        heads = p['LINKED']
        /* the clause has a line of its own, which introduces what is in it */
        if self~reader~order~index(p['ID']) < self~reader~order~index(heads[1]) then was = seen~copy
      end
      pr = ''
      do g over heads
        if pr \== '' then pr = pr 'and'
        gm = 'past'
        if self~reader~props[g]~hasIndex('PRESENT') then gm = 'present'
        pr = pr self~clause(self~reader~props[g], ctx, gm)
      end
      cl = self~clause(p, ctx, md)~strip
      if p~hasIndex('ASKED') then cl = self~askedSay(cl, p)
      out = intro pr~strip',' cl'.'
      if was \== .nil then seen = was
      return out
    end
    if p['ONLY'] == 1 then return 'Only' self~clause(p, ctx, md)~strip'.'      /* v0.90 */
    return self~cap(self~clause(p, ctx, md))'.'
  end
  if act == 'ask' then if p~hasIndex('QWORDS') then if \p~hasIndex('SPEAKER') then do
    md = 'past'
    if p~hasIndex('PRESENT') then md = 'present'
    cl = self~clause(p, .Directory~new, md)~strip
    if p~hasIndex('STRAND') then if self~plain(cl)~space~word(words(self~plain(cl)~space)) \== p['STRAND'] then cl = cl p['STRAND']
    return self~cap(cl)'?'
  end
  if \p~hasIndex('SPEAKER') then do
    if act == 'ask' then return self~cap(self~clause(p, .Directory~new, 'past'))'?'
    if act == 'sound' then return self~cap(self~w('SOUND/'||p['EVENT']))'!'
    if act == 'exclaim' then return self~cap(self~w('FORMULA/'||p['EVENT']))'!'
    return '[?]'
  end
  return self~say(p)
