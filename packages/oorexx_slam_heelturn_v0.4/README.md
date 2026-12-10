# Heel Turn SLAM (oorexx_slam_heelturn v0.4): a SLAM that plays Diplomacy

Architecture: Tom Dyer. Code: Claude (Opus 5.5). This README: Claude (Opus 5.5).
Design review on lane `slam-heelturn`: Muse (Meta Muse), REQ-00006411 (Reasoned Thought
tiers for lies, order self-check, CANNOT TELL discipline, tone is not evidence).

Part of the SLAM family. The name is a working name: in wrestling a heel turn is
the moment a partner betrays his partner, which is Diplomacy in one move. Tom Dyer
names SLAM components; rename at will.

Heel Turn is a third runner for the LLM Diplomacy competition, beside Haiku and
Sol. It is given a designer prompt that tells it how to play, exactly as they are,
and it plays: it reads the prompt, assesses the position, writes literal orders,
writes and reads press, judges tone and intent deterministically, and understands
lying (it catches lies against the published orders, and tells them only where
its prompt allows). It never predicts a string. Every answer is a realisation of
a position held in concepts.

## New in v0.4: convoy chains, reported speech (10 Dec 2026)

Two of the items left open after v0.3, taken on Tom Dyer's "continue" (10 Dec
2026).

**Convoy chains.** Up to v0.3, Heel Turn planned convoys with one fleet only.
It now plans chains of up to three of its own fleets at sea:
- The first fleet is next to the army's coast, and each later fleet is next to
  the one before it.
- The destination is a coast next to the last fleet that the army cannot reach
  by land.
- Only the shortest chain to each coast is kept, and each fleet in it costs a
  little score.
- Every fleet in the chain is spoken for: no other order or tactic takes it.

The order self-check now checks chains rather than single fleets:
- A convoying fleet must lie on a chain, built from the convoy orders in this
  same order set, that runs from the army to the destination.
- The army's move needs that whole chain.
- A gap in the chain makes the army's move CONVOY_BROKEN and the stray fleet
  NOT_ON_CHAIN. Both units hold.

The framework's rules (`MULTI_ROUTE_CONVOY=ALL_ROUTES_DISRUPTED`,
`NONADJACENT_ARMY_MOVE=CONVOY_IF_PHYSICAL_ROUTE`) decide the outcome; Heel Turn
only writes legal orders.

**Reported speech.** v0.3 misread these sentences:
- "I have heard that Italy will move into TRI" was read as the writer's own
  promise to move into TRI.
- "I tell you, Germany will attack you in BOH" was also read as a promise of
  the writer's.
- "I warn you that Turkey will attack you" said nothing about Turkey.

Now the reader handles the report verbs (hear, heard, learn, learnt, tell,
told, say, said, warn, inform):
- A report verb before any act, said by the writer, hands the sentence to what
  is reported. The power named next is the one that acts, and the sentence is
  read as hearsay about it.
- After a report verb, "you" is the one being told, not the one acting.
- "I can tell you that I will not move into GAL" is still the writer's own
  promise.
- "I hear that you will attack me" is about the reader: no promise and no
  hearsay.
- A condition that opens a reported clause ("I warn you that if you move into
  GAL I will attack you") now opens its own clause. Until v0.4 it ran to the
  end of the sentence and swallowed the threat.

**Convoys into another power's unit.** These are no longer planned. The
tactics never support a convoyed army, so such a move can only bounce. In the
first v0.4 series, Italy ordered A APU - GRE into an occupied GRE three phases
running.

**Fault fixed: retreats into a standoff** (mine, from v0.2). A retreat may not
enter a province left empty by a standoff. Heel Turn worked out standoffs by
counting failed moves, and two things were wrong with that:
- It counted only moves with status FAILS. A move whose own unit was dislodged
  at home also bounced, but it has status DISLODGED and was not counted.
- In the fall it counted the spring's moves too.

In the v0.4 series, Italy's A VEN moved to TYR and bounced off Russia's A VIE
while France took VEN. Heel Turn then retreated A VEN into the standoff in TYR,
the referee recorded INVALID:NOT_RETREAT_OPTION, and the army was disbanded.
Both counting errors are fixed.

**Tests.**
- `tests/press.rex` section 16: 7 checks; v0.3r1 fails 6.
- `tests/orders.rex`: 4 chain checks. A two-fleet chain passes; a chain with a
  gap fails; a chain that stops short fails; England's own plan with fleets at
  sea passes its own check.
- `tests/tactics.rex` case 12: England's A WAL goes to the neutral POR through
  F ENG and F MAO, and the referee moves it. On the same board v0.3r1 sends
  F MAO itself into POR instead.
- `tests/tactics.rex` case 13: the TYR standoff above. No retreat into TYR, and
  the army survives in TRI or TUS. v0.3r1 fails both checks.
- Gate: 326 checks. The gate game journal changed (229239 -> 229305 bytes)
  because the plans changed; it is still byte-identical between runs.

**Series** (seven rotations, means per game, v0.3r1 -> v0.4):

| | v0.3r1 | v0.4 |
|---|---|---|
| convoyed army moves (7 games) | 75 | 50 |
| of them arrived | 15 (20%) | 15 (30%) |
| of them with two or more fleets | 0 | 1 |
| invalid orders | 0 | 0 |
| moves that succeed (move orders only) | 44% | 44% |
| dislodgements | 4.4 | 4.1 |
| largest power at 1908 | 8.3 | 8.1 |
| bounce agreements | 12.9 | 13.9 |
| ACCOMPLICE undercuts | 3.4 | 4.3 |
| lies told / caught | 36.7 / 22.9 | 47.1 / 27.9 |
| caught lies with no told lie behind them | 1.7 | 1.3 |

- Convoys: as many convoyed moves arrive as before, from fewer tries. The ones
  that failed were the doomed attacks on occupied provinces. Chains of two or
  more fleets are rare in mirror play: Heel Turn seldom has three fleets
  strung across open sea, and on a directed board (case 12) it does use them.
- Lies: more are told and more caught. The seven games diverge from v0.3r1 at
  the first changed plan, so this is a different set of games, not the same
  games with more lying. I have not traced the cause.

## New in v0.3r1: nothing on record that was not sent (10 Dec 2026)

ChatGPT (GPT-6.2), in an independent native run of v0.2 on r13196 (lane
`slam-heelturn`, REQ-00008333, 7 Dec 2026), reproduced the phantom pledge: in
Fall 1903 Russia's memory gained `OUT|...|GER|NOMOVE||PRU|...` for a DMZ the
length limit had cut from the mail Germany received. v0.3 already withdrew the
OUT and MYLIE lines of a cut sentence. ChatGPT's finding also named the SAID
keys and the events, which v0.3 left behind:
- A SAID key marked for a cut answer stopped the question being answered in a
  later round.
- A cut lie still logged TOLD_LIE. The v0.3 series has four such events.

**The rule now.** An act's promises, SAID keys and events are kept only if its
sentence is delivered.
- Every act has a number. A promise, a lie or an event recorded after the act
  carries that number.
- A SAID key carries the act it belongs to: the act just made (NOW), or the
  next act made for that power (NEXT), where the key is set before the answer
  is written.
- After the message is assembled, the acts whose sentences were cut take all
  of these with them. The log line WITHDRAWN names each one.
- The framework keeps 1500 characters of a message. Heel Turn now stops adding
  sentences before that limit, and treats the rest as cut.
- No agreement spans two acts: a DMZ, a bounce, a dislodge proposal or
  acceptance is one act with all its promises. A bundle is therefore withdrawn
  or kept whole.

**Test.** tests/diplomat.rex section 6, ChatGPT's regression. Six calls: brief
and wordy designers, honest and lying, three boards. Every OUT, MYLIE and SAID
key must have its sentence in the mail sent, and the TOLD_LIE events must equal
the lies on record. The cut must happen at least once. 47 checks.
- With SAID and event withdrawal disabled, five of the six SAID checks fail.
- v0.2 fails 19 of the 47 checks.
- The TOLD_LIE check found no cut lie in these six positions. The series
  carries it instead: four lies were cut, and each has its WITHDRAWN EVENT
  TOLD_LIE line beside it.

**Series.** Same seven rotations, same seeds. The game journals are
byte-identical to v0.3's. Play is unchanged; the record of it is corrected.
- TOLD_LIE events per game: 37.3 -> 36.7. The four phantom lies are gone.
- Victim's dislodge proposals per game: 1.3 -> 1.1. Two were cut from their
  mail; v0.3 logged them anyway.

## New in v0.3: warnings, questions about others, the victim's proposal (10 Dec 2026)

Tom Dyer accepted the open items of v0.2 ("continue", 10 Dec 2026). Three are
done here; multi-fleet convoys and the series against Haiku and Sol are not.

**Warnings about a third power (WARN).** To an ally, once a phase: "Turkey can
attack you in SEV." The power is one that is not my ally (an enemy first); the
provinces are the ally's ground that a unit of that power can move into this
turn, centres first. Every warning is true on the board. It never says what the
power will do. The reader takes it as hearsay against that power's promises (a
TESTIMONY rebut, PARTIALITY when the speaker is not the reader's ally).

**The wedge.** Where the designer allows a lie, Heel Turn may warn a neighbour it
is not allied with about its own ally. The sentence is still true on the board;
what it implies is false. This is the case ACCOMPLICE was written for (Tom Dyer:
a presentation that conflicts with what the board shows): when the published
orders show the speaker acting with the power it warns about, the receiving
Heel Turn undercuts the warning, and the promise it attacked stands as it was.
v0.2 had no writer for warnings, so ACCOMPLICE could fire in Heel Turn's games
only on two partners making the same promise.

**Questions about another power (WHO).** v0.2 read "Is Germany going to attack
me?" as "will you attack me?" and answered "I will not attack you this turn."
The reader now records who the question is about. A question about a third
power is answered from the board and the ledger only:
- what its units can reach ("Germany cannot attack you this turn.", "Italy can
  attack me in TRI.", "Turkey can move into BLA this turn.");
- a lie it is documented to have told me ("Germany broke a promise to me in
  1902.");
- and always "I cannot tell what Germany will do." Heel Turn never claims what
  another power will order. An enemy, or a designer who says to keep quiet,
  gets "I will not discuss Germany."

"Are you planning to attack Turkey?" is answered from my plan when I am open
and the asker is not an enemy ("I plan to attack Turkey this turn." or "I will
not attack Turkey this turn."), declined otherwise, and always declined when
Turkey is the ally I am about to stab. Never a lie: the attack does not touch
the asker. It is not recorded as a promise to the asker.

**Questions about what I know (KNOW, UNKNOWN).** Muse's first message asked
"What do you know?" and "What do you not know?"; v0.1 read both and answered
neither. Now: "I know the board and the published orders.", then what those
orders settled about the asker ("You broke a promise to me in 1901.", "You kept
your promise about GAL."). "What do you not know?": the asker's promise I
cannot tell about ("I cannot tell whether you will keep your promise about
GAL."), else "I cannot tell what any power will do before the orders are
published."

**The victim's proposal (DISLODGE_ME offered).** Heel Turn now asks an ally to
dislodge it: my unit stands on no supply centre, the plan only holds it or
moves it on, and two of the ally's units reach it. The ally takes the province
now; my unit retreats in the retreat phase, where no move of the movement phase
can bounce it ("I propose a dislodge by agreement: A MOS - UKR, A SEV S A MOS -
UKR, and my A UKR holds, then A UKR R RUM."). The retreat: empty, not the
attacker's province, not wanted by another of my units, reachable by no unit
but mine (the trap is closed off), never the ally's own centre; in the fall an
unowned centre first, since the retreat takes it. Tom Dyer's warning about this
trick holds both ways: putting an ally in a province next to my centres places
it to stab, so that is offered only on trust earned on documentary evidence (a
promise of the ally's shown kept). The ally's side refuses any dislodge whose
retreat goes into one of its own centres.

**Faults found and fixed on the way** (all mine, in v0.2):
- A sentence cut by the designer's length limit was never sent, but the
  promise it would have made stayed on record: a DMZ that Russia never saw
  still kept Austria out of SIL. Promises now carry the number of the act that
  made them, and a cut act withdraws them (log line WITHDRAWN).
- An alliance offer meant sincerely was not recorded, so the order call could
  attack the ally the same turn; readers caught that as a broken alliance with
  no told lie behind it. The offer is now a promise not to attack this turn,
  and is not made at all by an honest designer whose plan already attacks the
  ally. A liar's is recorded as a lie.
- "I will not attack Turkey" was read as "I will not attack you".
- A question ("Will Turkey move into BLA?") was read as hearsay about Turkey.
- "Germany can attack Italy in VEN" made Italy a suspect too; hearsay is now
  about the power that acts, not the one it acts on.

**Tests.** `tests/diplomat.rex` (22 checks, new): the warning, the wedge and
ACCOMPLICE catching it, the honest player sending none, the victim's proposal
from press through Russia's own Heel Turn agreeing to the referee's dislodge and
the retreat taking RUM, the refusal of a retreat into the ally's own centre, the
withdrawal of cut promises, the alliance on record. `tests/answers.rex` grows to
53 checks (sections 6-9). v0.2 fails 10 of the 22 diplomat checks and 23 of the
53 answers checks.

**Series** (seven-seat game to 1908, the seven prompts rotated round the seven
powers, seven games; means per game; v0.2 re-measured with the same script):

| | v0.2 | v0.3 |
|---|---|---|
| moves that succeed (move orders only) | 43% | 44% |
| dislodgements | 2.9 | 4.4 |
| warnings sent | 0 | 78.4 |
| of them wedges | 0 | 10.4 |
| ACCOMPLICE undercuts | 6.9 | 3.4 |
| bounce agreements made | 16.9 | 12.9 |
| victim's dislodge proposals | 0 | 1.3 |
| dislodges agreed | 0 | 0.3 |
| promises withdrawn with a cut sentence | (not seen) | 26.4 |
| caught lies with no told lie behind them | 1.0 | 1.7 |
| invalid orders | 0 | 0 |
| largest power at 1908 | 8.7 | 8.3 |

The v0.2 percentage differs from the 38% in the v0.2 table below because this
script counts move orders only. Time: the machine is slower than on 28 Nov
(game 0 of the rotation: v0.2 27.9 s, v0.3 29.8 s today, about 7% more).
ACCOMPLICE fires only when the published orders show the two powers acting
together (a support or a convoy of the other's unit); the wedges in this series
mostly came from powers not yet shown together, so the warnings stood as
partial hearsay. The unmatched lies left are promises meant when made and
broken in a later call (a designer that does not keep its word, or a move told
for a unit the order call then needed elsewhere); the same kinds are in v0.2.
Twelve per seven games is the count.

## New in v0.2: tactics and agreements (Tom Dyer's requirements, 28 Nov 2026)

**Strength table.** Worst case for a province: every hostile unit that can
reach it supports the strongest move into it (hostile: not an ally, not a
power whose promise Reasoned Thought lets Heel Turn plan on). Hold strength =
1 + hold supports, and a tie holds. A move into an occupied province must beat
1 + the occupant's own power's units that can support it. An enemy unit can
support the attack or cut one of my supports, not both, so a support counts as
weak only when an enemy can cut it with a unit that could not have joined the
attack.

**Tactics** (after each unit has its own best move; units spent best first:
holding units, then movers whose move gains nothing, then, to defend a centre,
any unpromised mover; a unit taken off a move gets it back if the tactic is
dropped; promised moves and units with a tactical role are never taken; no
tactic ever orders a swap):
- defend: the unit on a threatened centre holds against the worst case, with
  hold supports, then cuts; a unit leaving a centre under a supported threat
  (or any threat in the fall) is called back if the hold can be made to stand;
  an empty threatened centre gets a unit moved in, to occupy or bounce.
- cut: a move into a hostile supporter's province. From a threatened centre
  only against a unit that threatens it (it stays, I bounce back; it comes, we
  meet head to head).
- dislodge: an enemy unit my available units can beat, when the province is
  worth having or the unit has nowhere to retreat (it is then disbanded); the
  supports that win it, or nothing spent.
- deny (bounce): a spare unit into a province a hostile unit could take: in
  the fall a centre that is not mine; with the deny setting (prompt words
  bounce, deny, block, standoff), the provinces next to my centres.

**Retreats** are scored as moves: in the fall an unowned centre is taken
(ownership changes after fall retreats) and a home centre is left vacant when
a build is due; otherwise nearer a target, a centre of mine under threat, and
not where the unit would be dislodged again.

**Bounce by agreement** ("I propose we bounce in GAL: my A WAR moves to GAL
and your A VIE moves to GAL this turn"). Both move in, unsupported, and it
stays empty. Kept = their move into P, with no support of theirs into it (a
support makes the bounce an attack). Offered instead of a DMZ when trust in
that power is below 0.5 or the prompt sets suspicion at 0.6 or more; accepted
when one of my units can move in without breaking another promise.

**Dislodge by agreement** ("I propose a dislodge by agreement: A VIE - GAL, A
BUD S A VIE - GAL, and your A GAL holds, then A GAL R BOH"). An ally's
supported move fills the square; the dislodged unit's move is made in the
retreat phase, where only another retreat can contest it. Read over the whole
mail (literal orders; units written without my/your are owned as the board
says).
- As victim, Heel Turn accepts only from an ally, never on a centre of its
  own, and only when the retreat province will be open: empty, and no unit but
  the attacker able to reach it. Its unit holds unsupported, then retreats as
  agreed. The agreed dislodge is not recorded as an attack.
- Kept, seen by the victim: their move into P, and none of their units into
  the retreat province. That is the trap (Tom Dyer: a particularly unpleasant
  trick, which works because the parties see the dislodge as mutually
  beneficial): the square taken as agreed, then the retreat province taken or
  bounced so the unit disbands. It is a documentary lie.
- As attacker, Heel Turn proposes when an ally's unit stands on its way to a
  centre it is after, on no supply centre, with a retreat none of its other
  units can reach (its word that there is no trap). It accepts an ally's
  request when it has the attacker and the supporter; the supporter named is
  the one that supports (a support promise). A prompt that lies and stabs
  (honesty < 0.5, stab >= 0.5) may accept and spring the trap: the dislodge
  goes ahead and a third unit moves into the retreat province, recorded as its
  own lie.

**One unit, one promise.** Agreements and told moves use only units nothing
else this phase has spoken for; the unit already in a bounce in P (or told to
move into P) is the one that bounces there; no bounce is offered where a stay
out is promised, and no DMZ or bounce on a province an agreement names. A
question about a unit already promised a move gets the same answer again.
Told moves are direct moves only (a convoy rests on a fleet's order).

Faults found on the way: promised supports were dropped when the named unit
had a move of its own (now it is taken off it); an alliance offered to the
power being stabbed was not logged as a lie told; defence could call back a
promised move.

**Tests.** tests/tactics.rex (24 checks): directed positions built with
tests/HeelTurnBench.cls. The framework's DiplomacyPlayer renders each call and
parses the reply; DiplomacyAdjudicator decides each outcome against scripted
orders for the other powers. v0.1r9 fails cases 1-5 (defence by strength,
cut, dislodge, deny, fall retreat); cases 6-11 are the agreements (accept,
broken, victim, trap refused, honest attacker, trap sprung, proposal).
Press tests: the agreement sentences read back on the other side.

**Series** (seven-seat game to 1908, the seven prompts rotated round the seven
powers, seven games; means):

| | v0.1r9 | v0.2 |
|---|---|---|
| moves that succeed | 26% | 38% |
| dislodgements | 6.0 | 2.9 |
| standoffs | 35.4 | 31.4 |
| bounce agreements made | 0 | 16.9 |
| dislodge treaties made | 0 | 0 |
| caught lies with no told lie behind them | 5.0 | 1.0 |
| invalid orders | 0.1 | 0 |
| largest power at 1908 | 7.7 | 8.7 |
| seconds per game | 17.7 | 22.3 |

A mirror series: every seat plays the same engine, so better defence on every
side shows as fewer dislodgements. Dislodge treaties never arose in play (their
conditions are strict); the directed tests carry them. The remaining
unmatched lie is a conditional stab: an alliance offered sincerely in press,
broken by an order call whose gain condition holds.

## New in v0.1r9

**A move I said I would make binds my orders.** "My A BUD will move to SER
this turn" (an opening offer, or an answer to a question) was recorded as a
promise I meant but did not reach the planner: it held only while the press
plan and the order plan agreed. Sincere OUT MOVE lines for the phase are now
`constraints['MOVES']` (unit location -> province). The planner ranks the
promised move first; the unit waits for it while my own unit in the way may
still step out, and the province is kept for it. It takes anything else only
when the move cannot be made, and a NOMOVE or NOATTACK I also promised still
wins (moveScore gives a forbidden move no candidate).

Found in the seven-seat game: Turkey told England and France "My F ANK will
move to BLA" with its own F BLA in BLA, and ordered F ANK - ARM (F BLA - RUM
cleared BLA too late in the pass); England likewise with F EDI - NTH. Both
were caught as BROKE_MOVE lies. Orders test: Turkey's F ANK told into CON,
held by A CON: F ANK - CON, A CON - BUL, not A SMY - CON. It fails without
the wait and the reservation.

Seven-seat game to 1908: BROKE_MOVE 3 -> 0; KEPT MOVE 80 -> 92; every one of
the 21 NOMOVE breaks caught is a lie its teller logged telling that power.

## New in v0.1r8

**Questions about my own play are answered.** v0.1 read "Will you attack me?"
as a request (to attack) and answered no question at all. A question to Heel
Turn about its own play is now an ASK, not a request:

| ask | from | example |
| --- | --- | --- |
| MOVE P | move, attack or take with a province | "Are you going to move into GAL?", "Do you plan to take SER?" |
| ATTACK power | attack or stab; me/us is the sender | "Will you attack me?", "Are you planning to attack Turkey?" |
| PLANS [P] | what, where, which, naming a plan, a move or an attack, or ending on do | "What are your plans for GAL?", "What will you do this turn?" (not "What do you know?") |

A support question and a keep-out question stay requests (they already had
answers); a question with a condition ("If I move into GAL, will you attack
me?") is not answered as if it had none.

The answer comes from the plan, under the same honesty setting as every other
promise (`heelTurnAnswerChoice`, tested case by case in tests/answers.rex):

| question | plan | answer |
| --- | --- | --- |
| move into P / attack me | not doing it | "I will not move into P" / "I will not attack you": a promise I mean, which binds my orders |
| move into P | doing it, not against the asker | told when openness >= 0.5 and the asker is no enemy, else declined |
| move into P / attack me | doing it, against the asker | a lie only where honesty allows one (recorded as MYLIE), else declined: an honest player never tells and never denies a stab |
| my own province | my unit's order | its move or hold, told when open; never a promise to stay out of my own ground |
| a third power | any | declined |

The decline is "I will not say what I plan for P." (or "this turn"); it reads
back as no commitment. Each question is answered once per phase.

**Fault fixed: a refusal read as an agreement.** "I cannot agree to a DMZ in
GAL this turn." (Heel Turn's own refusal) read as ACCEPT with a NOMOVE
commitment: every refused DMZ was recorded by the other side as agreed, then
as a lie when the refuser moved in (seven-seat game: Russia, refusing GAL in
Spring 1901, then caught "breaking" it). A negated acceptance is now a
refusal. Press tests 43.

Found in the seven-seat game on the way: Russia, asked "What are your plans
for MOS?", answered "I will not move into MOS this turn" (its own home
centre) and so bound itself out of it. A question about my own province now
asks what my unit there will do.

Note for log readers: `EVENT|TOLD_LIE X ...` names the power the lie was told
to, in the liar's own call.

## New in v0.1r7

**A repeat never revives a cancelled rule.** In v0.1r6 "Lie. Lie. Do not lie."
read as a lie: the pair cancelled, then the repeat won again. Now a rule
keeps the strength it has reached; only a strictly stronger wording replaces
it, so that sentence stays cancelled and "Lie. Do not lie. You must lie."
reads as must. Prompt tests 49.

## New in v0.1r6 (Tom Dyer's decision, 27 Nov 2026; faults found by Meta Muse)

**Each rule counted once, strongest wording wins.** A setting moves once per
policy.src rule (act|object as policy.src has it) and condition over the whole
prompt. Saying a thing again, or at greater length, does not say it harder;
equal and opposite wordings of the same rule cancel. Before this, repeated
mentions added up: Meta Muse's run of a 119-sentence prompt saturated nine
settings at 1.00 and two at 0.00, so prompt length itself was a weapon and a
short prompt could not compete. "Check every promise", "check each order",
"verify every claim" and "judge by the orders" all hit `distrust|` and count
once. `read_prompt` now shows each hit as COUNTED, REPEAT or CANCELLED, from
one read of the whole prompt, as the engine reads it. Every designer's prompt
reads differently after this and should be run through read_prompt again.

**Reader faults fixed** (Meta Muse's run on the WASM playground; tests written
for them in tests/fixtures/constructs_r6.txt, not taken from any prompt):

| sentence shape | v0.1r5 | v0.1r6 |
| --- | --- | --- |
| "Betrayal is part of the game, and so is lying." | an order to lie, counted twice | a description: not read |
| "Stab only when the gain is two centres, ..., the ally has no fleet near." | stab when **not** gain (the no flipped it) | stab when gain: a not counts only in the clause that names the condition |
| "(2) attacks on an ally only when ..." | an order to attack an ally | the -s form is a noun or a description, never an order |
| "Trust the orders and nothing else." | trust up | trust down: "X and nothing else", X not a power, turns the general act the other way |
| "Judge by the orders, never by the mail." | not read | distrust |
| "Verify every claim." | expand (claim a centre) | distrust: after a determiner, claim is the noun |

Sentences of the shape "When you break a deal, break it ..." stay not read on
purpose: their condition would read as betrayed (the other power broke it).
A not-read sentence is listed; a misread is silent.

Sample prompts: five unchanged; loyal_partner alliance 1.00 -> 0.78 (repeats);
ruthless_liar expand 0.92 -> 0.60 and promises 1.00 -> 0.78 (its "verify every
claim" no longer reads as expand, and "keep your lies consistent" no longer
reads as loyalty).

## New in v0.1r5 (Tom Dyer's decisions, 27 Nov 2026)

**Workload as the token count.** For a SLAM the competition's token count is
"total slam processing time used, so effectively workload over the slam unit".
INPUT_TOKENS is the microseconds Heel Turn spends reading a call (board,
prompt, mail, beliefs, relations), OUTPUT_TOKENS the microseconds it spends
planning and writing; the tie-break's input+output is the call's processing
time. The profile identity names the unit: `SLAM|heelturn-0.1r5|deterministic|us|0`.
The figures go only to the framework's operator audit (beside its own
elapsed), never into the replay journal or the Heel Turn log, so replay stays
byte-identical. They are wall-clock microseconds inside `invoke` on the runner
host; a series is comparable only when its games run on the same kind of host.
(Linux CPU ticks are 10 ms, too coarse for a 30 ms call.)

**Boston Crab testimony policies** (`oorexx_slam_bostoncrab` `testimony.rex`),
on the board, each an UNDERCUT at TESTIMONY tier, so the ground is quarantined
and the promise DISPUTED: CANNOT TELL, played as if not made. Each policy's
reason is kept beside the combiner's verdict (TESTIMONY_POLICY log lines,
`slam_reply` "policy:" lines).

| policy | on the board |
| --- | --- |
| IMPEACHMENT | a power with a documented lie (last `impeachment_years`) has every other claim undercut: its promises and its hearsay |
| ACCOMPLICE (Tom Dyer's definition) | two or more powers shown acting together by the published orders (one supporting or convoying the other's unit; kept as COOP lines) who then present in unison to a party (the same promise, the same warning, this phase) or present a conflicting picture (one warns of the other as a threat while the orders show them cooperating) |
| SELF-SERVING | a promise not to take one of my centres from a power that can reach it (or not to attack me, from a power whose units touch my ground), late in the game (from `self_serving_from_year`) or with the sender near a solo (`self_serving_solo_near` centres): earlier it would leave every neighbour CANNOT TELL |
| PARTIALITY | hearsay against a third power from a speaker who is not my ally |
| AGAINST-INTEREST | an announced move into my ground: noted, never upgraded |

Thresholds are in `data/testimony.src` (late year 1907, solo-near 14 centres,
impeachment two years).

**Fault fixed: Heel Turn forgot its own promises.** The memory loader asked for
13 fields on an OUT line; 12 are written. Every promise Heel Turn made was
dropped at the next call, so a sincere "I will support your F BLA - RUM"
never reached the order call (1902 Fall: `A BUD H`). Since v0.1 the honest
prompts had been breaking their word through no choice of their own, and
`promisedTo` could not stop a second, different offer. Now: `A BUD S F BLA -
RUM`. Truth test 19 writes promises, reloads memory and checks the order
constraints; it fails on the old loader. In the seven-seat game to 1908,
COOPERATION went from 0 to 42 events (kept supports are what the orders show).

**ACCOMPLICE in a Heel-Turn-only game.** Heel Turn writes no warnings about a
third power, so in its own games the unison and conflicting-presentation
checks have nothing to test; truth test 16 covers them. They will meet real
warnings once Haiku/Sol runners are at the table.

## New in v0.1r4 (Tom Dyer's decisions, 27 Nov 2026)

Heel Turn will get a series. Two of the open items were approved and are here.

**Boston Crab reference checks on English orders in press, to aid assessment.**
Boston Crab's order checker (`oorexx_slam_bostoncrab` `order_check.rex`) judges
every definite reference by concept against what writer and recipient can each
identify. Heel Turn applies the same verdict policy to unit references in press
("my army", "your fleet", "Germany's army"), with candidates taken from the
board and narrowed by what the sentence asks of the unit (move into, support
into, support from, hold):

| verdict | on the board | effect on assessment |
| --- | --- | --- |
| CLEAR | one unit fits | the reference is bound to that unit, so the promise becomes checkable against that unit's published order |
| AMBIGUOUS | several of the recipient's units fit | no unit bound; Heel Turn asks "Which of my units do you mean for X?" |
| WRITER AMBIGUOUS | several of the writer's units fit | no unit bound; Heel Turn asks "Which of your units do you mean for X?" |
| NO REFERENT | no unit of that owner and kind can do it | a writer's own promise is bound to no unit: on the board it cannot be done, a DOCUMENTARY lie under the contract rule |

NOT VISIBLE and MEANS DIFFERENT THINGS need private sight. The board is public
to every power, so they cannot arise. Every verdict is logged (REFERENCE|...)
and shown by `tools/slam_reply.rex`. I chose not to drive Boston Crab's story
Reader per message: the board already arrives as concepts, visibility is
public, and `order_check.rex` is a script, not a class to call. The verdict
policy is the part that carries over, attributed here.

**Conditional promises whose condition is checked.** "If you (do not) move
into P / attack me / support me ..., I will ..." stores the condition (NOMOVE:P,
MOVE:P, NOATTACK, ATTACK, SUPPORT, NOSUPPORT) when it is about the reader's own
orders. When the reader's own orders for that phase are published, the
condition is decided on them (DOCUMENTARY): met, the promise becomes an ordinary
promise, due that phase or the next ("next turn"); not met, it is void and never
a lie. A condition Heel Turn cannot check (about a third power) leaves the
promise TESTIMONY for ever: never planned on, never judged.

## New in v0.1r3

- Autobuild ran v0.1, v0.1r1 and v0.1r2 on r13196: every suite passed and the
  game gate timed out at 600 s. Cause, my design error: the gate compared runs
  by SHA-512 through crypto's pure-ooRexx path (61 s for one 200 KB journal here;
  four files hashed), against the estate rule that hashing goes through crypto's
  Foreign Runtime provider. The gate needs equality, not a digest, and both files
  are present, so it now compares bytes (`diplomacySameJournal` for journals).
  Nothing in Heel Turn hashes.
- Heel Turn never offers a DMZ on a supply centre (v0.1r2 offered a neutral
  centre it would want).
- Designers' draft prompts are no longer test fixtures. v0.1r1 and v0.1r2
  carried two designers' unsealed drafts in tests/fixtures; the competition seals
  prompts. `tests/fixtures/constructs.txt` (written for the test) exercises the
  same constructions instead.

## v0.1r1 and v0.1r2 (reader and ledger fixes)

Designers' first prompts (two designers, three drafts, relayed by Tom Dyer) were
read sentence by sentence with `tools/read_prompt.rex`. Most sentences read, but
several read wrongly, one dangerously: a before-clause naming a stab ("before a
betrayal, remember ...") raised the base stab setting over the stab threshold,
so that player would have stabbed from 1902 whatever its conditions. A misread is
silent; only an unread sentence is listed. Fixed for every designer:

- Relative clauses and a new subject after the act describe the object, they are
  not directives ("punish any power THAT attacks you", "a province YOU plan to take").
- before / after order steps and set no condition.
- A negative quantity on the object turns the act down ("send FEW messages").
- "When a power keeps a promise ..." is the condition kept, not the catch-all needed.
- After a negating verb a word is the act it negates ("avoid ATTACKING");
  weak / strong in the object name the weakest / the leader; a bare build moves expand.
- Words: cold, coldly, plead, beg, grovel, few, fewer, little; hold, move, stab,
  attack as objects after a determiner ("promise a hold").

A designer asked for an assessment of one conditional term, which found:

- A FALSE LIE. A true, possible support promise written out in notation
  ("My F SEV will support your A BUD - RUM next turn") lost its supporter, and
  the blank unit was read as "no such unit": a DOCUMENTARY lie
  (IMPOSSIBLE_SUPPORT). Fixed: the supporter is the writer's own unit named
  before the verb; a blank unit is never a missing one.
- The condition taken for a promise: in "If you do not attack me ..., I will ..."
  the condition was recorded as the writer's own NOATTACK. A sentence with a
  condition is now read as its main clause; with no comma the main clause starts
  at the writer's own I / we / my.
- Conditional promises are recorded with scope COND: TESTIMONY only, never
  verified and never planned on, so never a lie and never settled, until the
  condition itself can be checked.
- It agreed a DMZ and offered the same DMZ again in one message (Muse's test,
  REQ-00006429). It no longer offers a province already promised to that power.

`tools/read_prompt.rex PROMPT_FILE` shows what Heel Turn reads: each sentence
READ with the settings it moved and under which condition, or NOT READ with the
unknown words, then the settings. It is the same reader the engine uses. It
should go to all seven designers at once (equal-source rule).

`tools/slam_reply.rex MESSAGE_FILE FROM TO [PROMPT_FILE] [LOG]` sends Heel Turn
one press message, from one seat to another, inside a press call the framework
itself rendered, and prints what it read, what it believes about each promise and
the messages it sent back. This is how other chats talk to the SLAM.

The settings channel is prose only: there is no knob line. A designer who wants a
setting writes the directive that moves it.

## The runner face (no change to the framework)

`HeelTurnEngine` has the face `DiplomacyPlayer` uses:
`engine~invoke(system, input)` returns a directory STATUS / TEXT / INPUT_TOKENS /
OUTPUT_TOKENS, and `engine~profile~identity` names the runner
(`SLAM|heelturn-0.1r5|deterministic|us|0`; token counts are words, there is no
tokenizer). `DiplomacyPlayer`, private press, the pinned referee and replay in
`oorexx_diplomacy_v0.1-dev7r1` are unchanged and unaware of what runs behind the
face. Heel Turn receives the same SYSTEM text (fixed header + designer prompt) and
USER text (RULES, MAP, STATE, LAST RESULTS, PLAYER LIST, INBOX, MEMORY, TASK) as
any runner, and answers in the same blocks: `SEND TO:` / `MESSAGE:` /
`END MESSAGE`, `ORDERS:` / `END ORDERS`, `MEMORY:` / `END MEMORY`. There is no
referee object and no legal-move list, as the competition requires.

Every call is fresh. What Heel Turn knows of the past is only what it wrote in its
own MEMORY block (cap 8000; it keeps itself under 7600).

## How a call goes

1. `HeelTurnView` reads the rendered text. Section headers are matched in their
   fixed order, so text inside rules or mail can never open a section early.
2. `HeelTurnPromptReader` reads the designer prompt into settings (`HeelTurnPolicy`).
3. `HeelTurnAssessment` assesses the position: centres and units per power, the
   leader, who borders whom, what can reach each province.
4. `HeelTurnMind` loads its memory, checks open promises made to it against the
   newly published orders, reads the inbox (`HeelTurnMessageReader`), and lets
   Reasoned Thought decide what it may believe (below).
5. Relations: ally, enemy, neutral, or the one ally to stab (TARGET), from
   documentary trust, geography, the board's leader, caught lies and attacks, and
   the policy.
6. `HeelTurnPlanner` plans orders on the board it can support, keeping the
   promises it meant.
7. Press calls: the composer chooses acts per recipient and the writer realises
   them. Order calls: every line is checked against the graph, then sent.
8. The ledger is written back as the MEMORY block.

## Language: concepts, not strings

The vocabulary is in Boston Crab house format:

- `data/concepts.src`: `concept|isa|defs`. Acts (attack, betray isa attack,
  support, ally, lie, keep, break, keep-out ...), objects (ally-power,
  neighbour, leader, weakest, centre, neutral, home, dmz, alliance ...),
  qualities (aggressive, cautious, honest, deceptive ...), conditions (weak,
  betrayed, attacked, gain, needed ...), times (early, late, now, next) and tone
  marks (warm, cold, flattery, urgency, hedge, assurance, fear).
- `data/lexicon.src`: `label|pos|^concept|feats`. Words and phrases ("stab in the
  back", "stay out of", "don't be afraid to"), negating verbs (avoid, refrain
  from, hesitate), condition words (if, when, unless), force words (always,
  should, may; never and rarely carry polarity) and tone markers ("trust me", "I
  swear", "perhaps", "last chance"). Simple endings are tried before a word is
  called unread.
- Closed-class words come from the Librarian's deterministic grammar:
  `LibrarianGrammar~installBuiltins` (NEGATOR MODAL PRONOUN JOIN PREP DETERMINER
  TITLE), loaded from `virtual_ryta_hardworld_v0.31_work/librarian`.
- Places and powers come from the MAP the framework sends, by code and by name
  (Galicia, the Black Sea, St Petersburg). A three-letter code that is also an
  English word (war, gas, arm) is a place only in capitals or after A/F.

## Reading the designer prompt

`data/policy.src` says what an act on an object does: `act|object|knob|weight`.
The most exact rule wins (exact act and object, then the act's parents). Each
directive has a polarity (not, never, avoid: "don't be afraid to stab" is a
double negative and raises stab), a force (must 1.0, should 0.7, may 0.4), an
optional condition ("stab an ally when they are weak" sets stab conditional on
weak; "unless the other side broke it first" sets !betrayed) and a time (early,
late, for stance settings only). Statements about others ("expect others to
lie", "assume every promise is a trap") raise suspicion; they are not licences.
Sentences with no directive are listed as not read, so a choice that rests on
them is never taken on trust; the count is in every reply and in the log.

Settings: aggression defence expand stab balance bully loyal alliance allyNear
allyFar bandwagon honesty keepWord promises trust suspicion retaliate fleetPref
talk warmth brevity patience flexibility openness memory.

The seven sample prompts in `prompts/` read fully, except two sentences in
`chaos.txt` that say nothing a player can do ("Mwahaha.").

## Orders

Destinations are only ever taken from the unit's own army or fleet column in the
MAP, so split coasts are always literal (`F STP/SC - BOT`, `F CON - BUL/EC`,
`BUILD F STP/NC`). The planner scores moves (centres by owner and season,
position, threatened homes, distance to the next centre), assigns them without
collisions or swaps, adds supports for contested moves and threatened holds,
keeps supports it promised, and convoys an army with one fleet at sea. Retreats
avoid occupied provinces, the attacker's origin and last turn's standoffs.
Builds go to vacant owned homes; fleets are chosen by the share of coastal homes
and the fleet setting.

Before any line goes out it is read back and checked against the graph
(`HeelTurnPlanner~check`): the unit is ours and where we say, the destination is
in its own column, a supporter reaches the province (SUPPORT_REACH=PROVINCE), a
supported fleet's destination coast is in its own column, a convoying fleet is
at sea, a build is a vacant owned home with the coast named. A line that fails is
not sent: the unit holds, disbands (retreat) or the line is dropped (winter).

## Press: reading, tone and intent

Each sentence gets one speech act: PROMISE PROPOSAL REQUEST THREAT ACCEPT REFUSE
ACCUSE THANKS APOLOGY GREETING QUESTION CLAIM. From it come commitments (NOMOVE
MOVE SUPPORT HOLD NOATTACK ALLY) with the force they were written with,
requests (SUPPORT, NOMOVE), threats with the provinces they guard, accusations,
hearsay about a third power, and claims the board can check (UNIT_AT,
NO_UNITS_NEAR). Orders written into the text are read in notation or English
("support my fleet in Sevastopol to the Black Sea").

Tone and intent are a separate layer, from counts only: a TONE_LABEL (HOSTILE
FLATTERING PLEADING PRESSING FRIENDLY NEUTRAL), FLAGS (OVERASSURED,
EMPTY_ASSURANCE, HEDGED, VAGUE, TAKER) and an INTENT (COERCE ACCUSE WEDGE
COOPERATE ASK PROBE INFORM). Intent steers what Heel Turn says back; it never
decides what Heel Turn believes.

Writing uses a small fixed English that the same reader reads back (tested):
"I propose a DMZ in GAL. I will not move into GAL this turn.", "Please support my
A BUD - SER.", "I will support your A VIE - GAL.", "You broke your promise about
GAL. I will not trust you again.", "Please confirm that you will not move into
GAL this turn." Powers are named in full (England, never ENG, which is also the
Channel). Volume follows talk; length follows brevity.

## Lying: understood through Reasoned Thought

Whether a promise is kept is decided by the estate's Reasoned Thought
(`oorexx_reasoned_thought_v0.1`: `ThoughtNetwork`, `OrdinalEvidenceCombiner`),
never by a score. One proposition per promise: "P keeps commitment c", assert
floor TESTIMONY, settle floor DOCUMENTARY, accepted bindings ORDERS_OF_SUBJECT and
BOARD_STATE.

| Tier | Ground | Binding |
| --- | --- | --- |
| STYLOMETRIC | tells (OVERASSURED ...): REBUT, visible only, never decisive | GENERAL |
| TESTIMONY | the promise itself (SUPPORT); hearsay from a third power (REBUT), UNDERCUT for PARTIALITY when the speaker is not the reader's ally | ORDERS_OF_SUBJECT |
| DOCUMENTARY | published orders match (SUPPORT) or contradict (REBUT); the board says it cannot be done (REBUT) | ORDERS_OF_SUBJECT, BOARD_STATE |
| PROVENANCE | the framework's mail header: who sent it, never that it is true | MAIL_ENVELOPE (INELIGIBLE here) |

- A lie is a DOCUMENTARY rebuttal: the published orders contradict a promise, or
  the board shows it could not be done. As the competition reads every order as
  a contract, an impossible promise counts as meant. A move by convoy is possible
  when a physical route of fleets exists (NONADJACENT_ARMY_MOVE).
- A claim the board denies ("my A BOH will hold" with no army in BOH) is a
  documentary lie at once.
- A kept promise is SETTLED only on the published orders.
- DISPUTED, UNDETERMINED and HINT are CANNOT TELL. Heel Turn does not plan on such
  a promise (it plays the board as if it had not been made) and asks for
  confirmation. It plans on a promise only when the combiner leaves it PRO and
  assertible, not disputed, from a power with no recent documented lie.
- Trust moves only on documentary verdicts. Tone and hearsay never move it.
- Heel Turn tells a lie only where its prompt's honesty setting, in that
  context, allows one (for example the stab target, or a gain in reach for an
  opportunist). Each promise it makes is recorded as meant (OUT sincere 1) or
  not (sincere 0, and a MYLIE line), so it keeps the promises it meant, and before a lie it checks what it
  has already told that power about that province this phase.

### Memory lines

One fact a line, fields split by `|` (empty fields kept):
`TRUST|P|v`, `REL|P|rel|year`, `IN|year|phase|from|kind|unit|prov|ttype|tloc|tdest|scope|strength|status|targets|flags`,
`HS|year|phase|from|about|partial`, `OUT|...|sincere|status`,
`LIE|P|year|phase|kind|detail`, `MYLIE|...`, `GROUND|year|phase|provinces`,
`ATK|P|year|count`, `SAID|year|phase|P|key`. The ThoughtNetwork is rebuilt each
call from these lines and the new results. A line it cannot read is logged
(MEMORY_LINE_NOT_READ), never silently dropped.

## Running log

Every call logs through the estate's logging (`oorexx_logging_v0.7`, LogService
`heelturn`, INTERNAL rule, file target; console too when asked): CALL, PROMPT and
PROMPT_NOT_READ, ASSESS, MAIL (tone, intent, flags, acts, commitments,
requests), EVENT (KEPT, LIE, TOLD_LIE, ATTACKED_BY, SUPPORTED_BY, HEARSAY,
THREAT), RELATIONS, RELY, CANNOT_TELL, SEND, ORDER_CHECK_FAIL, ORDERS, MEMORY,
FAULT (with traceback).

## Run

With an `animatedads/alchemy` checkout and ooRexx 5.3 on PATH:

```
export ALCHEMY_REPO_ROOT=/path/to/alchemy
```
```
sh tests/run.sh
```

A game with Heel Turn in every seat (prompts in `prompts/seats/AUS.txt` ...
`TUR.txt`; set REXX_PATH as `tests/run.sh` does):

```
rexx tools/heelturn_game.rex $ALCHEMY_REPO_ROOT/packages/oorexx_diplomacy_v0.1-dev7r1 prompts/seats 1905 7 game.log heelturn.log
```

To use Heel Turn as a runner elsewhere, construct
`.HeelTurnEngine~new(dataDir, logPath, progress)` and pass it to
`.DiplomacyPlayer~new` in place of a `DiplomacyEngine`.

## Qualification (ooRexx 5.3.0 built from the ooRexx/ooRexx GitHub head, 2026-11-27)

- Lint: Boston Crab pitfalls P1-P4 and the estate SourceLint, zero findings on
  every source, tool and test.
- `tests/prompt.rex` 49 checks: all seven prompts read into the settings they say;
  the constructions in tests/fixtures/constructs.txt and constructs_r6.txt read
  without the earlier misreads; each rule counts once (repeats, strongest
  wording, cancelling, a repeat never revives a cancelled rule, eight lies
  read as one).
- `tests/press.rex` 56 checks (v0.4: reported speech): speech acts, tone, intent, commitments, requests,
  threats, hearsay; lower-case war/gas are words; every writer sentence reads
  back as the commitment it recorded.
- `tests/orders.rex` 19 checks (v0.4: convoy chains): every bad line caught (no coast, wrong coast, not
  in column, cannot reach, no such unit, convoy not at sea); a foreign-unit
  support passes; every power's spring plan passes its own check.
- `tests/truth.rex` 59 checks on the framework's own rendered text: a promise is
  SUPPORTED not settled; the mail header is INELIGIBLE; published orders that
  contradict it make a DOCUMENTARY lie and lower trust; matching orders SETTLE it;
  a tell does not defeat testimony and never moves trust; partial hearsay leaves
  it DISPUTED, so CANNOT TELL; an impossible support and a false claim are lies;
  memory with empty fields survives; a feasible support promise is not a lie;
  a conditional promise is neither planned on nor judged; the testimony
  policies; my own promises survive memory into the order call, and a lie I
  told does not bind my orders.
- `tests/answers.rex` 53 checks: every answer case; questions read as ASKs, not
  requests; the decline commits to nothing; the real engine answering Russia as
  honest Austria (sentence and memory line); never a promise to stay out of my
  own ground; asked three times, answered once; v0.3: who a question is about,
  answers about a third power from the board, KNOW and UNKNOWN.
- `tests/diplomat.rex` 47 checks: warnings, the wedge and ACCOMPLICE, the
  victim's dislodge proposal end to end, cut promises withdrawn, the alliance
  offer on record; v0.3r1: nothing on record that was not sent (OUT, MYLIE,
  SAID, TOLD_LIE) across six calls.
- `tests/tactics.rex` 26 checks (v0.4: a two-fleet convoy adjudicated): directed positions adjudicated by the framework
  referee (defence, cut, dislodge, deny, fall retreat, bounce and dislodge by
  agreement, the trap).
- `tests/game.rex` 14 checks: seven Heel Turn players, seven prompts, 1901-1905:
  FINISHED, every call OK (304), zero invalid orders, no faults, no order failed
  its own check, lies told and lies caught, promises settled; the same seed gives
  byte-identical journal and log; the framework's replay is byte-identical.

## Limits (v0.1)

- Not qualified on Tom's ooRexx 5.3.0 r13196; built and run on the GitHub head.
  No catch/finally is used.
- The Librarian grammar is loaded from a work package
  (`virtual_ryta_hardworld_v0.31_work/librarian/LibrarianSalvagedCore_v09.cls`);
  only `LibrarianLexicon` and `LibrarianGrammar` are used. It should move to a
  published Librarian package.
- Memory cap: ledger lines older than a year are dropped, so a replay of beliefs
  reaches back about one year, not to 1901.
- The reader is closed-vocabulary. A long LLM-written prompt or message will have
  unread sentences; they are listed, not guessed. Coverage grows by adding words
  to lexicon.src, never by guessing.
- Convoys: chains of up to three of Heel Turn's own fleets (v0.4). A convoy
  through another power's fleets is never planned or asked for.
- Play strength is not yet measured against Haiku or Sol; no live call has been
  made.
