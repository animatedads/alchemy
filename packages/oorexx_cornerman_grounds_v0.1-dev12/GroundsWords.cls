/* GroundsWords.cls -- every allowed word with its meaning, every field, and examples that can be sent as they are.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-29. */
::class GroundsWords public
::constant module_version "0.1-dev12"
::constant module_lastChanged "2026-12-29"

::method table class private
  t = .directory~new
  /* classes of evidence, weakest first */
  t["STYLOMETRIC"] = "It looks or sounds like it: a resemblance or a hunch. The weakest class. Alone it is a HINT and may not be said as fact."
  t["TESTIMONY"] = "Somebody says so: a person, a note of a call, a model's answer."
  t["DOCUMENTARY"] = "A dated record or document says so."
  t["PROVENANCE"] = "A record whose origin is proven, by a signature or an unbroken chain of custody. The strongest class."
  /* kinds of evidence */
  t["SUPPORT"] = "The evidence speaks for the claim."
  t["REBUT"] = "The evidence speaks against the claim."
  t["UNDERCUT"] = "The evidence attacks the step from another piece of evidence to the claim, and says nothing on the claim itself. Example: the witness was not in the room."
  /* a claim */
  t["SETTLED"] = "The claim is supported by evidence of the class that settleAt asks for, or higher, and nothing as strong speaks against it."
  t["SUPPORTED"] = "The strongest evidence speaks for the claim, and it is strong enough to say so. It is not settled."
  t["REBUTTED"] = "The strongest evidence speaks against the claim. It may be said that the claim is false."
  t["DISPUTED"] = "Evidence of the same class speaks for and against. The claim may not be said either way. Ask for evidence of a higher class."
  t["HINT"] = "Something points one way, but it is below the class that sayAt asks for. It may not be said as fact."
  t["UNDETERMINED"] = "No evidence counts for or against the claim."
  t["TRUE"] = "holds: it may be said that the claim is true."
  t["FALSE"] = "holds: it may be said that the claim is false."
  t["OPEN"] = "holds: the claim may not be said either way."
  /* a piece of evidence */
  t["LIVE"] = "The evidence counts."
  t["DEFEATED"] = "Evidence of a higher class undercuts it. It does not count."
  t["INELIGIBLE"] = "It proves something else than the claim: its binding is not one that the claim accepts. It does not count."
  t["DUPLICATE"] = "The same source said the same before. A source counts once; the strongest of its pieces stays."
  /* a decision */
  t["STANDS"] = "Every claim under the decision may be said to be true, and each one that the decision needs settled is settled."
  t["FALLS"] = "At least one claim under the decision may not be said to be true. because names each one. Do not act on the decision before that is put right."
  t["CYCLE"] = "Decisions rest on each other in a circle. None of them stands."
  /* two readings */
  t["AGREE"] = "The two readings are the same in every piece of evidence."
  t["CONCLUSION_ONLY"] = "The evidence is read the same, and a claim still comes out differently."
  t["CATEGORISATION"] = "A piece of evidence has another class or binding in the two readings. Talk about what kind of evidence that piece is."
  t["STRUCTURE"] = "A piece of evidence is there for one side only, or speaks for something else, or in another direction, or comes from another source."
  t["WARRANT"] = "An accepted objection attacks the step from a piece of evidence to its claim. The readings differ on what follows from what."
  t["GENERAL"] = "The binding of evidence that proves the claim as it is said. Every claim accepts it."
  return t

::method all class
  return self~table

::method means class
  use strict arg word
  t = self~table
  if t~hasIndex(word) then return t[word]
  return ""

::method field class private
  use strict arg name, need, meaning
  f = .directory~new; f["name"] = name; f["needed"] = need; f["meaning"] = meaning
  return f

::method fields class
  d = .directory~new
  a = .array~new
  a~append(self~field("claims", "yes", "What is held to be true. A list; each entry has the fields of claim."))
  a~append(self~field("evidence", "no", "What speaks for or against a claim. A list; each entry has the fields of evidence."))
  a~append(self~field("decisions", "no", "What is done or planned because of the claims. A list; each entry has the fields of decision."))
  a~append(self~field("then", "for revise", "New evidence that came after the first state. Same fields as evidence."))
  a~append(self~field("withdraw", "for revise", "Ids of evidence that was taken back. Withdraw what undercuts it as well."))
  d["request"] = a
  a = .array~new
  a~append(self~field("id", "yes", "1 to 64 letters, digits, dots, hyphens or underscores. Claims and decisions share their ids."))
  a~append(self~field("says", "no", "The claim in words, for your own use. It is not read and not sent back."))
  a~append(self~field("sayAt", "no", "The weakest class of evidence with which the claim may be said. TESTIMONY when it is left out."))
  a~append(self~field("settleAt", "no", "The weakest class of evidence that settles the claim. Left out: nothing settles it."))
  a~append(self~field("accepts", "no", "Bindings of evidence that the claim accepts beside GENERAL, such as INVOICE or CALL_RECORDING. Your own names."))
  d["claim"] = a
  a = .array~new
  a~append(self~field("id", "yes", "As for a claim. Evidence has ids of its own."))
  a~append(self~field("claim", "yes", "The id of the claim that it is about."))
  a~append(self~field("kind", "yes", "SUPPORT, REBUT or UNDERCUT."))
  a~append(self~field("class", "yes", "STYLOMETRIC, TESTIMONY, DOCUMENTARY or PROVENANCE. You say which; nothing here checks the source."))
  a~append(self~field("source", "no", "Where it comes from, in your own words: the same text for the same source. One source counts once for a claim in one direction. Left out: each piece is a source of its own."))
  a~append(self~field("binds", "no", "What the evidence proves, when that is narrower than the claim. GENERAL when it is left out. A signed delivery note binds DELIVERY: it proves that the parcel came, and not that it was whole."))
  a~append(self~field("undercuts", "for UNDERCUT", "The id of the evidence whose step to the claim is attacked. It must be evidence for the same claim."))
  a~append(self~field("replaces", "no", "For SUPPORT or REBUT: ids of older pieces of the same claim whose place this piece takes, such as a new certificate in the place of a letter that said the old one did not cover the product. The older pieces leave the count and stay on record. This piece must be of the same class as each of them, or higher. Nothing here checks that it is about the same thing; you say so."))
  a~append(self~field("note", "no", "For your own use. It is not read and not sent back."))
  d["evidence"] = a
  a = .array~new
  a~append(self~field("id", "yes", "As for a claim."))
  a~append(self~field("says", "no", "The decision in words, for your own use."))
  a~append(self~field("restsOn", "yes", "Ids of the claims, or of other decisions, that must hold for this decision."))
  a~append(self~field("needsSettled", "no", "Ids from restsOn of claims that must be SETTLED, and not only SUPPORTED. For a step that cannot be undone."))
  d["decision"] = a
  a = .array~new
  a~append(self~field("claims[].status", "", "SETTLED, SUPPORTED, REBUTTED, DISPUTED, HINT or UNDETERMINED."))
  a~append(self~field("claims[].holds", "", "TRUE, FALSE or OPEN: what may be said."))
  a~append(self~field("claims[].wouldChange", "", "The weakest single new piece of evidence, from a new source and with binding GENERAL, that gives another status: add (SUPPORT or REBUT), class, gives. An empty list: no single piece changes it."))
  a~append(self~field("claims[].heldBackBy, without, hint", "", "There only when a claim is DISPUTED because a piece of its evidence is in dispute: the ids of those pieces, and what the claim would be without them. A piece in dispute holds the claim back even when new evidence came; take it back with withdraw if it is no longer relied on."))
  a~append(self~field("claims[].caution", "", "There only when the claim may be said on a resemblance alone, because the request set sayAt to STYLOMETRIC."))
  a~append(self~field("claims[].evidence", "", "Each piece with its state: LIVE, DEFEATED, DISPUTED, INELIGIBLE, DUPLICATE, REPLACED (with by) or MOOT, and why."))
  a~append(self~field("claims[].replaced", "", "There only when a piece of the claim was replaced: each with id and by, the id of the piece that took its place."))
  a~append(self~field("claims[].ifNewer", "", "There only when a claim is DISPUTED because evidence of the same class speaks for and against: a newer record can take the place of an older one with replaces."))
  a~append(self~field("noEffect", "", "For revise and grounds.add, there only when a new piece left the status of its claim as it was: id, claim, why and check. Read it before you answer: the news may be kept in a weaker class than it has."))
  a~append(self~field("decisions[].status", "", "STANDS or FALLS."))
  a~append(self~field("decisions[].because", "", "For FALLS: each claim or decision under it that does not hold, and why."))
  a~append(self~field("decisions[].fallsIf", "", "For STANDS: for each claim under it, the weakest new evidence against that claim that brings the decision down. This is how much the decision hangs on. Evidence that is taken back can bring it down too, and is not listed."))
  a~append(self~field("moved, fell, standAgain", "", "For revise: the claims whose status changed, the decisions that stood and fall now, and those that fell and stand now."))
  a~append(self~field("mark", "", "A short name for this answer. The same content gives the same mark, in any order. Nothing is kept."))
  d["answer"] = a
  a = .array~new
  a~append(self~field("claims, decisions", "claims yes", "As for weigh. Both readings are about the same claims and decisions."))
  a~append(self~field("a, b", "yes", "The two readings: a is yours, b is the other one. Each is an object with evidence (a list as for weigh) and, if you wish, by (a name)."))
  a~append(self~field("a.evidence[].id", "yes", "The same piece of evidence has the same id in a and in b. That is how the two are matched."))
  a~append(self~field("objections", "no", "A list of objections to the step from a piece of evidence to its claim: on (the id of the evidence), accepted (true or false), and if you wish reason and by. An objection that is not accepted changes nothing."))
  a~append(self~field("differsIn", "", "In the answer: AGREE, CONCLUSION_ONLY, CATEGORISATION, STRUCTURE or WARRANT."))
  a~append(self~field("classedDifferently, wiredDifferently, sourcedDifferently, onlyA, onlyB", "", "In the answer: the pieces of evidence that are not the same in both readings, by the way in which they differ."))
  a~append(self~field("claims[].turnsOn", "", "In the answer, for each claim that comes out differently: the single pieces that give b's status when a reads just that piece as b does. This is the piece to talk about. together true: no single piece does it."))
  a~append(self~field("sameOutcome", "", "In the answer: true when no claim and no decision comes out differently, whatever the differences in the evidence."))
  d["compare"] = a
  a = .array~new
  a~append(self~field("matter", "yes", "The name under which a state is kept: 1 to 64 letters, digits, dots, hyphens or underscores. One matter for one thing to decide, such as a refund or an order."))
  a~append(self~field("keep", "", "grounds.keep: matter, and claims, evidence and decisions as for weigh. Keeps the state and answers as weigh does. A name that is there is refused, unless replace is true."))
  a~append(self~field("add", "", "grounds.add: matter, and then (new evidence; evidence is taken as another name for it), withdraw (ids of evidence taken back), claims and decisions (new ones), reword (a list of id and says: the words of a kept claim or decision, said again; no status moves). Answers with moved, fell, standAgain and now. expectedVersion: the change is refused when the matter has another version."))
  a~append(self~field("matter, matters", "", "grounds.matter: the kept state, the answer to it now, and the history. grounds.matters: the names, with version, last change, and how many decisions stand and fall."))
  a~append(self~field("forget", "", "grounds.forget: takes the matter away for good, with its history."))
  a~append(self~field("policy", "", "grounds.policy_put: keepDays (1 to 3,650) and countFrom (FIRST_KEPT or LAST_CHANGE). The company says how long a matter is kept; before it has, no matter is kept. grounds.policy gives the policy and its history. A new policy holds for every matter at once."))
  a~append(self~field("keptUntil", "", "In the answers of keep, add, matter and matters: the time after which the matter is not given any more and is taken away."))
  a~append(self~field("what is kept", "", "The state as it was sent, with the words of the claims and the sources, in the store of your account and in its zone. The history has ids, statuses and counts, and no words. Nothing of a matter goes to a log."))
  d["matters"] = a
  return d

::method limits class
  a = .array~new
  a~append("This is the tool for a matter that must be argued: what speaks for and against, of what class, and what would change it. For the day-to-day memory of a matter (which facts hold now, which decisions stand) there is the sheet plugin, which is simpler and keeps no classes of evidence.")
  a~append("No likelihood, percentage or score is worked out. The classes are an order, not a measure.")
  a~append("The class and the binding of evidence are what the caller says. Nothing here checks a source or reads a document.")
  a~append("Many weak pieces never make a strong one: ten statements do not settle what needs a record.")
  a~append("SETTLED is settled by your own rule (settleAt). It is not proof.")
  a~append("At most 200 claims, 1,000 pieces of evidence, 60 for one claim, 200 decisions and 65,536 bytes. The limit of 65,536 bytes is normally met before 1,000 pieces of evidence: with 200 claims and 200 decisions it was met at 693 pieces.")
  a~append("weigh, revise and compare keep nothing. A matter is kept only by grounds.keep, until grounds.forget or until the time that the policy of the company sets. At most 200 matters for an account.")
  return a

/* An agent wants to refuse a refund. Its reason is a colleague's word against the customer's. */
::method examples class
  d = .directory~new
  claims = '"claims":[{"id":"TOLD","says":"The customer was told of the price rise before the renewal","settleAt":"DOCUMENTARY"},' || -
           '{"id":"USED","says":"The customer used the service after the renewal"}]'
  ev = '"evidence":[{"id":"E1","claim":"TOLD","kind":"SUPPORT","class":"TESTIMONY","source":"agent note of 3 March"},' || -
       '{"id":"E2","claim":"TOLD","kind":"REBUT","class":"TESTIMONY","source":"mail of the customer of 9 March"},' || -
       '{"id":"E3","claim":"USED","kind":"SUPPORT","class":"DOCUMENTARY","source":"usage log"}]'
  dec = '"decisions":[{"id":"REFUSE","says":"Refuse the refund","restsOn":["TOLD","USED"],"needsSettled":["TOLD"]}]'
  d["weigh"] = "{" || claims || "," || ev || "," || dec || "}"
  d["revise"] = "{" || claims || "," || ev || "," || dec || "," || -
       '"then":[{"id":"E4","claim":"TOLD","kind":"SUPPORT","class":"DOCUMENTARY","source":"mail log: notice sent on 1 February"}]}'
  /* The agent takes the note in the customer file for a record. The second opinion takes it for what it is: somebody's word, written down. */
  d["compare"] = "{" || claims || "," || dec || "," || -
       '"a":{"by":"agent","evidence":[{"id":"NOTE","claim":"TOLD","kind":"SUPPORT","class":"DOCUMENTARY","source":"agent note of 3 March"},{"id":"LOG","claim":"USED","kind":"SUPPORT","class":"DOCUMENTARY","source":"usage log"}]},' || -
       '"b":{"by":"second opinion","evidence":[{"id":"NOTE","claim":"TOLD","kind":"SUPPORT","class":"TESTIMONY","source":"agent note of 3 March"},{"id":"LOG","claim":"USED","kind":"SUPPORT","class":"DOCUMENTARY","source":"usage log"}]}}'
  d["keep"] = '{"matter":"refund-4471",' || claims || "," || ev || "," || dec || "}"
  d["add"] = '{"matter":"refund-4471","then":[{"id":"E4","claim":"TOLD","kind":"SUPPORT","class":"DOCUMENTARY","source":"mail log: notice sent on 1 February"}]}'
  /* for grounds.weigh. The test house wrote that the certificate does not cover the kettle; then a new certificate came that names it */
  d["replaces"] = '{"claims":[{"id":"CERT","says":"The kettle K17 has its safety certificate"}],' || -
       '"evidence":[{"id":"E1","claim":"CERT","kind":"SUPPORT","class":"DOCUMENTARY","source":"certificate of 5 January"},' || -
       '{"id":"E2","claim":"CERT","kind":"REBUT","class":"DOCUMENTARY","source":"letter of the test house: the certificate covers the 1.5 litre model only"},' || -
       '{"id":"E3","claim":"CERT","kind":"SUPPORT","class":"DOCUMENTARY","source":"certificate of 9 January that names the K17","replaces":["E2"]}],' || -
       '"decisions":[{"id":"SHIP","says":"Send the kettles out","restsOn":["CERT"]}]}'
  d["policy_put"] = '{"keepDays":90,"countFrom":"LAST_CHANGE"}'
  return d
