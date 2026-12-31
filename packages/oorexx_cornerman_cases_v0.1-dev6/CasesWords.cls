/* CasesWords.cls -- the words of a policy, and two policies that can be sent as they are. Examples, no law and nobody's real way of working.
 *  Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::class CasesWords public
::constant module_version "0.1-dev6"
::constant module_lastChanged "2026-12-29"
::constant role "The role is what the caller says. Your own system must know who its people are and which role each one has."
::method means class
  d = .directory~new; do t over .resources~words; if t~strip == "" then iterate; parse var t l "|" w "|" m; if \d~hasIndex(l) then d[l] = .directory~new; d[l][w] = m; end; return d
::method examples class
  d = .directory~new; n = ""; do t over .resources~examples; if t~left(1) == "=" then do; n = t~substr(2)~strip; d[n] = ""; iterate; end; if n \== "" then d[n] = d[n] || t~strip; end; return d
::resource words
policy|name|the name of the policy, a code
policy|title|a title for people
policy|opens|how a case opens: kind, by (a role), state, priority, secrecy, owner (a role). state is needed
policy|attach|what may be attached: kind, state, what, sort, by (a role); allow false forbids
policy|steps|the steps: kind, from, do, to, by (a role), needs (a list of what and sort). do and to are needed
policy|views|who sees what: kind, role, upTo (a secrecy), above SHELL (the role learns that there is a case) or HIDE (nothing)
policy|deadlines|what runs by itself: kind, starts (a state; left out means the opening), stops (states), within, unit, owner (a role). The end of a case stops it too
policy|promises|who may do what with a promise: kind, what, do, by (a role), within, unit; allow false forbids. do is needed
policy|reminders|who is reminded when: kind, about (DEADLINE or PROMISE), what (the id of a deadline, or what is promised), when (BEFORE or AFTER), count, unit (HOURS, DAYS, WORKDAYS), to (a role; left out means the role whose it is)
policy|calendar|workdays (MON to SUN; left out means MON to FRI) and holidays (days). The plugin knows no holidays itself
policy|ends|the states in which a case is finished
rule|left out|a field that is left out means any
rule|which wins|the most specific rule holds, then the smaller id. Kind counts most, then state, then the thing, then the role
unit|HOURS|to the second
unit|DAYS|until the end of that day in UTC. The day of the start is not counted
unit|WORKDAYS|the same, and only the working days of the calendar count
unit|MONTHS|until the end of the day with the same number, or of the last day of the month
promise|MAKE|cases.promise: what, owner, ownerRole, and due (a day, or a moment in UTC) or within and unit, which the calendar of the policy turns into a day
promise|KEEP|it was done. After its time it is KEPT_LATE
promise|MOVE|another date. The first one stays visible as firstDue, with how often it was moved
promise|CANCEL|it is not to be done any more
secrecy|PUBLIC|anybody
secrecy|CUSTOMER|the customer too
secrecy|INTERNAL|everybody who works on cases
secrecy|RESTRICTED|few roles
secrecy|SECRET|as few as possible
priority|LOW|
priority|NORMAL|
priority|HIGH|
priority|URGENT|
standing|REFERENCE|a pointer to something in another system
standing|OBSERVATION|something seen or said, not a decision
standing|ASSESSMENT|somebody's judgement
standing|DECISION|a decision by somebody who may decide it
what|SUBJECT|who or what the case is about. A case can be found by system and ref of its SUBJECT
status|MOVED|the step was taken
status|MISSING|the step is the right one, and something must be attached first
status|OTHER_ROLE|the policy leaves the step to another role
status|FORBIDDEN|a rule forbids it, or it lies too far ahead for the rule: then latest says how far it may
status|RUNNING|the deadline has not passed
status|OVERDUE|the time has passed, and it is still open
status|MET|the deadline was stopped in time
status|MISSED|it was stopped too late
status|OPEN|the promise is to be kept
status|KEPT|it was kept in time
status|KEPT_LATE|it was kept after its time
status|CANCELLED|it was withdrawn
status|NO_RULE|the policy does not say. Nothing was changed
status|RESTRICTED|there is such a case, and this role may know no more
::END
::resource examples
=COMPLAINTS
{"name":"COMPLAINTS","title":"Complaints of customers","ends":["CLOSED","WITHDRAWN"],
"opens":[{"id":"open","kind":"COMPLAINT","state":"NEW","priority":"HIGH","secrecy":"INTERNAL","owner":"COMPLAINTS"}],
"attach":[{"id":"anything"},{"id":"no-answer-by-service","what":"ANSWER","by":"SERVICE","allow":false}],
"steps":[{"id":"take","from":"NEW","do":"TAKE_UP","to":"LOOKING","by":"COMPLAINTS","needs":[{"what":"SUBJECT"},{"what":"CONVERSATION"}]},
{"id":"judge","from":"LOOKING","do":"JUDGE","to":"JUDGED","by":"COMPLAINTS","needs":[{"what":"ASSESSMENT"}]},
{"id":"put-right","from":"JUDGED","do":"PUT_RIGHT","to":"LOOKING","by":"COMPLAINTS"},
{"id":"answer","from":"JUDGED","do":"CLOSE","to":"CLOSED","by":"COMPLAINTS","needs":[{"what":"ANSWER","sort":"SENT"}]},
{"id":"withdraw-new","from":"NEW","do":"WITHDRAW","to":"WITHDRAWN","needs":[{"what":"CONVERSATION","sort":"WITHDRAWAL"}]},
{"id":"withdraw","from":"LOOKING","do":"WITHDRAW","to":"WITHDRAWN","needs":[{"what":"CONVERSATION","sort":"WITHDRAWAL"}]}],
"views":[{"id":"staff","upTo":"INTERNAL","above":"SHELL"}],
"deadlines":[{"id":"taken-up","stops":["LOOKING"],"within":2,"unit":"WORKDAYS"},{"id":"answered","stops":["CLOSED"],"within":56,"unit":"DAYS"}],
"promises":[{"id":"call-back","what":"CALLBACK","do":"MAKE","within":5,"unit":"WORKDAYS"},{"id":"anything-else","do":"MAKE","by":"COMPLAINTS"},{"id":"keep","do":"KEEP"},{"id":"move","do":"MOVE","by":"COMPLAINTS","within":10,"unit":"WORKDAYS"},{"id":"cancel","do":"CANCEL","by":"COMPLAINTS"}],
"reminders":[{"id":"soon","about":"DEADLINE","what":"ANSWERED","when":"BEFORE","count":5,"unit":"WORKDAYS"},{"id":"late","about":"DEADLINE","when":"AFTER","count":0,"unit":"HOURS"},{"id":"call-today","about":"PROMISE","when":"BEFORE","count":0,"unit":"DAYS"},{"id":"call-late","about":"PROMISE","when":"AFTER","count":1,"unit":"WORKDAYS","to":"COMPLAINTS"}]}
=REFERRALS
{"name":"REFERRALS","title":"Questions that a specialist must decide","ends":["DONE"],
"opens":[{"id":"open","kind":"REFERRAL","state":"ASKED","secrecy":"INTERNAL","owner":"SPECIALIST"},{"id":"open-sensitive","kind":"SENSITIVE_REFERRAL","state":"ASKED","priority":"HIGH","secrecy":"RESTRICTED","owner":"SPECIALIST"}],
"attach":[{"id":"by-specialist","by":"SPECIALIST"},{"id":"by-service","kind":"REFERRAL","by":"SERVICE"},{"id":"decision-not-by-service","kind":"REFERRAL","what":"DECISION","by":"SERVICE","allow":false}],
"steps":[{"id":"look","from":"ASKED","do":"START","to":"LOOKING","by":"SPECIALIST"},{"id":"ask-back","from":"LOOKING","do":"ASK_BACK","to":"WAITING","by":"SPECIALIST"},{"id":"go-on","from":"WAITING","do":"GO_ON","to":"LOOKING","by":"SPECIALIST"},{"id":"decide","from":"LOOKING","do":"DECIDE","to":"DONE","by":"SPECIALIST","needs":[{"what":"DECISION"}]}],
"views":[{"id":"service","role":"SERVICE","upTo":"INTERNAL","above":"SHELL"},{"id":"specialist","role":"SPECIALIST","upTo":"RESTRICTED"},{"id":"nobody-else","upTo":"PUBLIC","above":"HIDE"}]}
::END
