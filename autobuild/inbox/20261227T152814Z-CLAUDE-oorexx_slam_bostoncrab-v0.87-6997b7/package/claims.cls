/* claims.cls - compare two claims Boston Crab has read (v0.65).            */
/* Architecture: Tom Dyer. Code: Claude (Opus 5.5).                         */
/*                                                                          */
/* From Adrian Sutherland's case (17 Dec 2026): "Verified: The tests passed */
/* on macOS" became "The tests passed on macOS and Linux" and Sleeper Hold  */
/* settled, because nothing compared what the two claims say. Read both in  */
/* one reading, and this class compares their propositions by structure,    */
/* not by words: the same event, the same roles, and for each role the      */
/* things it names, a group counted as its members.                         */
/*                                                                          */
/*   d = .BostonClaims~compare(reading, 'P03', 'P04')                       */
/*   d['verdict']  SAME, WIDENED, NARROWED, GENERALISED, QUALIFIED,         */
/*                 CHANGED or OTHER_EVENT                                   */
/*   d['role']     the role that differs ('' for SAME and OTHER_EVENT)      */
/*   d['added']    BostonRefs the new claim adds to that role (WIDENED)     */
/*   d['removed']  BostonRefs it takes away (NARROWED)                      */
/*   d['text']     one line saying it, with names where the entities have   */
/*                 them: "WIDENED at: adds linux"                           */
/*                                                                          */
/*   WIDENED      a role names more things: macOS -> macOS and Linux        */
/*   NARROWED     a role names fewer things                                 */
/*   GENERALISED  a role the old claim had is gone: "passed on macOS" ->    */
/*                "passed" (a claim about everywhere)                       */
/*   QUALIFIED    the new claim adds a role: "passed" -> "passed on macOS"  */
/*   CHANGED      a role names other things, or the polarity differs        */
/*   OTHER_EVENT  the events differ (passed / failed): not one claim        */
/* The first difference found decides, in that order of roles' names. A    */
/* claim's said text is not compared: rewording that reads the same is     */
/* SAME.                                                                    */

::class BostonClaims public
::method module_version class
  return "0.79"
::method module_lastChanged class
  return "2026-12-24"
::method module_version
  return "0.79"
::method module_lastChanged
  return "2026-12-24"

::method compare class
  use strict arg reading, oldId, newId
  t = reading~tree
  props = t['propositions']
  d = .Directory~new
  d['verdict'] = 'OTHER_EVENT'
  d['role'] = ''
  d['added'] = .Array~new
  d['removed'] = .Array~new
  if \props~hasIndex(oldId) | \props~hasIndex(newId) then do
    d['text'] = 'OTHER_EVENT: no proposition' oldId 'or' newId
    return d
  end
  po = props[oldId]
  pn = props[newId]
  if po['event']~string \== pn['event']~string then do
    d['text'] = 'OTHER_EVENT:' po['event']~string '/' pn['event']~string
    return d
  end
  if self~polarity(po) \== self~polarity(pn) then do
    d['verdict'] = 'CHANGED'
    d['role'] = 'polarity'
    d['text'] = 'CHANGED polarity'
    return d
  end
  /* v0.77: "will pass", "was passing", "started to pass" and "If it
     passed." are not "passed"; until v0.76 they compared SAME */
  do k over .array~of('supposed', 'modal', 'aspect', 'underWay')
    a = ''
    b = ''
    if po~hasIndex(k) then a = po[k]~string
    if pn~hasIndex(k) then b = pn[k]~string
    if a == b then iterate
    d['verdict'] = 'CHANGED'
    d['role'] = k
    d['text'] = 'CHANGED' k
    return d
  end
  /* "If the tests passed, the build passed" is not "the build passed" (v0.78) */
  if po~hasIndex('given') \== pn~hasIndex('given') then do
    d['verdict'] = 'CHANGED'
    d['role'] = 'given'
    d['text'] = 'CHANGED given'
    return d
  end
  /* nor is "passed because Kim fixed it" the same as "passed" (v0.79) */
  a = self~linkOf(po)
  b = self~linkOf(pn)
  if a \== b then do
    if a == '' then return self~verdict(d, 'QUALIFIED', 'link', '', '', t)
    if b == '' then return self~verdict(d, 'GENERALISED', 'link', '', '', t)
    return self~verdict(d, 'CHANGED', 'link', '', '', t)
  end
  ro = po['roles']
  rn = pn['roles']
  names = .Array~new
  do k over ro~allIndexes
    names~append(k)
  end
  do k over rn~allIndexes
    if \ro~hasIndex(k) then names~append(k)
  end
  names = names~sort
  do k over names
    if \rn~hasIndex(k) then return self~verdict(d, 'GENERALISED', k, '', '', t)
    if \ro~hasIndex(k) then return self~verdict(d, 'QUALIFIED', k, '', '', t)
    so = self~things(ro[k], t)
    sn = self~things(rn[k], t)
    /* v0.66: "every system", "everywhere" (every thing) */
    uo = self~every(ro[k])
    un = self~every(rn[k])
    if uo \== .nil | un \== .nil then do
      /* "everywhere" is every thing under any relation: "on macOS" ->
         "everywhere" widens though on and at differ */
      anyRel = .false
      if uo \== .nil then if self~isRoot(uo) then anyRel = .true
      if un \== .nil then if self~isRoot(un) then anyRel = .true
      if \anyRel then if self~shape(ro[k]) \== self~shape(rn[k]) then return self~verdict(d, 'CHANGED', k, sn, so, t)
      if uo == .nil then do
        if so == '' then return self~verdict(d, 'CHANGED', k, '', '', t)
        if \self~allAre(so, un, t) then return self~verdict(d, 'CHANGED', k, sn, so, t)
        return self~everyVerdict(d, 'WIDENED', k, un, 'adds')
      end
      if un == .nil then do
        if sn == '' then return self~verdict(d, 'CHANGED', k, '', '', t)
        if \self~allAre(sn, uo, t) then return self~verdict(d, 'CHANGED', k, sn, so, t)
        return self~everyVerdict(d, 'NARROWED', k, uo, 'drops', sn, t)
      end
      if uo~string == un~string then iterate
      if self~isa(uo, un) then return self~everyVerdict(d, 'WIDENED', k, un, 'adds')
      if self~isa(un, uo) then return self~everyVerdict(d, 'NARROWED', k, uo, 'drops')
      return self~everyVerdict(d, 'CHANGED', k, un, 'to')
    end
    if so == sn then iterate
    add = self~minus(sn, so)
    rem = self~minus(so, sn)
    /* only the things differ, the rest of the role is the same */
    if self~shape(ro[k]) \== self~shape(rn[k]) then return self~verdict(d, 'CHANGED', k, add, rem, t)
    if rem~words = 0 then return self~verdict(d, 'WIDENED', k, add, rem, t)
    if add~words = 0 then return self~verdict(d, 'NARROWED', k, add, rem, t)
    return self~verdict(d, 'CHANGED', k, add, rem, t)
  end
  /* v0.78: "passed yesterday" says more than "passed"; "almost passed" and
     "only the tests passed" say something else. All compared SAME. */
  if po~hasIndex('when') then if \pn~hasIndex('when') then return self~verdict(d, 'GENERALISED', 'when', '', '', t)
  if pn~hasIndex('when') then if \po~hasIndex('when') then return self~verdict(d, 'QUALIFIED', 'when', '', '', t)
  do k over .array~of('when', 'only', 'passedOver')
    a = self~plainOf(po, k)
    b = self~plainOf(pn, k)
    if a \== b then return self~verdict(d, 'CHANGED', k, '', '', t)
  end
  /* v0.79: words of a line the reading has not kept. Two claims that lose
     different words have not been shown to say the same. */
  a = self~lostOf(t, po)
  b = self~lostOf(t, pn)
  if a \== b then do
    self~verdict(d, 'CHANGED', 'lost', '', '', t)
    d['text'] = 'CHANGED lost: not read:' space(a b)
    return d
  end
  /* v0.79: "the tests pass" is a claim about now, "passed" about then */
  if self~plainOf(po, 'tense') \== self~plainOf(pn, 'tense') then return self~verdict(d, 'CHANGED', 'tense', '', '', t)
  d['verdict'] = 'SAME'
  d['text'] = 'SAME'
  return d

/* "because P02", '' for none; the clause is compared by its own claim */
::method linkOf class private
  use arg p
  if \p~hasIndex('link') then return ''
  s = p['link']
  do r over p['linked']
    s = s r~id
  end
  return s

/* the words of a proposition's line that its reading lost (v0.79) */
::method lostOf class private
  use arg t, p
  do ld over t['lines']
    if ld['line'] \== p['line'] then iterate
    if \ld~hasIndex('lost') then return ''
    return ld['lost']~makeString('L', ' ')
  end
  return ''

/* a field of a proposition as one string, '' when it has none */
::method plainOf class private
  use arg p, k
  if \p~hasIndex(k) then return ''
  v = p[k]
  if v~isA(.Array) then return v~sort~makeString('L', ' ')
  if v~isA(.Concept) then return v~cid
  return v~string

::method verdict class private
  use arg d, v, k, add, rem, t
  d['verdict'] = v
  d['role'] = k
  ra = .Array~new
  do e over add~subWords
    ra~append(.BostonRef~new('entity', e, ''))
  end
  rr = .Array~new
  do e over rem~subWords
    rr~append(.BostonRef~new('entity', e, ''))
  end
  d['added'] = ra
  d['removed'] = rr
  tx = v k':'
  if add \== '' then tx = tx 'adds' self~labels(add, t)
  if rem \== '' then tx = tx 'drops' self~labels(rem, t)
  d['text'] = tx~strip
  return d

/* the kind a role says "every" of, or .nil: {to: {every: system}} */
::method every class private
  use arg v
  if v~isA(.Directory) then do
    if v~hasIndex('every') then return v['every']
    do k over v~allIndexes
      x = self~every(v[k])
      if x \== .nil then return x
    end
  end
  return .nil

::method isa class private
  use arg a, b
  if a~store == .nil then return .false
  return a~store~isa(a~cid, b~cid)

::method isRoot class private
  use arg c
  if c~store == .nil then return .false
  return c~store~parent(c~cid) == ''

/* are all these entities of that kind? */
::method allAre class private
  use arg ids, kind, t
  ents = t['entities']
  do e over ids~subWords
    if \ents~hasIndex(e) then return .false
    if \ents[e]~hasIndex('concept') then return .false
    c = ents[e]['concept']
    if \c~isA(.Concept) then return .false
    if \self~isa(c, kind) then return .false
  end
  return .true

::method everyVerdict class private
  use arg d, v, k, kind, how, ids = '', t = .nil
  d['verdict'] = v
  d['role'] = k
  d['added'] = .Array~new
  d['removed'] = .Array~new
  d['every'] = kind
  w = kind~word
  if w == '' | w == .nil then w = kind~string
  w = 'every' w
  if self~isRoot(kind) then w = 'everywhere'
  if how == 'drops' then do
    d['text'] = v k': drops' w
    if ids \== '' then d['text'] = d['text'] 'for' self~labels(ids, t)
  end
  else if how == 'to' then d['text'] = v k':' w
  else d['text'] = v k': adds' w
  return d

::method polarity class private
  use arg p
  /* reading.cls writes polarity "not" for a negated proposition only */
  if p~hasIndex('polarity') then return p['polarity']~string
  return '+'

/* the entities a role value names, sorted, each once; a group counts as
   its members (a group of groups as theirs) */
::method things class private
  use arg v, t
  out = .Array~new
  self~collect(v, t, out, 0)
  out = out~sort
  s = ''
  do e over out
    if wordpos(e, s) = 0 then s = s e
  end
  return s~strip

::method collect class private
  use arg v, t, out, depth
  if depth > 8 then return
  if v~isA(.BostonRef) then do
    if v~kind \== 'entity' then return
    ents = t['entities']
    if ents~hasIndex(v~id) then if ents[v~id]~hasIndex('members') then do
      do m over ents[v~id]['members']
        self~collect(m, t, out, depth + 1)
      end
      return
    end
    out~append(v~id)
    return
  end
  if v~isA(.Array) then do
    do x over v
      self~collect(x, t, out, depth + 1)
    end
    return
  end
  if v~isA(.Directory) then do k over v~allIndexes~sort
    self~collect(v[k], t, out, depth + 1)
  end

/* a role value with its entities left out: "at" with via rel-on */
::method shape class private
  use arg v
  if v~isA(.BostonRef) then do
    if v~kind == 'entity' then return '@'
    return v~kind':'v~id
  end
  if v~isA(.Array) then return '@'
  if v~isA(.Directory) then do
    /* v0.66: "every system" stands where a thing would */
    if v~hasIndex('every') then return '@'
    s = '{'
    do k over v~allIndexes~sort
      s = s k'='self~shape(v[k])
    end
    return s'}'
  end
  return v~string

::method minus class private
  use arg a, b
  s = ''
  do w over a~subWords
    if wordpos(w, b) = 0 then s = s w
  end
  return s~strip

::method labels class private
  use arg ids, t
  s = ''
  ents = t['entities']
  do e over ids~subWords
    lb = e
    if ents~hasIndex(e) then do
      if ents[e]~hasIndex('name') then lb = ents[e]['name']
      else if ents[e]~hasIndex('concept') then lb = ents[e]['concept']~string
    end
    s = s lb
  end
  return s~strip

::requires 'reading.cls'
