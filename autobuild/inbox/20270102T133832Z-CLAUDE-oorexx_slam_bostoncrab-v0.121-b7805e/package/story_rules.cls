/* story_rules.cls - rules over a whole story, run once it has been read.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.5), 4 December 2026 (v0.31).
 * The rules come from Meta AI's story "Barnaby and the Three Tide Keys, v2",
 * which hides five faults in sentences Boston Crab reads; Meta AI named the
 * rules it needs: holds persist across sentences, need against used, only is
 * exclusive, an action takes time, and when.
 *
 * Each rule reads the propositions in story order and adds findings of type
 * RULE to the reader's findings: RULE (HOLDS, NEED, ONLY, TIME), VERDICT
 * (conflict or consistent), PROP (the proposition found at fault) and WHY,
 * an array of words and proposition ids that read_story.rex says in English.
 * Open world, as everywhere in Boston Crab: a rule fires only on what the
 * story says, never on what it leaves out.
 * ACCESS (v0.32) came from a frontier LLM's review of v2, whose suggested
 * fix had Barnaby reach into the clock before opening the lighthouse door.
 * WHEN reads what reader.cls makes of "for Tuesday when Barnaby was hungry":
 * the claim "Barnaby was hungry" with the time Tuesday.
 */
::class StoryRules public

::method module_version class
  return "0.119"
::method module_lastChanged class
  return "2027-01-02"
::method module_version
  return "0.119"
::method module_lastChanged
  return "2027-01-02"

::method init
  expose rd list counts
  use arg rd
  /* the narrated propositions, in story order */
  list = .Array~new
  do pid over rd~order
    /* v0.76: "If Kim ate two acorns." is supposed, not told */
    if rd~props[pid]~hasIndex('SUPPOSED') then iterate
    if rd~props[pid]~hasIndex('GIVEN') then iterate   /* nor "If X, Kim ate them" (v0.78) */
    if rd~props[pid]['ACT'] == 'narrate' then list~append(pid)
  end
  counts = rd~counts
  if counts == .nil then counts = .StringTable~new

::method check
  self~holdings
  self~needs
  self~onlyRule
  self~timeTaken
  self~whenRule
  self~accessRule
  self~neverRule

/* ---------------------------------------------------------------- */
/* holds persist across sentences: "Barnaby had three keys", then    */
/* "took the driftwood key from the clock" adds one, "put it in the  */
/* clock" takes one away, and the next "had N keys" must agree.      */
/* ---------------------------------------------------------------- */
::method holdings
  expose rd list counts
  haveC = self~verbConcept('had')
  led = .StringTable~new
  /* who is known to have, or not to have, each thing: holder|thing -> + or - */
  status = .StringTable~new
  /* things said for the first time in the sentence at hand (v0.74) */
  seen = .StringTable~new
  do pid over list
    p = rd~props[pid]
    /* "about ten", "almost ten": not a number to count by (v0.78) */
    rough = .false
    if rd~props[pid]~hasIndex('PASSED') then do w over rd~props[pid]['PASSED']
      if wordpos(w, 'about nearly almost') > 0 then rough = .true
    end
    r = p['ROLES']
    fresh = .StringTable~new
    do rk over r~allIndexes
      if \r[rk]~isA(.String) then iterate
      do rw over r[rk]~subWords
        if \seen~hasIndex(rw) then fresh[rw] = 1
        seen[rw] = 1
      end
    end
    /* a sentence partly unread that names the kind being counted may have
       changed the count: the count is then unsure, not in conflict (v0.34) */
    if p['NOTE'] \== '' then do hK over led~allIndexes
      parse var hK . '|' kC '|' .
      if self~noteNames(p['NOTE'], kC) then led[hK]['MAYBE']~append(pid)
    end
    /* "will eat", "can eat", "must eat" two acorns (v0.76): not done */
    if p['MODAL'] \== '' then iterate
    ag = self~ent(r['agent'])
    pa0 = self~ent(r['patient'])
    if ag == '' then iterate
    if pa0 == '' then iterate
    self~priceMoves(p, pid, ag, pa0, led)
    /* v0.75: shared out ("two acorns each", "each dog"), or again and again
       ("a day", "every day"): the number said is not the whole change, so
       the counts of all concerned are unsure from here */
    if self~manyTimes(r, pa0) | p['PROG'] == 1 | rough then do
      who = ag self~ent(r['recipient']) self~placeEnt(r['to'])
      do w over who~subWords
        if rd~ents~hasIndex(w) then if rd~ents[w]~members \== '' then who = who rd~ents[w]~members
      end
      do hK over led~allIndexes
        parse var hK kWho '|' .
        if wordpos(kWho, who) > 0 then if self~touch(pa0, hK, led) > 0 then led[hK]['MAYBE']~append(pid)
      end
      iterate
    end
    /* "took the key and the jar", "had 12 keys and 3 jars" (v0.55): each
       thing of a group is counted as if the sentence named it alone */
    pas = .Array~of(pa0)
    if rd~ents~hasIndex(pa0) then if rd~ents[pa0]~members \== '' then pas = rd~ents[pa0]~members~subWords
    do pa over pas
    /* "Sal gave Barnaby two shrimp" (v0.37): the one given to gains, the
       giver loses, by the number given */
    gv = self~ent(r['recipient'])
    /* "gave two acorns to Pip" (v0.73): the same, when "to" is a person */
    if gv == '' then if rd~inClass(p['EVENT'], '*ditrans') then do
      gv = self~placeEnt(r['to'])
      if gv \== '' then if \self~isA(rd~ents[gv]~concept, rd~lex~nameConcept) then gv = ''
    end
    if gv \== '' then if p['POL'] == '+' then if rd~inClass(p['EVENT'], '*ditrans') then do
      pc = rd~ents[pa]~concept
      status[gv'|'pa] = '+'
      status[ag'|'pa] = '-'
      gAmt = self~amountOf(pa, ag, led)
      do hK over led~allIndexes
        parse var hK kWho '|' kC '|' .
        tv = self~touch(pa, hK, led)
        if gAmt == '' | tv = 2 then do
          /* some were given, the story does not say how many */
          if tv > 0 then if kWho == gv | kWho == ag then led[hK]['MAYBE']~append(pid)
          iterate
        end
        if tv = 0 then iterate
        if kWho == gv then led[hK]['DELTA'] = led[hK]['DELTA'] + gAmt
        else if kWho == ag then led[hK]['DELTA'] = led[hK]['DELTA'] - gAmt
        else iterate
        led[hK]['CHANGES']~append(pid)
      end
      iterate
    end
    if self~isA(p['EVENT'], haveC) then do
      status[ag'|'pa] = p['POL']
      if p['POL'] \== '+' then iterate
      if \counts~hasIndex(pa) then iterate
      hN = counts[pa]
      hC = rd~ents[pa]~concept
      hK = ag'|'hC'|'self~kindKey(pa)
      /* v0.77: "Initially he had 43 apples", "Last week Fred had ...": of an
         earlier time, so not compared with what was said before it */
      earlier = .false
      if p~hasIndex('WHENWORD') then if wordpos(p['WHENWORD']~word(1), 'initially yesterday last') > 0 then earlier = .true
      if rough then earlier = .true     /* "had about ten": nothing to compare exactly */
      if \earlier then if led~hasIndex(hK) then do
        l = led[hK]
        want = l['N'] + l['DELTA']
        why = .Array~new
        why~append('the text says' hN';' 'counting from')
        why~append(l['SINCE'])
        why~append('('l['N']')')
        do ch over l['CHANGES']
          why~append('and')
          why~append(ch)
        end
        if want \= hN then do
          why~append('the story has' want', not' hN)
          /* an unread sentence between the two that names the kind */
          ua = self~unreadBetween(l['SINCE'], pid, hC)
          /* "Now she has 210 cards left." (v0.76): the text says itself
             that something changed, and not what */
          said = ''
          if p~hasIndex('TEXT') then said = p['TEXT']~lower
          nowLeft = ''
          if wordpos('now', said) > 0 then nowLeft = 'now'
          /* at the end: "left" in "his left claw" is a side */
          else if said~translate(' ', '.!')~strip~right(5) == ' left' then nowLeft = 'left'
          if nowLeft \== '' then why~append('- the text says "'nowLeft'": something changed that it does not tell')
          if l['MAYBE']~items > 0 | ua~items > 0 then do
            /* something in between may have changed it: say so, and what */
            why~append('- but this may have changed it:')
            do mb over l['MAYBE']
              why~append(mb)
              if rd~props[mb]['NOTE'] \== '' then why~append('['rd~props[mb]['NOTE']']')
            end
            do ut over ua
              why~append('(unread)' ut)
            end
            self~finding('HOLDS', 'unsure', pid, why)
          end
          else if nowLeft \== '' then self~finding('HOLDS', 'unsure', pid, why)
          else do
            if l['CHANGES']~items = 0 then why~append('(no sentence in between changes how many)')
            self~finding('HOLDS', 'conflict', pid, why)
          end
        end
        else if l['DELTA'] \= 0 then do
          why~append('the story has' want 'too')
          self~finding('HOLDS', 'consistent', pid, why)
        end
      end
      l = .Directory~new
      l['N'] = hN
      l['DELTA'] = 0
      l['SINCE'] = pid
      l['CHANGES'] = .Array~new
      l['MAYBE'] = .Array~new
      led[hK] = l
      iterate
    end
    if p['POL'] \== '+' then iterate
    d = self~holdDelta(p['EVENT'], r)
    if d = 0 then iterate
    was = status[ag'|'pa]
    if d < 0 then if self~ownPlace(r, ag) then do
      status[ag'|'pa] = '+'
      iterate
    end
    if d > 0 then status[ag'|'pa] = '+'
    else status[ag'|'pa] = '-'
    /* a gain counts only when the thing is known not to have been his:
       "took the iron key" may be from his own claw. A loss counts unless
       it is known he did not have it. Putting a thing in his own hand or
       claw keeps it. */
    /* a gain of a thing not known to have been away: it may or may not add */
    /* v0.74: "bought three pizzas", "earned twelve dollars": new things,
       a number of them, are added */
    if \rd~ents~hasIndex(pa) then iterate      /* "Olive sells bread. People buy it.": a kind has no number (v0.119); it stopped the reading */
    newCount = fresh~hasIndex(pa0) & counts~hasIndex(pa) & wordpos(rd~ents[pa]~intro, 'def poss') = 0
    if d > 0 then if was \== '-' then if \newCount then do
      pc = rd~ents[pa]~concept
      do hK over led~allIndexes
        parse var hK kAg '|' .
        if kAg == ag then if self~touch(pa, hK, led) > 0 then led[hK]['MAYBE']~append(pid)
      end
      iterate
    end
    if d < 0 then if was == '-' then iterate
    amt = self~amountOf(pa, ag, led)
    pc = rd~ents[pa]~concept
    do hK over led~allIndexes
      parse var hK kAg '|' .
      if kAg \== ag then iterate
      tv = self~touch(pa, hK, led)
      if tv = 0 then iterate
      if amt == '' | tv = 2 then do
        led[hK]['MAYBE']~append(pid)
        iterate
      end
      led[hK]['DELTA'] = led[hK]['DELTA'] + d * amt
      led[hK]['CHANGES']~append(pid)
    end
    end
  end

/* v0.75: is the number of the patient said once for many? "each" over the
   patient itself is a price of each, and leaves its number whole. */
::method manyTimes
  use arg r, pa
  if r~hasIndex('per') then return .true
  if r~hasIndex('each') then if r['each'] \== pa then return .true
  do k over .array~of('agent', 'recipient', 'to', 'time', 'time2')
    if r~hasIndex(k) then if r[k]~isA(.String) then if r[k]~pos('EVERY:') > 0 then return .true
  end
  return .false

/* v0.75: "bought a pizza for five dollars": the money goes the other way.
   "for two dollars each" is times the number bought. A price that cannot
   be worked out leaves the count of money unsure. */
::method priceMoves
  expose rd
  use arg p, pid, ag, pa, led
  if p['POL'] \== '+' then return
  r = p['ROLES']
  if \r~hasIndex('for') then return
  if \r['for']~isA(.String) then return
  parse value r['for'] with . '@' money
  if \rd~ents~hasIndex(money) then return
  mc = rd~ents[money]~concept
  if \rd~inClass(mc, '*money') then return
  seller = ''
  buyer = ''
  if self~isA(p['EVENT'], self~verbConcept('bought')) then buyer = ag
  else if self~isA(p['EVENT'], self~verbConcept('sold')) then do
    seller = ag
    buyer = self~ent(r['recipient'])
    if buyer == '' then buyer = self~placeEnt(r['to'])
  end
  else return
  amt = self~amountOf(money, ag, led)
  if r~hasIndex('each') then do
    n = ''
    if r['each'] == pa then n = self~amountOf(pa, ag, led)
    if amt \== '' & n \== '' then amt = amt * n
    else amt = ''
  end
  if self~manyTimes(r, pa) then amt = ''
  do hK over led~allIndexes
    parse var hK who '|' .
    if who \== seller & who \== buyer then iterate
    if self~touch(money, hK, led) = 0 then iterate
    if amt == '' then led[hK]['MAYBE']~append(pid)
    else do
      if who == buyer then led[hK]['DELTA'] = led[hK]['DELTA'] - amt
      else led[hK]['DELTA'] = led[hK]['DELTA'] + amt
      led[hK]['CHANGES']~append(pid)
    end
  end
  return

/* how many a thing is (v0.73): the number given with it; one for a single
   thing; a share of its whole; for "the remaining acorns" with no number,
   what the holder has by the count so far. '' when the story does not say. */
::method amountOf
  expose rd counts
  use arg aoId, aoWho, aoLed
  if counts~hasIndex(aoId) then return counts[aoId]
  aoE = rd~ents[aoId]
  if aoE~share \== '' then do
    aoAll = self~amountOf(aoE~ofWhole, aoWho, aoLed)
    if aoAll == '' then return ''
    aoN = aoAll * aoE~share~word(1) / aoE~share~word(2)
    /* a third of ten acorns: the story's numbers do not settle it */
    if \datatype(aoN, 'W') then return ''
    return aoN % 1
  end
  if aoE~remaining == 1 then do
    aoK = aoWho'|'aoE~concept'|'self~kindKey(aoId)
    if \aoLed~hasIndex(aoK) then return ''
    if aoLed[aoK]['MAYBE']~items > 0 then return ''
    return aoLed[aoK]['N'] + aoLed[aoK]['DELTA']
  end
  if aoE~plural == 1 then return ''
  return 1

/* v0.76: what tells one count of a kind from another: the words that
   describe the things, and what they are of. Seventeen sweet cookies are not
   26 salty ones; bottles of regular soda are not bottles of diet soda. A
   person who owns them ("his cookies") is not part of the kind. */
::method kindKey
  expose rd
  use arg kkId
  if \rd~ents~hasIndex(kkId) then return ''
  kkE = rd~ents[kkId]
  kkOut = ''
  kkSet = .Array~new
  do kkA over kkE~attrs~subWords
    kkSet~append(kkA)
  end
  do kkA over kkSet~sort
    kkOut = kkOut kkA
  end
  if kkE~owner \== '' then if rd~ents~hasIndex(kkE~owner) then do
    kkO = rd~ents[kkE~owner]
    if kkO~name == '' then if \self~isA(kkO~concept, rd~lex~nameConcept) then kkOut = kkOut 'of:'kkO~concept self~kindKey(kkE~owner)
  end
  if kkE~owner~left(6) == 'KINDS:' then kkOut = kkOut 'of:'kkE~owner~substr(7)~word(1)
  return kkOut~space

/* does a change in the thing pa change the count hK (holder|kind|key)?
   1 yes; 0 no: another kind, or other things of that kind counted on their
   own; 2 perhaps ("ate three cookies" when the sweet ones were counted) */
::method touch
  expose rd
  use arg tcPa, tcKey, tcLed
  parse var tcKey tcWho '|' tcC '|' tcK
  tcMine = rd~ents[tcPa]~concept
  if \self~isA(tcMine, tcC) then return 0
  if tcK == '' then return 1
  tcP = self~kindKey(tcPa)
  if tcP == tcK then return 1
  tcAll = 1
  do tcW over tcK~subWords
    if wordpos(tcW, tcP) = 0 then tcAll = 0
  end
  if tcAll then return 1
  if tcP \== '' then if tcLed~hasIndex(tcWho'|'tcC'|'tcP) then return 0
  return 2

/* the unread sentences between two propositions that name the kind */
::method unreadBetween
  expose rd
  use arg ubFrom, ubTo, ubKind
  ubOut = .Array~new
  ubA = rd~order~index(ubFrom)
  ubB = rd~order~index(ubTo)
  if ubA == .nil then return ubOut
  if ubB == .nil then return ubOut
  do ubD over rd~unreadAt
    if ubD['POS'] < ubA then iterate
    if ubD['POS'] >= ubB then iterate
    /* "sentence   [unread words: X]": only X was not read */
    ubText = ubD['TEXT']
    if ubText~pos('[') > 0 then parse var ubText . '[' . ':' ubText ']' .
    if self~noteNames(ubText, ubKind) then ubOut~append(ubD['TEXT'])
  end
  return ubOut

/* does a note of unread words name a thing of the kind (a key)? */
::method noteNames
  expose rd
  use arg nnNote, nnKind
  do nnW over nnNote~subWords
    nnC = rd~lex~find(.array~of(nnW), 1, 'noun')
    if nnC == .nil then iterate
    if self~isA(nnC['E']['CONCEPT'], nnKind) then return .true
  end
  return .false

/* is the place the act puts the thing in the agent's own (her hand)? */
::method ownPlace
  expose rd
  use arg opRoles, opWho
  do opRole over .array~of('to', 'at')
    opE = self~placeEnt(opRoles[opRole])
    if opE == '' then iterate
    if rd~ents[opE]~owner == opWho then return .true
  end
  return .false

/* +1 if the event gives the agent the patient, -1 if it takes it away,
   by the event's own rule in rules.src. "left the driftwood key in the
   clock" (v0.33): leaving a thing somewhere puts it down, though "left
   the lighthouse" is leaving a place; the place it is left in decides. */
::method holdDelta
  expose rd
  use arg ev, hdRoles
  rule = rd~ruleFor(ev)
  if rule \== .nil then do
    /* v0.103: bought for another: the agent's count does not change */
    if rule~effects~pos('patient.holder<-recipient/agent') > 0 then do
      if hdRoles~isA(.MapCollection) then if hdRoles~hasIndex('recipient') then return 0
      return 1
    end
    if rule~effects~pos('patient.holder<-agent') > 0 then return 1
    if rule~effects~pos('patient.holder<-none') > 0 then return -1
  end
  if hdRoles~isA(.MapCollection) then if self~isA(ev, self~verbConcept('left')) then do
    if self~ent(hdRoles['patient']) == '' then return 0
    if self~placeEnt(hdRoles['at']) \== '' then return -1
    if self~placeEnt(hdRoles['to']) \== '' then return -1
  end
  return 0

/* ---------------------------------------------------------------- */
/* need against used: "needed three keys to wind the tide clock",    */
/* then "wound the clock with two keys". Sentences in a row about    */
/* one act ("with two keys", "with the iron key", "with the          */
/* driftwood key") count as one act.                                 */
/* ---------------------------------------------------------------- */
::method needs
  expose rd list counts
  needC = self~verbConcept('needed')
  wants = .Array~new
  do pid over list
    p = rd~props[pid]
    if \self~isA(p['EVENT'], needC) then iterate
    if p['POL'] \== '+' then iterate
    pa = self~ent(p['ROLES']['patient'])
    if pa == '' then iterate
    if \counts~hasIndex(pa) then iterate
    pur = p['ROLES']['purpose']
    if pur == .nil then iterate
    if \rd~props~hasIndex(pur) then iterate
    pp = rd~props[pur]
    w = .Directory~new
    w['EVENT'] = pp['EVENT']
    w['TARGET'] = self~ent(pp['ROLES']['patient'])
    w['CONCEPT'] = rd~ents[pa]~concept
    w['N'] = counts[pa]
    w['PID'] = pid
    wants~append(w)
  end
  if wants~items = 0 then return
  /* list is walked by position: a run of sentences about one act is read
     as one act, so the walk looks ahead */
  j = 1
  do while j <= list~items
    p = rd~props[list[j]]
    hit = .nil
    do w over wants
      if p['EVENT'] \== w['EVENT'] then iterate
      if self~ent(p['ROLES']['patient']) \== w['TARGET'] then iterate
      if self~ent(p['ROLES']['instrument']) == '' then iterate
      hit = w
      leave
    end
    if hit == .nil then do
      j = j + 1
      iterate
    end
    ag = self~ent(p['ROLES']['agent'])
    used = 0
    singles = .Set~new
    first = list[j]
    k = j
    do while k <= list~items
      q = rd~props[list[k]]
      if q['EVENT'] \== hit['EVENT'] then leave
      if self~ent(q['ROLES']['patient']) \== hit['TARGET'] then leave
      if self~ent(q['ROLES']['agent']) \== ag then leave
      ins = self~ent(q['ROLES']['instrument'])
      if ins \== '' then do
        /* a listed group ("with the brass key, the iron key, and the
           driftwood key"): each member of the kind counts (v0.37) */
        insMem = rd~ents[ins]~members
        if insMem \== '' then do
          do im over insMem~subWords
            if self~isA(rd~ents[im]~concept, hit['CONCEPT']) then singles~put(im)
          end
        end
        else if self~isA(rd~ents[ins]~concept, hit['CONCEPT']) then do
          if counts~hasIndex(ins) then used = max(used, counts[ins])
          else singles~put(ins)
        end
      end
      k = k + 1
    end
    used = max(used, singles~items)
    if used < hit['N'] then do
      why = .Array~new
      why~append('but')
      why~append(hit['PID'])
      why~append('('hit['N']'), and this was done with' used)
      self~finding('NEED', 'conflict', first, why)
    end
    j = k
  end

/* ---------------------------------------------------------------- */
/* only is exclusive: "Only the brass key opened the lighthouse      */
/* door". Opening it later with another thing, or with nothing said  */
/* while the opener is known not to have the brass key, conflicts.   */
/* ---------------------------------------------------------------- */
::method onlyRule
  expose rd list
  haveC = self~verbConcept('had')
  onlys = .Array~new
  /* who is known to have, or not to have, each thing: holder|thing -> + or - */
  status = .StringTable~new
  do pid over list
    p = rd~props[pid]
    r = p['ROLES']
    ag = self~ent(r['agent'])
    pa = self~ent(r['patient'])
    /* the rule itself */
    if p['ONLY'] == 1 then if p['POL'] == '+' then if ag \== '' then if pa \== '' then do
      o = .Directory~new
      o['EVENT'] = p['EVENT']
      o['TARGET'] = pa
      o['MEANS'] = ag
      o['PID'] = pid
      onlys~append(o)
      iterate
    end
    /* what is held: each thing of a group too (v0.56) */
    if ag \== '' then if pa \== '' then do m over self~items(pa)
      if self~isA(p['EVENT'], haveC) then status[ag'|'m] = p['POL']
      else if p['POL'] == '+' then do
        d = self~holdDelta(p['EVENT'], r)
        if d > 0 then status[ag'|'m] = '+'
        if d < 0 then status[ag'|'m] = '-'
      end
    end
    /* an act the rule covers */
    if p['POL'] \== '+' then iterate
    do o over onlys
      if \self~isA(p['EVENT'], o['EVENT']) then iterate
      if pa \== o['TARGET'] then iterate
      ins = self~ent(r['instrument'])
      why = .Array~new
      why~append('but only')
      why~append(o['PID'])
      if ins \== '' then do
        if ins == o['MEANS'] then iterate
        why~append('and this was done with something else')
        self~finding('ONLY', 'conflict', pid, why)
        iterate
      end
      if ag == '' then iterate
      if status[ag'|'o['MEANS']] \== '-' then iterate
      why~append('and at this point')
      why~append(self~lastHave(ag, o['MEANS'], pid))
      self~finding('ONLY', 'conflict', pid, why)
    end
  end

/* the last sentence before pid that said whether who had what: "had",
   "had no", or (v0.56) an act that gave or took it ("put the brass key
   and the jar in the box"); a group counts for each of its things.
   Until v0.55 only "had" sentences were found, so a status set by an act
   was cited as the "had" before it. */
::method lastHave
  expose rd list
  use arg who, what, before
  haveC = self~verbConcept('had')
  last = ''
  do pid over list
    if pid == before then leave
    p = rd~props[pid]
    if self~ent(p['ROLES']['agent']) \== who then iterate
    pa = self~ent(p['ROLES']['patient'])
    if pa == '' then iterate
    if self~items(pa)~index(what) == .nil then iterate
    if \self~isA(p['EVENT'], haveC) then do
      if p['POL'] \== '+' then iterate
      if self~holdDelta(p['EVENT'], p['ROLES']) = 0 then iterate
    end
    last = pid
  end
  return last

/* ---------------------------------------------------------------- */
/* an action takes time: "arrived at the bait shop at 6:20 am",      */
/* "thanked Sal", "left the bait shop at 6:20 am". Something done    */
/* between arriving and leaving at the same minute conflicts. Being  */
/* and having are states, not acts.                                  */
/* ---------------------------------------------------------------- */
::method timeTaken
  expose rd list
  arriveC = self~verbConcept('arrived')
  leaveC = self~verbConcept('left')
  haveC = self~verbConcept('had')
  beC = self~verbConcept('was')
  j = 1
  do while j <= list~items
    p = rd~props[list[j]]
    j = j + 1
    if \self~isA(p['EVENT'], arriveC) then iterate
    if p['POL'] \== '+' then iterate
    who = self~ent(p['ROLES']['agent'])
    place = self~placeEnt(p['ROLES']['at'])
    m1 = self~clockOf(p['ROLES']['time'])
    if who == '' then iterate
    if place == '' then iterate
    if m1 == '' then iterate
    acts = 0
    firstAct = ''
    do k = j to list~items
      q = rd~props[list[k]]
      qr = q['ROLES']
      if self~isA(q['EVENT'], arriveC) then if self~ent(qr['agent']) == who then leave
      /* "left the key in the clock" puts something down: an act, not leaving */
      deposit = self~holdDelta(q['EVENT'], qr) < 0
      if \deposit then if self~isA(q['EVENT'], leaveC) then if self~ent(qr['agent']) == who then do
        if self~ent(qr['patient']) \== place then if self~placeEnt(qr['from']) \== place then leave
        m2 = self~clockOf(qr['time'])
        if m2 == '' then leave
        if m2 \= m1 then leave
        if acts = 0 then leave
        why = .Array~new
        why~append('but')
        why~append(list[j - 1])
        why~append('at the same minute, and in between')
        why~append(firstAct)
        if acts > 1 then why~append('and' acts - 1 'more')
        self~finding('TIME', 'conflict', list[k], why)
        leave
      end
      if q['POL'] \== '+' then iterate
      if self~isA(q['EVENT'], haveC) then iterate
      if self~isA(q['EVENT'], beC) then iterate
      involved = .false
      do role over .array~of('agent', 'patient', 'recipient')
        if self~ent(qr[role]) == who then involved = .true
      end
      if \involved then iterate
      acts = acts + 1
      if firstAct == '' then firstAct = list[k]
    end
  end

/* ---------------------------------------------------------------- */
/* when: a claim in speech that something was so at a time ("for     */
/* Tuesday when Barnaby was hungry"), against the narration of the   */
/* same thing. Narrated at other times only: unsupported (open       */
/* world: not false). Narrated as not so at that time: conflict.     */
/* ---------------------------------------------------------------- */
::method whenRule
  expose rd list
  do cpid over rd~order
    c = rd~props[cpid]
    if c['ACT'] \== 'tell' then iterate
    cDay = self~timeConcept(c['ROLES']['time'])
    if cDay == '' then iterate
    cWho = self~ent(c['ROLES']['holder'])
    if cWho == '' then cWho = self~ent(c['ROLES']['agent'])
    if cWho == '' then iterate
    others = ''
    deny = ''
    do pid over list
      p = rd~props[pid]
      if p['EVENT'] \== c['EVENT'] then iterate
      pWho = self~ent(p['ROLES']['holder'])
      if pWho == '' then pWho = self~ent(p['ROLES']['agent'])
      if pWho \== cWho then iterate
      if p['ROLES']['attr'] \== c['ROLES']['attr'] then iterate
      pDay = self~timeConcept(p['ROLES']['time'])
      if pDay == '' then iterate
      if pDay == cDay then do
        if p['POL'] \== c['POL'] then deny = pid
        iterate
      end
      if p['POL'] == c['POL'] then others = others pid'='pDay
    end
    why = .Array~new
    if deny \== '' then do
      why~append('but')
      why~append(deny)
      self~finding('WHEN', 'conflict', cpid, why)
      iterate
    end
    if others == '' then iterate
    why~append('the claim is about')
    why~append('NOUN:'cDay)
    why~append('but the story says it only in')
    do o over others~subWords
      parse var o oPid '=' oDay
      why~append(oPid)
      why~append('about')
      why~append('NOUN:'oDay)
    end
    self~finding('WHEN', 'unsupported', cpid, why)
  end

/* the concept of a time: "E13" (Tuesday) or "C.0109@E19" (on Wednesday) */
::method timeConcept
  expose rd
  use arg v
  if \v~isA(.String) then return ''
  te = self~placeEnt(v)
  if te == '' then return ''
  return rd~ents[te]~concept

/* ---------------------------------------------------------------- */
/* access: a locked or closed door keeps out what is behind it.      */
/* A door is whatever is opened, closed or locked; it belongs to the  */
/* place the agent last arrived at. A thing is inside that place when */
/* it is worked on there while the door is open (winding the clock), */
/* never a thing carried in (a key). Working on a thing inside while  */
/* the door is locked or closed conflicts; so does opening a door     */
/* that is already open. Rules ("Only the brass key opened the door") */
/* and habits ("every morning") change no door.                       */
/* ---------------------------------------------------------------- */
::method accessRule
  expose rd list
  arriveC = self~verbConcept('arrived')
  leaveC = self~verbConcept('left')
  openC = self~verbConcept('opened')
  lockC = self~verbConcept('locked')
  closeC = self~verbConcept('closed')
  state = .StringTable~new
  since = .StringTable~new
  atPlace = .StringTable~new
  doorOf = .StringTable~new
  inside = .StringTable~new
  do pid over list
    p = rd~props[pid]
    r = p['ROLES']
    ev = p['EVENT']
    ag = self~ent(r['agent'])
    pa = self~ent(r['patient'])
    if p['POL'] \== '+' then iterate
    if ag == '' then iterate
    if self~isA(ev, arriveC) then do
      ap = self~placeEnt(r['at'])
      if ap == '' then ap = self~placeEnt(r['to'])
      if ap \== '' then atPlace[ag] = ap
      iterate
    end
    if self~isA(ev, leaveC) then if self~holdDelta(ev, r) >= 0 then do
      atPlace~remove(ag)
      iterate
    end
    if p['ONLY'] == 1 then iterate
    tm = r['time']
    if tm~isA(.String) then if tm~pos('EVERY:') > 0 then iterate
    here = atPlace[ag]
    if here == .nil then here = ''
    /* a door's state */
    newState = ''
    if self~isA(ev, openC) then newState = 'open'
    if self~isA(ev, lockC) then newState = 'locked'
    if self~isA(ev, closeC) then newState = 'closed'
    if newState \== '' then do
      if pa == '' then iterate
      if here \== '' then doorOf[here] = pa
      if newState == 'open' then if state[pa] == 'open' then do
        why = .Array~new
        why~append('but it was open already, since')
        why~append(since[pa])
        self~finding('ACCESS', 'conflict', pid, why)
      end
      state[pa] = newState
      since[pa] = pid
      iterate
    end
    /* other acts at a place with a known door */
    if here == '' then iterate
    door = doorOf[here]
    if door == .nil then iterate
    things = .Array~new
    if self~holdDelta(ev, r) = 0 then if pa \== '' then things~append(pa)
    do pr over .array~of('source', 'from', 'to', 'at')
      tp = self~placeEnt(r[pr])
      if tp \== '' then things~append(tp)
    end
    do th over things
      if th == here then iterate
      if th == ag then iterate
      if th == door then iterate
      if inside[th] == .nil then do
        if state[door] == 'open' then inside[th] = here
        iterate
      end
      if inside[th] \== here then iterate
      if state[door] \== 'locked' then if state[door] \== 'closed' then iterate
      why = .Array~new
      why~append('but the door was' state[door]', since')
      why~append(since[door])
      why~append('and nothing opened it before this')
      self~finding('ACCESS', 'conflict', pid, why)
      leave
    end
  end

/* ---------------------------------------------------------------- */
/* never: "She had never carried a green jar" against "Rosie         */
/* carried a green jar" (v0.36, Grok's Rosie). Only "never" says not */
/* at any time; "did not" may be about another time, so it is left.  */
/* A thing matches when it is of the kind and has every adjective    */
/* the "never" sentence gives it.                                    */
/* ---------------------------------------------------------------- */
::method neverRule
  expose rd list
  do npid over list
    n = rd~props[npid]
    if n['NEVER'] \== 1 then iterate
    nAg = self~ent(n['ROLES']['agent'])
    nPa = self~ent(n['ROLES']['patient'])
    if nAg == '' then iterate
    if nPa == '' then iterate
    nKind = rd~ents[nPa]~concept
    nAttrs = rd~ents[nPa]~attrs
    do qpid over list
      q = rd~props[qpid]
      if q['POL'] \== '+' then iterate
      if \self~isA(q['EVENT'], n['EVENT']) then if \self~isA(n['EVENT'], q['EVENT']) then iterate
      if self~ent(q['ROLES']['agent']) \== nAg then iterate
      qPa0 = self~ent(q['ROLES']['patient'])
      if qPa0 == '' then iterate
      /* "carried the key and the green jar": each thing of a group (v0.56) */
      fits = .false
      do qPa over self~items(qPa0)
        if \self~isA(rd~ents[qPa]~concept, nKind) then iterate
        qAttrs = rd~ents[qPa]~attrs
        fits = .true
        do na over nAttrs~subWords
          if wordpos(na, qAttrs) = 0 then fits = .false
        end
        if fits then leave
      end
      if \fits then iterate
      why = .Array~new
      why~append('but')
      why~append(qpid)
      self~finding('NEVER', 'conflict', npid, why)
      leave
    end
  end

/* ---------------------------------------------------------------- */
/* helpers                                                           */
/* ---------------------------------------------------------------- */
::method finding
  expose rd
  use arg rule, verdict, pid, why
  fd = .Directory~new
  fd['TYPE'] = 'RULE'
  fd['RULE'] = rule
  fd['VERDICT'] = verdict
  fd['PROP'] = rd~props[pid]
  fd['WHY'] = why
  rd~findings~append(fd)

/* the concept of a verb, by one of its words in the lexicon */
::method verbConcept
  expose rd
  use arg vcWord
  c = rd~lex~find(.array~of(vcWord), 1, 'verb')
  if c == .nil then return ''
  return c['E']['CONCEPT']

::method isA
  expose rd
  use arg a, b
  if \a~isA(.String) then return .false
  if \b~isA(.String) then return .false
  if a == '' then return .false
  if b == '' then return .false
  if a == b then return .true
  return rd~cs~isa(a, b)

/* the things an entity stands for: a group's members, or itself (v0.56) */
::method items
  expose rd
  use arg id
  if id == '' then return .array~new
  if \rd~ents~hasIndex(id) then return .array~of(id)
  if rd~ents[id]~members == '' then return .array~of(id)
  out = .array~new
  do m over rd~ents[id]~members~subWords
    if rd~ents~hasIndex(m) then out~append(m)
  end
  return out

/* an entity id from a role value, or '' */
::method ent
  expose rd
  use arg v
  if \v~isA(.String) then return ''
  if rd~ents~hasIndex(v) then return v
  return ''

/* "C.0118@E03": the entity of a place */
::method placeEnt
  expose rd
  use arg v
  if \v~isA(.String) then return ''
  if v~pos('@') = 0 then return self~ent(v)
  parse var v . '@' pe
  return self~ent(pe)

/* "C.0118@CLOCK:380": minutes after midnight, or '' */
::method clockOf
  use arg v
  if \v~isA(.String) then return ''
  if v~pos('CLOCK:') = 0 then return ''
  parse var v . 'CLOCK:' mins
  if \datatype(mins, 'W') then return ''
  return mins
