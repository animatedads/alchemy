/* SheetWords.cls -- every field of the matter sheet, its limits, and examples that can be sent as they are.
 *  Architecture: Tom Dyer. Code: Claude (Fable 5.2), 2026-12-31. */
::class SheetWords public
::constant module_version "0.1-dev3"
::constant module_lastChanged "2026-12-31"

::method field class private
  use strict arg name, need, meaning
  f = .directory~new; f["name"] = name; f["needed"] = need; f["meaning"] = meaning
  return f

::method all class
  t = .directory~new
  t["HOLDS"] = "The fact holds now, because the caller said so."
  t["OUT"] = "The fact does not hold now, because the caller said so."
  t["STANDS"] = "Every need of the decision HOLDS or STANDS. It can be acted on."
  t["FALLS"] = "At least one need of the decision is OUT or FALLS. because names each one. Do not act on the decision before that is put right."
  t["KEPT"] = "A line of the history: the sheet was kept."
  t["SET"] = "A line of the history: facts were set, each with to (HOLDS or OUT) and by (who or what said so)."
  return t

::method fields class
  d = .directory~new
  a = .array~new
  a~append(self~field("matter", "yes", "The name of the sheet: 1 to 64 letters, digits, dots, hyphens or underscores."))
  a~append(self~field("facts", "yes", "For sheet.keep: every fact, each with the fields of fact. For sheet.set: only the facts that changed, each with the fields of change."))
  a~append(self~field("decisions", "for sheet.keep", "Every decision, each with the fields of decision. They cannot be changed afterwards."))
  a~append(self~field("expectedVersion", "no", "For sheet.set: the version you read, so that a change by somebody else is not written over."))
  d["request"] = a
  a = .array~new
  a~append(self~field("id", "yes", "A short name without blanks, such as PAID. Facts and decisions share their ids."))
  a~append(self~field("says", "no", "The fact in words."))
  a~append(self~field("have", "no", "What we have for it: the record, or who said so."))
  a~append(self~field("holds", "yes", "true when the fact holds now, false when it is out."))
  a~append(self~field("needsRecord", "no", "true when the fact may hold only on a record: sheet.set then takes holds true only with record true. false when left out. It cannot be changed after sheet.keep."))
  d["fact"] = a
  a = .array~new
  a~append(self~field("id", "yes", "As for a fact."))
  a~append(self~field("says", "no", "What is done."))
  a~append(self~field("needs", "yes", "Ids of the facts, and of the other decisions, that the decision needs. All of them must hold or stand."))
  d["decision"] = a
  a = .array~new
  a~append(self~field("id", "yes", "The id of a fact of the sheet."))
  a~append(self~field("holds", "yes", "true or false: whether the fact holds now."))
  a~append(self~field("by", "yes", "Who or what said so, such as letter of the bank of 3 May. It is kept in the history."))
  a~append(self~field("have", "no", "What we have for the fact now, when that changed."))
  a~append(self~field("record", "no", "true when by names a record that shows it, and not only the word of somebody. false when left out. Needed as true to make a fact with needsRecord hold."))
  d["change"] = a
  a = .array~new
  a~append(self~field("facts[].state", "", "HOLDS or OUT."))
  a~append(self~field("facts[].needsRecord", "", "true when the fact holds only on a record."))
  a~append(self~field("decisions[].state", "", "STANDS or FALLS."))
  a~append(self~field("decisions[].because", "", "For FALLS: the needs that are OUT or FALL."))
  a~append(self~field("fell, standAgain", "", "For sheet.set: the decisions that stood and fall now, and those that fell and stand again."))
  a~append(self~field("version, changed, keptUntil", "", "The number of the state, the time of its last change, and the time until which the policy of the company keeps it."))
  a~append(self~field("history", "", "For sheet.read: one line for each change, with at and did; for SET each fact with id, to, by and record. The last 50."))
  a~append(self~field("asGiven", "", "Says that nothing here checks a fact."))
  d["answer"] = a
  return d

::method limits class
  a = .array~new
  a~append("A fact HOLDS or is OUT because the caller says so, also with needsRecord and record: nothing here sees the record. Nothing here weighs evidence or checks a source. For a matter that must be argued, with classes of evidence and what would change it, there is the grounds plugin.")
  a~append("The needs of a decision and the words of a fact cannot be changed after sheet.keep. To start again: sheet.forget, then sheet.keep.")
  a~append("At most 200 facts, 200 decisions, 500 letters for says and for have, 200 for by, 65,536 bytes, and 200 sheets for an account.")
  a~append("A sheet is kept until sheet.forget or until the time that the policy of the company sets. Without a policy nothing is kept.")
  return a

/* A small shop sends an order when it is paid and in stock. */
::method examples class
  d = .directory~new
  d["policy_put"] = '{"keepDays":90,"countFrom":"LAST_CHANGE"}'
  d["keep"] = '{"matter":"order-812","facts":[{"id":"PAID","says":"the order is paid","have":"bank statement of 2 May","holds":true},' || -
              '{"id":"STOCK","says":"the goods are in stock","have":"the warehouse says so","holds":true},' || -
              '{"id":"ADDRESS","says":"the address is confirmed","have":"mail of the customer","holds":true}],' || -
              '"decisions":[{"id":"PACK","says":"pack the order","needs":["PAID","STOCK"]},{"id":"SHIP","says":"send the parcel","needs":["PACK","ADDRESS"]},{"id":"INVOICE","says":"send the invoice","needs":["SHIP"]}]}'
  d["set"] = '{"matter":"order-812","facts":[{"id":"STOCK","holds":false,"by":"count sheet of the warehouse of 4 May","have":"count sheet: none left"}]}'
  d["read"] = '{"matter":"order-812"}'
  d["forget"] = '{"matter":"order-812"}'
  return d
