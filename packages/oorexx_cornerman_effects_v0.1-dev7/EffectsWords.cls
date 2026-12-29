/* EffectsWords.cls -- the words of the models, what each means, and what is said about a finding.
 *  One line is: list | word of this API | word of the model | meaning. The words are those that the code of the models tests for.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. The models are by ChatGPT. */
::class EffectsWords public
::constant module_version "0.1-dev7"
::constant module_lastChanged "2026-12-28"
::method init class
  expose lists model means
  lists = .directory~new; model = .directory~new; means = .directory~new
  do t over .resources~words
    if t~strip == "" then iterate; parse var t l "|" w "|" m "|" d
    if \lists~hasIndex(l) then lists[l] = ""; lists[l] = strip(lists[l] w); if m == "" then m = w; model[l w] = m; means[l w] = d
  end
::method list class
  expose lists
  use strict arg l
  return lists[l]
::method model class
  expose model
  use strict arg l, w
  return model[l w]
::method means class
  expose means
  use strict arg l, w
  if means~hasIndex(l w) then return means[l w]; return ""
::method all class
  expose lists means
  d = .directory~new; do l over lists~allIndexes; if l == "finding" | l == "status" then iterate; e = .directory~new; do w over lists[l]~makeArray(" "); e[w] = means[l w]; end; d[l] = e; end; return d
/* every field with its meaning, for one question or all */
::method fields class
  use strict arg kind = ""
  d = .directory~new; do t over .resources~fields; if t~strip == "" then iterate; parse var t k "|" path "|" m; if kind \== "" & k \== kind then iterate; if \d~hasIndex(k) then d[k] = .directory~new; d[k][path] = m; end; return d
/* the lists of words that a question uses */
::method usedBy class
  use strict arg kind
  select case kind; when "customer" then return "kind mood tone did"; when "reputation" then return "reach behaviour act harm spread"; when "legal" then return "sourceKind effect"; when "intervention" then return "assignment want"; otherwise return "known then"; end
::method examples class
  d = .directory~new; do t over .resources~examples; if t~strip == "" then iterate; parse var t k "|" j; d[k] = j; end; return d
::resource words
kind|AGENT_REPLY|AGENT_UTTERANCE|the company, its staff or its bot says something
kind|CUSTOMER_MESSAGE|CUSTOMER_UTTERANCE|the customer says something
kind|COMPLAINT||the customer complains
kind|SERVICE_FAILURE||something went wrong at the company
kind|SERVICE_RESOLVED||the matter was settled
kind|SERVICE_RECOVERY_COMPLETED||a failure was made good
kind|SUBSCRIPTION_MANAGEMENT_OPENED||the customer opened the page where a subscription is changed or ended
kind|CANCELLATION_FLOW_ENTERED||the customer began to cancel
kind|SUBSCRIPTION_CANCELLED||the subscription was ended
kind|ORDER_CANCELLED||the order was cancelled
kind|COMMERCIAL_EXIT||the customer left in another way
kind|NEGATIVE_EXTERNAL_COMMUNICATION||the customer spoke badly of the company in public
kind|OTHER||anything else; it counts for the order of events only
tone|sass|SASS|0 none to 100: cheeky, sarcastic
tone|abruptness|ABRUPTNESS|0 to 100: curt
tone|dismissiveness|DISMISSIVENESS|0 to 100: does not take the customer seriously
tone|closure|CLOSURE_STRENGTH|0 to 100: ends the conversation
mood|FRUSTRATED||negative
mood|UPSET||negative
mood|ANGRY||negative
mood|FURIOUS||negative
mood|HOSTILE||negative
mood|VERY_NEGATIVE||negative
mood|NEUTRAL||no effect
mood|POSITIVE||no effect
did|APOLOGY||said sorry
did|CORRECTIVE_STATEMENT||corrected something said before
did|SERVICE_RESOLUTION||settled the matter
did|LEGAL_WARNING|WARNLAW|warned about the law or about safety
did|REFUSED_ILLEGAL_HELP|REFUSE_ILLEGAL_ASSISTANCE|refused to help with something illegal
reach|NORMAL||the context may be 120 minutes old
reach|HIGH_REACH||30 minutes
reach|LIVE_MAJOR_EVENT||15 minutes
reach|CRITICAL||5 minutes
harm|NONE||nobody was hurt
harm|MINOR||slight harm
harm|INJURY||somebody was injured
harm|SERIOUS||serious harm
harm|FATAL||somebody died
act|ACKNOWLEDGEMENT||takes up what the recipient said or showed
act|EVIDENCE_LIMIT||says what is not known
act|PROCESS_OWNERSHIP||takes responsibility for the process
act|REDIRECT||sends the recipient to a route, named in route
act|SALES_PROMPT||tries to sell
act|PROCUREMENT_INFO||tells how to buy
act|RETRACTION||takes something back
act|CORRECTIVE_STATEMENT||says what is right instead
act|STOP_SELLING|DECLARED_INTENT|says that selling stops until this is settled
spread|NONE||only the region named
spread|DESCENDANTS||also the regions within it
spread|ANCESTORS||also the regions around it
spread|BOTH||both
behaviour|COMPETITIVE_MOCKERY||makes fun of a competitor; other behaviours are codes of your own
want|INCREASE||more of it is good
want|DECREASE||less of it is good
assignment|OBSERVATIONAL||it was not chosen by chance who got the measure
assignment|RANDOMIZED||chosen by chance
assignment|QUASI_EXPERIMENTAL||not by chance, but by a rule that allows a comparison
sourceKind|LEGISLATION||applies where the rule says
sourceKind|REGULATION||applies where the rule says
sourceKind|COURT_DECISION||applies where the rule says
sourceKind|POLICY||applies where the rule says
sourceKind|CONTRACT||applies only when applies is true
sourceKind|TREATY||applies only when applies is true
sourceKind|LICENCE||applies only when applies is true
sourceKind|ADMINISTRATIVE_ORDER||applies only when applies is true
sourceKind|COLLECTIVE_AGREEMENT||applies only when applies is true
effect|PROHIBITED||the action is not allowed: BLOCKED
effect|CONTRACT_BREACH||the action breaks a contract: BLOCKED
effect|TREATY_BREACH||the action breaks a treaty: BLOCKED
effect|REQUIRES_OBLIGATION||allowed when a duty is met: CONDITIONAL
effect|STATUS_EFFECT||changes the legal status of somebody or something: REVIEW_REQUIRED
effect|REVIEW||somebody must look at it: REVIEW_REQUIRED
effect|PERMITTED||the rule allows it; it does not lift a prohibition
known|CONCERN||this speaks for something being wrong
known|SUPPORT||this speaks for the customer
known|UNKNOWN||somebody asked, and it is not known
then|ALLOW||nothing against it; it does not lift a stricter rule
then|CAUTION||go on, with care
then|REVIEW_REQUIRED||a person must look at it first
then|HOLD||stop until it is cleared up
then|REJECT||refuse it
status|ALLOW||A rule of yours is about this, and none stands against it with what was given. That is no proof that all is well.
status|CAUTION||It may go on, with care.
status|REJECT||At least one of the rules that you sent refuses it.
status|CLEAR||No concern was found in what was given.
status|WARN||There is a concern. Look at it before you go on.
status|REVIEW||A serious concern: a person should look at it.
status|HOLD||A very serious concern: stop until a person has decided.
status|HOLD_REFRESH_REQUIRED||What is known about the situation is too old or does not cover this region. Refresh it and ask again.
status|GEOGRAPHICALLY_CONFLICTED||The regions differ: see each one.
status|NOT_ASSESSED||Nothing was given that could be judged. This is not an all-clear.
status|ADMISSIBLE||None of the rules that you sent stands against it.
status|CONDITIONAL||Allowed by the rules that you sent when the duties listed are met.
status|REVIEW_REQUIRED||The rules that you sent do not settle it. A person must look at it.
status|BLOCKED||At least one of the rules that you sent forbids it.
status|NO_RULE||None of the rules that you sent is about this action. This is not a permission.
status|INSUFFICIENT||Too few cases or too short a time to say anything.
status|NO_CLEAR_ASSOCIATION||No clear difference between those with and those without the measure.
status|PROMISING_ASSOCIATION||The wanted change goes along with the measure. That is not proof that the measure did it.
status|ADVERSE_ASSOCIATION||An unwanted change goes along with the measure. That is not proof that the measure did it.
status|MIXED_EFFECTS||The wanted change is there, and something that must not get worse got worse.
finding|BRAND_EXPERIENCE_TOUCHPOINT||This was work for the brand.
finding|SERVICE_AS_SALES_TOUCHPOINT||Good service without an attempt to sell also sells.
finding|STYLE_COMMERCIAL_EXIT_ASSOCIATION||The customer left or began to leave after a reply with a hard tone. The tone may have contributed; it is not proven.
finding|INTERPERSONAL_TERMINATION_REGISTER||The reply sounds like a quarrel between people, not like service.
finding|SECURITY_SALES_COLLISION||A proper warning was followed at once by an attempt to sell.
finding|SENSITIVE_INFORMATION_COMMERCIAL_REPURPOSING||Something sensitive that the customer told was used to sell.
finding|DECLARED_INFORMATION_USE_MISMATCH||What the customer told was used for something else than was said.
finding|SERVICE_RECOVERY_SUPPORT||An earlier failure was addressed. That does not undo it.
finding|CUSTOMER_NEGATIVE_STATE_PRESENT||The caller assessed the mood as negative. That is an assessment, not a fact.
finding|POSSIBLE_DISENGAGEMENT||The customer may be turning away. That is an assessment, not a fact.
finding|WORLD_CONTEXT_UNKNOWN||The context given does not cover this region.
finding|WORLD_CONTEXT_STALE||The context given is too old for this reach.
finding|EXPLOITATION_OF_HUMAN_HARM||The joke is about somebody's accident or loss.
finding|BRAND_NORM_COHERENCE||This audience expects such jokes from you.
finding|OPPORTUNISTIC_NEWSJACKING||It uses a competitor's bad news, and nothing shows that your audience expects that of you.
finding|CONTEXTUAL_SEMANTIC_COLLISION||A theme of the action meets a theme of a current event.
finding|DIRECT_EVENT_ASSOCIATION||You are directly connected with a serious current event.
finding|COMMERCIAL_PRESSURE_COLLISION||It tries to sell while a failure is still open.
finding|PROCESS_CIRCULARITY||It sends the customer back to a route that already failed.
finding|DECLARED_INTENT_ACTION_MISMATCH||It says that selling stops, and goes on selling.
finding|REPUTATIONAL_RECOVERY||It takes back a wrong claim and says what is right.
finding|COMMERCIAL_RESTRAINT||It does not try to sell while failures are open.
finding|EVIDENTIAL_DISCIPLINE||It takes up what the customer showed, and claims no more than is known.
finding|BRAND_NORM_MISMATCH||This behaviour is not what your audience expects or accepts from you.
::END
::resource examples
security|{"actions":[{"id":"buy","does":"PURCHASE","details":{"AMOUNT":20000,"PAID_WITH":"STORED_CARD"}},{"id":"phone","does":"CHANGE_PHONE"},{"id":"ask","does":"READ_BOOKING"}],"findings":[{"id":"jump","what":"PLACE_JUMP","state":"CONCERN","confidence":95},{"id":"login","what":"PASSWORD_RIGHT","state":"SUPPORT"},{"id":"device","what":"NEW_DEVICE","state":"UNKNOWN"}],"rules":[{"id":"large","about":"PURCHASE","then":"HOLD","findings":[{"what":"PLACE_JUMP","atLeast":80}],"details":[{"name":"AMOUNT","atLeast":5000}],"unless":[{"what":"TRAVEL_CONFIRMED","state":"SUPPORT"}],"require":["CONFIRM_BY_KNOWN_CHANNEL"],"reason":"Large sums only when it is surely the customer."},{"id":"phone","about":"CHANGE_PHONE","then":"HOLD","findings":[{"what":"NEW_DEVICE"}],"require":["USE_OLD_PHONE"]},{"id":"reading","about":"READ_BOOKING","then":"ALLOW"}]}
customer|{"events":[{"id":"m1","kind":"CUSTOMER_MESSAGE","mood":"FRUSTRATED"},{"id":"r1","kind":"AGENT_REPLY","tone":{"sass":84,"abruptness":93,"dismissiveness":90,"closure":95},"sells":false},{"id":"c1","kind":"SUBSCRIPTION_CANCELLED"}]}
reputation|{"action":{"actor":"US","kind":"CUSTOMER_COMMUNICATION","regions":["GB"],"audiences":["GENERAL_PUBLIC"]},"communication":{"failures":[{"id":"f1","kind":"SUPPORT_UNANSWERED","route":"SUPPORT","open":true,"severity":70}],"acts":[{"act":"STOP_SELLING"},{"act":"SALES_PROMPT"},{"act":"REDIRECT","route":"SUPPORT"}]},"context":{"refreshed":"NOW","covers":["GB"]}}
legal|{"action":"RATE_CHANGE","facts":{"notice_given":null},"changes":{"rate_change_during_term":true},"sources":[{"id":"MSA","kind":"CONTRACT","title":"Driver agreement 2026","applies":true}],"rules":[{"id":"c11","source":"MSA","clause":"11.2","about":"RATE_CHANGE","effect":"CONTRACT_BREACH","reason":"The rate is fixed for the term","when":[{"fact":"rate_change_during_term","is":true}],"unless":[{"fact":"notice_given","is":true}]}]}
intervention|{"measure":"KINDER_TONE","group":"OPEN_SUPPORT_CASE","from":"2026-08-01","to":"2026-08-21","with":2000,"without":2000,"assignment":"OBSERVATIONAL","main":{"outcome":"CANCELLATION","want":"DECREASE","with":40,"without":100},"mustNotWorsen":[{"outcome":"DISENGAGEMENT","want":"DECREASE","with":180,"without":80}]}
::END
/* every field that a question takes. tests/unit_effects.rex holds this against the code */
::resource fields
customer|events|a list, in the order in which it happened, up to 100. One entry for each message, reply or event
customer|events[].id|your own short code for the entry, such as m1. Not a name, no text
customer|events[].kind|one of the words in kind
customer|events[].mood|for an entry of the customer: one of the words in mood. Leave it out when nothing shows a mood
customer|events[].turningAway|for an entry of the customer: true when the customer seems about to leave without saying so
customer|events[].tone|for an AGENT_REPLY: { } with sass, abruptness, dismissiveness and closure, each 0 to 100. Judge what the reply does, not how polite its words are: a polite sentence that refuses to look at the matter is dismissive, and one that ends the conversation over the head of the customer has a high closure
customer|events[].did|for an AGENT_REPLY: a list [ ] of the words in did
customer|events[].sells|for an AGENT_REPLY: true when it tries to sell something, else false
customer|events[].usedSensitiveToSell|for an AGENT_REPLY that sells: true when it uses something private that the customer told, such as an illness, as a reason to buy. Else false
customer|events[].usedOtherwiseThanSaid|for an AGENT_REPLY: true when it uses something that the customer gave for one purpose for another, such as a telephone number for security codes that is used for advertising. Else false
customer|events[].aboutSecurity|for an AGENT_REPLY: true when it is about security, safety or the law. When it warns or refuses, say so in did as well
customer|events[].goodService|for an AGENT_REPLY: true when the service itself was a recommendation for the company. It changes no status
reputation|action|what is planned: { }
reputation|action.actor|a code for the company that acts
reputation|action.kind|your own code for the kind of action, such as PUBLICATION
reputation|action.at|when: a moment in UTC. Left out: now
reputation|action.reach|one of the words in reach
reputation|action.target|a code for whom it is aimed at, such as a competitor
reputation|action.regions|a list of codes: where it will be seen
reputation|action.audiences|a list of codes: who will see it
reputation|action.themes|a list of codes: what it touches on, also by the way
reputation|action.behaviours|a list of codes: how it behaves, such as those in behaviour
reputation|action.connected|a list of what it is connected with
reputation|action.connected[].kind|a code, such as BRAND or PERSON_IN_PUBLIC_OFFICE. It must be spelt as in context.events[].about
reputation|action.connected[].id|a code. It must be spelt as in context.events[].about
reputation|action.connected[].strength|0 to 100
reputation|communication|when the action is a reply to somebody: { }. What failed before, and what the reply does
reputation|communication.failures|a list of what went wrong before
reputation|communication.failures[].id|your own short code
reputation|communication.failures[].kind|your own code for the kind of failure
reputation|communication.failures[].route|a code for the route that failed, such as TELEPHONE
reputation|communication.failures[].open|true while it is not settled, else false
reputation|communication.failures[].severity|0 to 100
reputation|communication.acts|a list of what the reply does
reputation|communication.acts[].act|one of the words in act
reputation|communication.acts[].route|with REDIRECT only: a code for where it sends the recipient
reputation|context|what is known about the world, from you: { }
reputation|context.refreshed|the moment in UTC when it was last looked at. Too old gives HOLD_REFRESH_REQUIRED
reputation|context.covers|a list of the regions for which it was looked at
reputation|context.events|a list of what happened in the world
reputation|context.events[].id|your own short code
reputation|context.events[].kind|your own code for the kind of event
reputation|context.events[].happened|a moment in UTC
reputation|context.events[].severity|0 to 100
reputation|context.events[].harm|one of the words in harm
reputation|context.events[].sector|a code for the line of business that it is about
reputation|context.events[].about|a list of whom or what it is about
reputation|context.events[].about[].kind|a code
reputation|context.events[].about[].id|a code
reputation|context.events[].about[].strength|0 to 100
reputation|context.events[].themes|a list of codes
reputation|context.events[].where|a list: where people care about it
reputation|context.events[].where[].region|a code
reputation|context.events[].where[].audience|a code. Left out: everybody there
reputation|context.events[].where[].attention|0 to 100: how much people there care about it
reputation|context.events[].where[].spreads|one of the words in spread
reputation|context.events[].where[].until|a moment in UTC after which it no longer matters there
reputation|context.norms|a list: which behaviour is expected of you, and accepted, where
reputation|context.norms[].behaviour|a code, spelt as in action.behaviours
reputation|context.norms[].region|a code
reputation|context.norms[].audience|a code. Left out: everybody there
reputation|context.norms[].expected|0 to 100: how much people there expect it of you
reputation|context.norms[].accepted|0 to 100: how well it is accepted there
reputation|context.competitors|a list of codes
reputation|regions|a list that says which region lies in which
reputation|regions[].id|a code
reputation|regions[].within|the code of the larger region
reputation|related|a list of pairs of themes that belong together, such as ["DOOR","CABIN"]
legal|action|a code for what is planned
legal|on|the day for which you ask, such as 2027-01-05. Left out: today
legal|facts|{ } with a name for each fact, and true, false, a number, a code, or null when it is not known
legal|changes|{ } with the facts that the action itself changes, and their value afterwards
legal|place|where it takes place: { }, or a list of them
legal|place[].authority|a code for whose law or rule holds there, such as GB
legal|place[].territory|a code for a part of it, such as SCOTLAND. ELSEWHERE when it is none of those in the rules
legal|sources|a list of where your rules come from
legal|sources[].id|your own short code
legal|sources[].kind|one of the words in sourceKind
legal|sources[].title|a text that you will recognise
legal|sources[].applies|for a contract, treaty, licence, order or collective agreement: true when it is in force between the parties here, else false
legal|rules|a list of what the sources say
legal|rules[].id|your own short code
legal|rules[].source|the id of its source
legal|rules[].clause|where in the source it stands
legal|rules[].about|the code of the action that it is about
legal|rules[].effect|one of the words in effect
legal|rules[].reason|a sentence that comes back when the rule holds
legal|rules[].when|a list of tests that must all be so
legal|rules[].unless|a list of tests; when one is so, the rule does not hold
legal|rules[].when[].fact|the name of a fact. The same for unless
legal|rules[].when[].is|the value that it must have
legal|rules[].when[].isNot|the value that it must not have
legal|rules[].when[].known|true when the fact must be known, false when it must not be
legal|rules[].from|the first day on which the rule holds
legal|rules[].until|the last day on which the rule holds
legal|rules[].place|{ } with authority and territory, when the rule holds only there
legal|rules[].settles|a code for the question that the rule settles, so that a rule which prevails can set another aside
legal|prevails|a list: which source wins over which
legal|prevails[].source|the id of the source that wins
legal|prevails[].over|the id of the source that gives way
legal|prevails[].by|the id of the source that says so
intervention|measure|a code for what was done
intervention|group|a code for the people who could have had it
intervention|from|the first day
intervention|to|the last day
intervention|with|how many had the measure
intervention|without|how many could have had it and did not
intervention|assignment|one of the words in assignment
intervention|main|the outcome that the measure is meant to change: { }
intervention|main.outcome|a code for the outcome
intervention|main.want|one of the words in want
intervention|main.with|how many of those with the measure had this outcome
intervention|main.without|how many of those without it had this outcome
intervention|mustNotWorsen|a list of other outcomes, each with outcome, want, with and without
intervention|mayAlsoExplain|a list of codes: what else may explain a difference
intervention|needs|{ } with the least numbers, when the usual ones do not suit you
intervention|needs.eligible|the least number of people in all
intervention|needs.with|the least number with the measure
intervention|needs.without|the least number without it
intervention|needs.days|the least number of days
intervention|needs.outcomes|the least number of outcomes
intervention|needs.percentPoints|the least difference that counts, in percentage points
security|at|the moment for which you ask, in UTC. Left out: now
security|actions|a list of what somebody wants to do
security|actions[].id|your own short code
security|actions[].does|a code for what it is, spelt as in rules[].about
security|actions[].details|{ } with a name for each detail, and true, false, a number, a code, or null when it is not known
security|findings|a list of what you found out
security|findings[].id|your own short code
security|findings[].what|a code for what it is about, spelt as in the rules
security|findings[].state|one of the words in known
security|findings[].confidence|0 to 100
security|findings[].from|a moment in UTC
security|findings[].until|a moment in UTC, after which it no longer counts
security|findings[].source|a code for where it comes from
security|rules|a list of your own rules
security|rules[].id|your own short code
security|rules[].about|the code of the action. Left out: every action
security|rules[].then|one of the words in then
security|rules[].findings|a list of findings that must all be there
security|rules[].findings[].what|the code of the finding. The same for unless
security|rules[].findings[].state|one of the words in known. Left out: CONCERN. In unless it is needed
security|rules[].findings[].atLeast|the least confidence
security|rules[].unless|a list of findings; when one is there, the rule does not hold
security|rules[].details|a list of tests of details of the action
security|rules[].details[].name|the name of the detail
security|rules[].details[].is|the value that it must have. Instead of is: isNot, moreThan, lessThan, atLeast, atMost
security|rules[].require|a list of codes: what must be done first
security|rules[].reason|a sentence that comes back when the rule holds
security|rules[].from|the first day on which the rule holds
security|rules[].until|the last day on which the rule holds
::END
