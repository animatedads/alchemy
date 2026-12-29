/* EffectsWords.cls -- the words of the models, what each means, and what is said about a finding.
 *  One line is: list | word of this API | word of the model | meaning. The words are those that the code of the models tests for.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-28. The models are by ChatGPT. */
::class EffectsWords public
::constant module_version "0.1-dev5"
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
