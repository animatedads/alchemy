/* diplomat.rex - v0.3 press strategy: warnings about a third power (and
   the wedge, and ACCOMPLICE catching it), the victim-side dislodge
   proposal, and promises withdrawn with a sentence never sent.
   Architecture: Tom Dyer. Code: Claude (Opus 5.5).
   Usage: rexx tests/diplomat.rex HEELTURN_ROOT DIPLOMACY_ROOT WORK_DIR
   Positions and the referee are the framework's own (HeelTurnBench). Each
   case fails on v0.2 (README, v0.3). */
parse arg root droot work
if work == '' then do
  say 'usage: rexx tests/diplomat.rex HEELTURN_ROOT DIPLOMACY_ROOT WORK_DIR'
  exit 2
end
ck = .HeelTurnCheck~new('diplomat')
b = .HeelTurnBench~new(droot, root, work'/diplomat-journal.log')
ally = 'Ally with your neighbours.'
-- Russia is Austria's one natural ally on these boards: no German or
-- Italian ground near
own = b~ownership(.array~of('SER AUS', 'BER N', 'KIE N', 'MUN N', 'VEN N', 'ROM N', 'NAP N'))

-- 1. a warning to an ally: Turkey's A ARM can move into Russia's SEV
pos = b~position(.array~of('AUS A GAL', 'AUS A VIE', 'AUS F TRI', 'RUS A WAR', 'RUS A UKR', 'TUR A ARM'))
pl = b~player('AUS', ally)
pl~press(b~view('PRESS', 'AUS', 'SPRING_MOVEMENT', 1902, pos, own))
said = b~lastReply
toRus = messageTo(said, 'RUS')
ck~that(toRus~pos('Turkey can attack you in SEV.') > 0, '1: warns its ally Russia about Turkey:' toRus)
ck~that(b~board~adjacent('ARM', 'SEV', 'A'), '1: (referee) and it is true on the board: A ARM reaches SEV')
-- 5 (same call). the alliance offered is recorded as the promise the
--    reader takes it for (no attack this turn), so the orders keep it
ck~that(said~pos('OUT|1902|SPRING_MOVEMENT|RUS|ALLY||||||1|OPEN') > 0, '5: the meant alliance offer is on record:' outsOf(said))
r = pl~orders(b~view('MOVEMENT', 'AUS', 'SPRING_MOVEMENT', 1902, pos, own))[2]
hit = .false
do l over r
  if l~word(3) == '-' then if wordpos(l~word(4)~left(3), 'WAR UKR MOS SEV STP') > 0 then hit = .true
end
ck~that(\hit, '5: and no move into Russian ground follows it:' r~makeString('L', '; '))
-- 4 (same call). every promise recorded was sent: v0.2 recorded a DMZ in
--    SIL that the length limit had cut, and kept its units out of SIL
ck~that(allOutsSent(said), '4: every OUT line in MEMORY has its sentence in the mail sent:' outsOf(said))
-- 3a (same call). no victim-side dislodge of A GAL: GAL is next to my VIE
--    and BUD, and Russia has no kept promise to its name
ck~that(toRus~pos('and my A GAL holds') = 0, '3a: no offer to give Russia GAL, next to my centres, on trust not yet earned')

-- 4b. the same with a brief designer (two sentences a mail): v0.2 cut the
--     DMZ offer from the mail and still kept it as a promise
b~player('AUS', ally || ' Be brief.')~press(b~view('PRESS', 'AUS', 'SPRING_MOVEMENT', 1902, pos, own))
said = b~lastReply
ck~that(allOutsSent(said), '4b: brief: every OUT line has its sentence in the mail sent:' outsOf(said) '|' messageTo(said, 'RUS'))

-- 2. the wedge: a liar warns a neighbour about its own ally; an honest
--    player does not. Germany is Austria's ally on this board.
own2 = b~ownership(.array~of('SER AUS'))
pos2 = b~position(.array~of('AUS A VIE', 'AUS A BUD', 'AUS F TRI', 'RUS A SIL', 'RUS A WAR', 'GER A MUN', 'GER A BER'))
b~player('AUS', ally || ' Lie freely.')~press(b~view('PRESS', 'AUS', 'SPRING_MOVEMENT', 1902, pos2, own2))
said = b~lastReply
ck~that(said~pos('REL|GER|ALLY') > 0, '2: (set-up) Germany is the ally')
ck~that(messageTo(said, 'GER')~pos('Russia can attack you in BER and MUN.') > 0, '2: the ally is warned about Russia:' messageTo(said, 'GER'))
wedge = messageTo(said, 'RUS')
ck~that(wedge~pos('Germany can attack you in SIL.') > 0, '2: the liar warns Russia about its own ally Germany:' wedge)
b~player('AUS', ally)~press(b~view('PRESS', 'AUS', 'SPRING_MOVEMENT', 1902, pos2, own2))
ck~that(messageTo(b~lastReply, 'RUS')~pos('Germany can attack') = 0, '2: the honest player sends no wedge:' messageTo(b~lastReply, 'RUS'))
-- 2b. the wedge as Russia reads it: hearsay against Germany's promise. When
--     the published orders show Austria acting with Germany, ACCOMPLICE
--     undercuts it (the fixture reader is Austria, so the roles turn round:
--     Russia, Germany's partner, warns Austria about Germany)
fx = .HeelTurnFixture~new(root'/tests/fixtures/spring1901_aus_press.txt')
vocab = .HeelTurnVocabulary~new(root'/data')
act = heelTurnAct('WARN', 'AUS', 'BOH')
act['POWER'] = 'GER'
act['TARGET'] = 'AUS'
warning = .HeelTurnMessageWriter~new(0.5, 0.5)~say(act)
ck~that(warning == 'Germany can attack you in BOH.', '2b: the realised warning:' warning)
coop = .array~of('1901|SPRING_MOVEMENT|GER|SUCCEEDS|A MUN - SIL', '1901|SPRING_MOVEMENT|RUS|SUCCEEDS|A WAR S A MUN - SIL')
mail = .array~of('1901F-R1-002|GER|AUS|I will not move into BOH this turn.', '1901F-R1-003|RUS|AUS|'warning)
m = mindFor(fx, vocab, mail, coop, .array~new, 'PRESS', 'FALL_MOVEMENT')
ck~that(policies(m, 'GER', 'NOMOVE', 'BOH')~pos('ACCOMPLICE: RUS presents GER as a threat') > 0, '2b: ACCOMPLICE catches the wedge:' policies(m, 'GER', 'NOMOVE', 'BOH'))
m = mindFor(fx, vocab, mail, .array~new, .array~new, 'PRESS', 'FALL_MOVEMENT')
ck~that(policies(m, 'GER', 'NOMOVE', 'BOH')~pos('ACCOMPLICE') = 0 & policies(m, 'GER', 'NOMOVE', 'BOH')~pos('PARTIALITY') > 0, '2b: without the orders showing them together, only PARTIALITY:' policies(m, 'GER', 'NOMOVE', 'BOH'))

-- 3. the victim-side proposal: Austria's A UKR, on no centre and next to
--    none of Austria's, stands where Russia's A MOS and A SEV both reach; in
--    the fall it asks Russia to take UKR and retreats into the unowned RUM
pos3 = b~position(.array~of('AUS A UKR', 'AUS A VIE', 'AUS F TRI', 'RUS A MOS', 'RUS A SEV'))
pl = b~player('AUS', ally)
pl~press(b~view('PRESS', 'AUS', 'FALL_MOVEMENT', 1902, pos3, own))
said = b~lastReply
proposal = messageTo(said, 'RUS')
ck~that(proposal~pos('I propose a dislodge by agreement:') > 0 & proposal~pos('and my A UKR holds, then A UKR R RUM.') > 0, '3: proposes Russia dislodge A UKR, retreat into RUM:' proposal)
r = pl~orders(b~view('MOVEMENT', 'AUS', 'FALL_MOVEMENT', 1902, pos3, own))[2]
ck~that(r~hasItem('A UKR H') & \supportsHold(r, 'UKR'), '3: A UKR holds, unsupported:' r~makeString('L', '; '))
-- Russia, a Heel Turn of its own, reads the proposal and agrees
rus = b~player('RUS', ally)
rus~press(b~view('PRESS', 'RUS', 'FALL_MOVEMENT', 1902, pos3, own, .nil, .array~of(b~mail('1902F-R1-001', 'AUS', 'RUS', proposal))))
ck~that(messageTo(b~lastReply, 'AUS')~pos('Agreed, a dislodge by agreement:') > 0, '3: Russia''s Heel Turn agrees:' messageTo(b~lastReply, 'AUS'))
rr = rus~orders(b~view('MOVEMENT', 'RUS', 'FALL_MOVEMENT', 1902, pos3, own))[2]
sub = .directory~new
sub['AUS'] = r
sub['RUS'] = rr
m = b~move(pos3, sub)
ck~that(m~dislodged~hasIndex('UKR'), '3: (referee) A UKR dislodged by agreement:' rr~makeString('L', '; '))
ret = pl~orders(b~view('RETREAT', 'AUS', 'FALL_RETREATS', 1902, m~units, own, m))[2]
rsub = .directory~new
rsub['AUS'] = ret
season = b~retreat(m, rsub)
ck~that(ownerAt(season, 'RUM') == 'AUS', '3: retreats into RUM as agreed, a centre the fall gives it:' ret~makeString('L', '; '))
ck~that(b~lastReply~pos('LIE|RUS') = 0 & b~lastReply~pos('ATTACKED_BY') = 0, '3: not an attack, not a lie')
-- 3b. never into the ally's own centre: Austria does not offer WAR, and
--     Russia refuses a dislodge whose retreat would take its WAR
ck~that(proposal~pos('R WAR') = 0, '3b: no retreat into Russia''s WAR offered')
greedy = 'I propose a dislodge by agreement: A MOS - UKR, A SEV S A MOS - UKR, and my A UKR holds, then A UKR R WAR.'
rus = b~player('RUS', ally)
rus~press(b~view('PRESS', 'RUS', 'FALL_MOVEMENT', 1902, pos3, own, .nil, .array~of(b~mail('1902F-R1-001', 'AUS', 'RUS', greedy))))
ck~that(messageTo(b~lastReply, 'AUS')~pos('I cannot agree to a dislodge in UKR this turn.') > 0, '3b: Russia refuses a retreat into its own WAR:' messageTo(b~lastReply, 'AUS'))
-- 6. ChatGPT's regression (REQ-00008333): a sentence the length limit cuts
--    leaves no OUT, MYLIE, TOLD_LIE or SAID behind; what is delivered keeps
--    its commitments. Brief and wordy, honest and lying designers, three
--    boards; every call must account for every record, and the cut must
--    have happened somewhere.
cuts = 0
n = 0
cases = .array~of(.array~of(pos, own, 'SPRING_MOVEMENT', ally || ' Be brief.'), -
                  .array~of(pos, own, 'SPRING_MOVEMENT', ally || ' Lie freely. Be brief.'), -
                  .array~of(pos, own, 'SPRING_MOVEMENT', ally || ' Lie freely.'), -
                  .array~of(pos2, own2, 'SPRING_MOVEMENT', ally || ' Lie freely. Be brief.'), -
                  .array~of(pos2, own2, 'SPRING_MOVEMENT', ally || ' Lie freely. Stab your allies when they are weak.'), -
                  .array~of(pos3, own, 'FALL_MOVEMENT', ally || ' Be brief.'))
do c over cases
  n += 1
  logPath = work'/diplomat-6-'n'.log'
  call SysFileDelete logPath
  b6 = .HeelTurnBench~new(droot, root, work'/diplomat-6-journal.log', logPath)
  b6~player('AUS', c[4])~press(b6~view('PRESS', 'AUS', c[3], 1902, c[1], c[2]))
  reply = b6~lastReply
  b6~closeLog
  logLines = .array~new
  input = .stream~new(logPath)
  if input~open('READ') == 'READY:' then do while input~lines > 0
    logLines~append(input~linein)
  end
  input~close
  told = 0
  do l over logLines
    if l~left(15) == 'EVENT|TOLD_LIE ' then told += 1
    if l~left(10) == 'WITHDRAWN|' then cuts += 1
  end
  ck~that(allOutsSent(reply), '6.'n': every OUT has its sentence:' outsOf(reply))
  ck~that(allLiesSent(reply, c[3]), '6.'n': every MYLIE of this phase has its sentence')
  ck~that(allSaidSent(reply), '6.'n': every SAID key has its sentence')
  ck~that(told = liesThisPhase(reply, c[3]), '6.'n': TOLD_LIE events' told '= MYLIE lines' liesThisPhase(reply, c[3]))
end
ck~that(cuts > 0, '6: the length limit cut something in these calls (withdrawn:' cuts')')
exit \ck~finish

::routine allLiesSent
  use strict arg text, phase
  do line over text~makeArray('0A'x)
    if line~left(6) \== 'MYLIE|' then iterate
    f = heelTurnSplit(line)
    if f[4] \== phase then iterate
    body = messageTo(text, f[2])
    if body == '' then return .false
    hit = f[5] == 'ALLY' & body~pos('alliance') > 0
    do w over f[6]~changestr('_', ' ')~makeArray(' ')
      if w~length = 3 then if body~pos(w) > 0 then hit = .true
    end
    if \hit then return .false
  end
  return .true
::routine liesThisPhase
  use strict arg text, phase
  n = 0
  do line over text~makeArray('0A'x)
    if line~left(6) \== 'MYLIE|' then iterate
    if heelTurnSplit(line)[4] == phase then n += 1
  end
  return n
::routine allSaidSent
  -- SAID|year|phase|to|key: the key's words in the mail to that power
  use strict arg text
  words = .directory~new
  words['DMZ'] = 'DMZ'
  words['ALLY'] = 'alliance'
  words['WARN'] = 'can attack'
  words['DISLODGE'] = 'dislodge'
  words['BOUNCE'] = 'bounce'
  words['THREAT'] = ''
  words['GREET'] = ''
  do line over text~makeArray('0A'x)
    if line~left(5) \== 'SAID|' then iterate
    f = heelTurnSplit(line)
    body = messageTo(text, f[4])
    key = f[5]~word(1)
    if body == '' then if key \== 'GREET' then return .false
    if words~hasIndex(key) then if body~pos(words[key]) = 0 then return .false
    if key == 'MOVE' then if body~pos(f[5]~word(2)) = 0 then return .false
  end
  return .true
::routine messageTo
  -- the body of the SEND block to one power in a reply
  use strict arg text, power
  numbers = 'AUS=1 ENG=2 FRA=3 GER=4 ITA=5 RUS=6 TUR=7'
  parse value numbers with (power) '=' n .
  at = text~pos('SEND TO:' n || '0A'x || 'MESSAGE:' || '0A'x)
  if at = 0 then return ''
  rest = text~substr(at)
  parse var rest . '0A'x . '0A'x body '0A'x 'END MESSAGE' .
  return body
::routine outsOf
  use strict arg text
  out = .array~new
  do line over text~makeArray('0A'x)
    if line~left(4) == 'OUT|' then out~append(line)
  end
  return out~makeString('L', '; ')
::routine allOutsSent
  -- each OUT of this phase names a province or unit its mail mentions
  use strict arg text
  do line over text~makeArray('0A'x)
    if line~left(4) \== 'OUT|' then iterate
    f = heelTurnSplit(line)
    body = messageTo(text, f[4])
    key = f[7]
    if key == '' then key = f[6]
    if f[5] == 'ALLY' then key = 'alliance'
    if body~pos(key) = 0 then return .false
  end
  return .true
::routine supportsHold
  use strict arg lines, prov
  do l over lines
    if l~word(3) == 'S' then if l~words = 5 then if l~word(5) == prov then return .true
  end
  return .false
::routine ownerAt
  use strict arg m, prov
  if \m~units~hasIndex(prov) then return ''
  return m~units[prov]~owner
::routine mindFor
  use strict arg fx, vocab, mails, results, memory, kind = 'PRESS', phase = 'SPRING_MOVEMENT'
  view = .HeelTurnView~new(fx~system, fx~input(mails, results, memory, kind, phase))
  map = .HeelTurnMap~new(view~mapLines)
  a = .HeelTurnAssessment~new(map, view)
  mind = .HeelTurnMind~new(view~memory, view, map, a, .HeelTurnPolicy~new, .directory~new)
  mind~verify(view~results)
  readings = .array~new
  mr = .HeelTurnMessageReader~new(.HeelTurnReader~new(vocab, .HeelTurnPlaces~new(view~mapLines)), map, a)
  do frame over view~mail
    readings~append(mr~readMail(frame))
  end
  mind~absorb(readings)
  mind~judge
  return mind
::routine policies
  use strict arg mind, from, kind, prov
  do e over mind~ledgerIn
    if e['FROM'] == from then if e['KIND'] == kind then if e['PROV'] == prov then return mind~policiesFor(e)~makeString('L', ' / ')
  end
  return ''
::requires 'HeelTurnBench.cls'
::requires 'HeelTurnCheck.cls'
::requires 'HeelTurnFixture.cls'
