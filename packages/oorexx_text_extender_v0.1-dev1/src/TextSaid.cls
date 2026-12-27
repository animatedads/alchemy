/* TextSaid.cls - SAID "the dog chased the cat": search by what is said, not by the words (v0.1-dev1).        */
/* Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 27 Dec 2026.                                             */
/* Boston Crab (oorexx_slam_bostoncrab) reads the texts and the search sentence. A text fits when it tells     */
/* what the sentence tells: the same act or a kind of it, the same roles, each the same name or a kind of the  */
/* same thing, and both said to be so or both said not to be. DB2 Text Extender had nothing like this.         */
/*                                                                                                            */
/* It answers only from sentences Boston Crab reads. One it cannot read is no answer, never a guess: ask       */
/* TextSaid~coverage how much that is, and use the words beside it ("dog" & "chase") to miss nothing.          */
/* What somebody asks, supposes or reports of others is not told, so it does not fit either.                  */

::class TextSaid public subclass TextPart
/* one for the process: the vocabulary is big */
::method reading class guarded
  expose one
  if \var('ONE') then one = self~new
  return one
::method init
  expose folder lex cs known
  folder = value('TEXT_EXTENDER_BOSTON', , 'ENVIRONMENT')
  if folder == '' then folder = .Reader~home
  if folder == '' then raise syntax 93.900 array('no compiled vocabulary (concepts.words) on REXX_PATH; run Boston Crab''s compile.rex, or set TEXT_EXTENDER_BOSTON')
  rd = .Reader~new(folder)
  lex = rd~lex
  cs = rd~cs
  known = .StringTable~new
::method node
  use strict arg text
  return .TextSaidNode~new(self, text)

/* the facts of a text: an array of directories EVENT NOT ROLES (role -> what) LINE; and what was unread */
::method facts
  expose known
  use strict arg text, index
  if \known~hasIndex(text) then do
    if known~items >= 20000 then known = .StringTable~new
    known[text] = self~read(text, index)
  end
  return known[text]
::method read private
  expose folder lex
  use strict arg text, index
  out = .Directory~new
  out['FACTS'] = .Array~new
  out['PLACES'] = .Array~new
  out['UNREAD'] = 0
  words = index~scanner~scan(text)
  names = .StringTable~new
  lines = .Array~new
  from = 1
  sentence = 0
  do w over words
    if w~part then iterate
    if w~sentence \= sentence then do
      if sentence > 0 then lines~append(text~substr(from, w~first - from))
      from = w~first
      sentence = w~sentence
      out['PLACES']~append(w~position)
      start = .true
    end
    else start = .false
    p = out['PLACES']
    p[p~items] = p[p~items]~word(1) (w~position + w~parts - 1)
    /* a name: a capital inside a sentence, or a word nobody knows */
    s = w~surface
    if s~right(2) == "'s" then s = s~left(s~length - 2)
    if s == '' then iterate
    if s~left(1) \== s~left(1)~lower then if \start | \lex~known(s~lower) then names[s~lower] = 1
  end
  if sentence = 0 then return out
  lines~append(text~substr(from))
  out['LINES'] = lines~items
  signal on syntax name broken
  rd = .Reader~new(folder)
  plain = .Array~new
  do l over lines
    plain~append(l~translate(' ', '0A0D09'x)~space)
  end
  rd~readText(plain, names~allIndexes)
  signal off syntax
  out['UNREAD'] = rd~unread~items
  do pid over rd~order
    p = rd~props[pid]
    if p['ACT'] \== 'narrate' then iterate
    if p~hasIndex('SUPPOSED') | p~hasIndex('ASKED') | p~hasIndex('HEDGE') then iterate
    f = .Directory~new
    f['EVENT'] = p['EVENT']
    f['NOT'] = p['POL'] == '-'
    f['LINE'] = 1
    if p~hasIndex('LINE') then f['LINE'] = p['LINE']
    f['ROLES'] = .Directory~new
    do role over p['ROLES']~allIndexes
      v = p['ROLES'][role]
      if \v~isA(.String) then iterate
      f['ROLES'][role] = self~whatIs(rd, role, v)
    end
    out['FACTS']~append(f)
  end
  return out
broken:
  signal off syntax
  out['FACTS'] = .Array~new
  out['UNREAD'] = lines~items
  return out

/* a role's value, free of the reader it came from: array of "NAME n", "IS concept" or "WORD concept"; more
   than one for a group. NAME comes with the thing's concept, so a named dog is a dog too. */
::method whatIs private
  use strict arg rd, role, v
  out = .Array~new
  if role == 'attr' | role == 'kind' then do
    do c over v~subWords
      out~append('WORD' c)
    end
    return out
  end
  if v~left(6) == 'KINDS:' then do
    do c over v~substr(7)~subWords
      out~append('IS' c)
    end
    return out
  end
  if v~pos('@') > 0 then v = v~substr(v~pos('@') + 1)
  if \rd~ents~hasIndex(v) then return out
  ids = v
  if rd~ents[v]~members \== '' then ids = v rd~ents[v]~members
  do id over ids~subWords
    if \rd~ents~hasIndex(id) then iterate
    e = rd~ents[id]
    if e~name \== '' then out~append('NAME' e~name)
    if e~concept \== '' then out~append('IS' e~concept)
  end
  return out

/* does a fact of a text say what a fact of the search says? */
::method fits
  expose cs lex
  use strict arg wanted, told
  if wanted['NOT'] \= told['NOT'] then return .false
  if wanted['EVENT'] \== told['EVENT'] then if \cs~isa(told['EVENT'], wanted['EVENT']) then return .false
  do role over wanted['ROLES']~allIndexes
    want = wanted['ROLES'][role]
    if want~items = 0 then iterate
    if \told['ROLES']~hasIndex(role) then return .false
    if \self~meets(want, told['ROLES'][role]) then return .false
  end
  return .true
::method meets private
  expose cs lex
  use strict arg want, have
  named = .false
  do w over want
    if w~word(1) == 'NAME' then named = .true
  end
  do w over want
    parse var w kind what
    if named & kind \== 'NAME' then iterate      /* "Kim" is Kim, not any person */
    do h over have
      parse var h kind2 what2
      if kind == 'NAME' then do
        if kind2 == 'NAME' & what == what2 then return .true
        iterate
      end
      if kind2 == 'NAME' then iterate
      if what == what2 then return .true
      if cs~isa(what2, what) then return .true
    end
  end
  return .false

/* how many sentences of an index were read: "read all" */
::method coverage
  use strict arg index
  all = 0
  unread = 0
  do t over index~texts
    f = self~facts(t, index)
    if \f~hasIndex('LINES') then iterate
    all = all + f['LINES']
    unread = unread + min(f['UNREAD'], f['LINES'])
  end
  return (all - unread) all

::class TextSaidNode public subclass TextNode
::method init
  expose said text wanted
  use strict arg said, text
  wanted = .nil
::method find
  expose said text wanted
  use strict arg index
  if wanted == .nil then do
    f = said~facts(text~strip('T', '.') || '.', index)
    if f['FACTS']~items = 0 | f['UNREAD'] > 0 then .TextPart~refuse('text extender: Boston Crab cannot read SAID "'text'"')
    wanted = f['FACTS']
  end
  out = .StringTable~new
  do doc over index~documents~allIndexes
    f = said~facts(index~documents[doc]~text, index)
    places = .Array~new
    all = .true
    do w over wanted
      found = .false
      do t over f['FACTS']
        if \said~fits(w, t) then iterate
        found = .true
        place = f['PLACES'][t['LINE']]
        if place \== .nil then if \places~hasItem(place) then places~append(place)
      end
      if \found then do
        all = .false
        leave
      end
    end
    if all then out[doc] = places
  end
  return out

::requires 'TextPart.cls'
::requires 'TextArgument.cls'
::requires 'reader.cls'
