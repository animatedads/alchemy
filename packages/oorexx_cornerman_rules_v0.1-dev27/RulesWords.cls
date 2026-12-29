/* RulesWords.cls -- what an agent must know to build an endpoint: the calls in their order, every field, and an example that can be sent as it is.
 *  tests/unit_words.rex holds the fields against the code and plays the example. Why it is here: oorexx_cornerman_build_trial, where an agent had to find
 *  all this out from error messages. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2026-12-29. */
::class RulesWords public
::constant module_version "0.1-dev27"
::constant module_lastChanged "2026-12-29"
::method all class
  d = .directory~new; d["status"] = "DONE"; d["fields"] = self~fields; d["goodToKnow"] = .array~new; do t over .resources~goodToKnow; if t~strip \== "" then d["goodToKnow"]~append(t); end; d["example"] = self~example; return d
/* where | name | meaning */
::method fields class
  d = .directory~new; do t over .resources~fields; if t~strip == "" then iterate; parse var t k "|" n "|" m; if \d~hasIndex(k) then d[k] = .directory~new; d[k][n] = m; end; return d
/* the calls of the example, each with its tool and arguments; long texts are JSON text, as the tools take them */
::method example class
  a = .array~new; do t over .resources~example; if t~strip == "" then iterate; parse var t tool "|" args; c = .directory~new; c["tool"] = tool; w = .directory~new; do while args \== ""; parse var args k "=" v "|" args; w[k] = v; end; c["arguments"] = w; a~append(c); end; return a
::resource goodToKnow
The order: rule_put for each rule, endpoint_put, release (into dev), promote to live, promote to prod. describe and call show the result. rules.check, publish, list, select and decide are for a declaration in one piece. They do not make an endpoint that software can call.
Two rules that hold for the same case and say different things are a CONFLICT, and a release with a conflict does not go to live. Write the exception into the general rule too, for example: if amount >= 1000 and not (department = "IT" and amount < 5000) then approver -> MANAGER.
When the text of the user says nothing about a case, make no rule for it. The answer for that case is then GAP, release names the gap, and promote needs accept_gaps, which is for the user to give. With otherwise nothing is ever open: use it only when the user said what holds in all other cases.
When the user contradicts himself, make no rule for the cases in which he does, and tell him.
Keep the names of parameters and results that the user gave: his software sends them.
A price list or another table fits into one rule in the language DECISION-TABLE; rules.languages has its grammar. In a table text stands in quotation marks. A sentence needs none after the arrow.
Before prod the endpoint must say whether the decision is about a person: data. Ask the user, and never answer that for him.
::END
::resource fields
endpoint|endpoint|the name with which software calls it, such as roomFor
endpoint|title|a title for people
endpoint|parameters|a list of what software sends. See parameter
endpoint|returns|a list of what comes back, each with name, type and, best, values. Left out: permitted, with no, refer or yes
endpoint|groups|a list of the names of the groups of rules that it uses
endpoint|regions|places, when rules differ by region
endpoint|questions|what somebody else must answer, such as a model or a person
endpoint|lookups|names to look up, such as project("x").state
endpoint|derived|values worked out from parameters
endpoint|otherwise|an object: the result when no rule speaks. Only when the user said so
endpoint|gateway|only when calls are passed on to another API
endpoint|data|an object about people and data. See data
endpoint|public|an object with sites and results, only when a web page calls it without a key. Leave it out otherwise
parameter|name|one word, such as days
parameter|type|NUMBER, STRING, BOOLEAN, DATE or ROWS
parameter|values|for STRING: a list of the allowed words. Then any other word is refused and gaps can be found
parameter|min|for NUMBER or DATE: the least that is allowed
parameter|max|for NUMBER or DATE: the most that is allowed
parameter|whole|for NUMBER: true when only whole numbers are allowed
parameter|list|true when it is a list of such values. A rule then says: if tags has "red" then ...
parameter|columns|for ROWS, such as a basket: a list of columns, each with name and type. A column may also have default
parameter|ordered|for STRING with values: true when they run from low to high, so that a rule can say level >= "medium"
parameter|combine|for a value in returns: how rules are combined. LATEST when left out
parameter|title|a title for people
parameter|description|a note for people
parameter|unit|a note for people, such as GBP
parameter|required|true when a call without it is refused
rule|id|your own name for the rule
rule|title|a title for people: it comes back as the reason
rule|rule|a sentence: if CONDITION then RESULT -> VALUE. In a condition: = != < <= > >=, in ( ), not in ( ), and, or, not, brackets. Text in quotation marks. Lists: tags has "red", tags has any ("a","b"), tags has all ("a","b"), count(tags) > 3. Baskets: sum(basket.price * basket.quantity) >= 100, sum(basket.quantity where category = "WINE") > 6, count(basket where price > 50) > 0
rule|when|in place of rule: a condition. With then
rule|then|in place of rule: an object of result to value
rule|language|in place of rule: another language, see rules.languages. With definition, and output when it gives one result
rule|version|the version of that language
rule|definition|the text in that language
rule|output|the result that it gives
rule|map|names in that language to parameters
rule|source|where it stands: a law, a contract, house rule 3
rule|owner|who answers for it
rule|from|the first day on which it holds, YYYY-MM-DD. For a change on a date make two rules: one with until, one with from
rule|until|the last day on which it holds
rule|regions|only there
rule|exceptRegions|not there
rule|applies|a condition for the whole rule
rule|priority|a number, only with combine PRIORITY
rule|mandatory|true when other rules may not set it aside
data|about|NOBODY when it is about things or companies only. PEOPLE when it is about a person: then all that follows is asked too
data|effect|SIGNIFICANT when it changes somebody's legal position or matters as much to him (credit, a job, housing), else MINOR
data|decides|MACHINE, or PERSON when somebody looks at each case before anything happens and can decide otherwise
data|law|a list of UK and EU: where the people are
data|basis|CONTRACT, LAW, EXPLICIT_CONSENT, CONSENT, VITAL_INTERESTS, PUBLIC_TASK, LEGITIMATE_INTERESTS or RECOGNISED_INTERESTS
data|condition|only for special data: EXPLICIT_CONSENT or PUBLIC_INTEREST
data|purpose|one sentence, which people will read
data|contact|where people can object and get a person. Needed when a machine decides something significant
data|keepDays|for how many days you keep the receipts
data|fields|an object: each parameter to NONE (not about the person), PERSONAL, SPECIAL (health, origin, religion and such) or CRIMINAL
data|children|true or false: can it be about children
data|withhold|a list of ids of rules that are not told as a reason
::END
::resource example
rules.rule_put|group=rooms|rule={"id":"large","title":"Ten people or more need the hall","rule":"if people >= 10 then room -> HALL"}
rules.rule_put|group=rooms|rule={"id":"small","title":"Fewer than ten, no video","rule":"if people < 10 and video = false then room -> OFFICE"}
rules.rule_put|group=rooms|rule={"id":"video","title":"Fewer than ten with video","rule":"if people < 10 and video = true then room -> STUDIO"}
rules.endpoint_put|definition={"endpoint":"roomFor","title":"Which room for a meeting","parameters":[{"name":"people","type":"NUMBER","min":1,"max":200,"whole":true},{"name":"video","type":"BOOLEAN"}],"returns":[{"name":"room","type":"STRING","values":["OFFICE","STUDIO","HALL"]}],"groups":["rooms"],"data":{"about":"NOBODY"}}
rules.release|endpoint=roomFor
rules.promote|endpoint=roomFor|to=live
rules.promote|endpoint=roomFor|to=prod
rules.call|endpoint=roomFor|parameters={"people":4,"video":true}
::END
