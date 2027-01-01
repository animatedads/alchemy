/* t15_chart: a rule as a flow chart, and the way a document took.  Architecture: Tom Dyer.  Coding: Claude (Opus 5.6). */
passed = 0; failed = 0
design = .PurchaseRequests~new~design
book = .NotNotesRuleBook~new(design)

call check "and: the second question only after a yes", chartOf("Quantity > 0 and UnitPrice >= 0"), "S>Quantity > 0?  Quantity > 0?>Price of one >= 0?:Yes  Quantity > 0?>F:No  Price of one >= 0?>T:Yes  Price of one >= 0?>F:No"
call check "or: only after a no", chartOf("Quantity > 5 or UnitPrice > 9"), "S>Quantity > 5?  Quantity > 5?>T:Yes  Quantity > 5?>Price of one > 9?:No  Price of one > 9?>T:Yes  Price of one > 9?>F:No"
call check "not turns the answer", chartOf("not(Quantity > 5)"), "S>Quantity > 5?  Quantity > 5?>F:Yes  Quantity > 5?>T:No"
call check "is not barred", chartOf("BuyFrom.Standing.Barred = 0"), "S>Supplier: Standing is Barred?  Supplier: Standing is Barred?>F:Yes  Supplier: Standing is Barred?>T:No"
call check "if, then, else true", chartOf("if NeededBy.given = 1 then NeededBy >= today else true"), "S>Needed by is filled in?  Needed by is filled in?>Needed by >= today's date?:Yes  Needed by is filled in?>T:No  Needed by >= today's date?>T:Yes  Needed by >= today's date?>F:No"
call check "groups are kept", chartOf("(Quantity + 1) * 2 > 5"), "S>(Quantity + 1) * 2 > 5?  (Quantity + 1) * 2 > 5?>T:Yes  (Quantity + 1) * 2 > 5?>F:No"
call check "always", chartOf("true"), "S>T"
call check "a number worked out one of two ways", chartOf("if Urgent.given = 1 then Quantity * 2 else Quantity", "COMPUTE"), "S>Urgent is filled in?  Amount = Quantity * 2>E  Amount = Quantity>E  Urgent is filled in?>Amount = Quantity * 2:Yes  Urgent is filled in?>Amount = Quantity:No"
call check "a rule that is wrong has none", .NotNotesRuleChart~new(.NotNotesDraftRule~new("Request", "CHECK", "Quantity >"), book~namesOf("Request"), book~bindingsOf("Request"), "x")~nodes~items, 0

/* the way of one document */
facts = .directory~new
facts["QUANTITY"] = "1"; facts["UNITPRICE"] = "4200"; facts["AMOUNT"] = "4200"; facts["URGENT"] = ""
facts["BUYFROM.STANDING"] = "On trial"
approval = "if Urgent.given = 1 then Amount > 1000 or Urgent = 1 or BuyFrom.Standing.On_trial = 1 else Amount > 1000 or BuyFrom.Standing.On_trial = 1"
call check "a large one", wayOf(approval), "S(VISITED) Urgent is filled in?(VISITED) Amount > 1000?(VISITED) T(VISITED) | 3 taken"
facts["AMOUNT"] = "5"
call check "a small one from a supplier on trial", wayOf(approval), "S(VISITED) Urgent is filled in?(VISITED) Amount > 1000?(VISITED) Supplier: Standing is On trial?(VISITED) T(VISITED) | 4 taken"
facts["BUYFROM.STANDING"] = "Approved"
call check "and from a good one", wayOf(approval)~word(wayOf(approval)~words - 3), "F(VISITED)"
facts["AMOUNT"] = ""
call check "something is empty: there it stops", wayOf("Quantity > 0 and Amount > 3"), "S(VISITED) Quantity > 0?(VISITED) Amount > 3?(FAILED) | 2 taken"
chart = drawn("Quantity > 0 and Amount > 3")
call check "what was read stands under the question", chart~nodes[5]~text, "Quantity > 0?" || "0a"x || "(1 > 0)"
again = .NotNotesRuleChart~partsOf(chart~toText)
call check "as a text and back", again["NODES"]~items again["EDGES"]~items again["NODES"][5]~text again["EDGES"][5]~taken, chart~nodes~items chart~edges~items chart~nodes[5]~text chart~edges[5]~taken
say "CHARTCHECK" passed "passed," failed "failed"
return failed

/* every way of a chart, a question by its text                               */
chartOf: procedure expose design book
  use arg source, kind = "CHECK"
  rule = .NotNotesDraftRule~new("Request", kind, source, "Amount", "No.")
  chart = .NotNotesRuleChart~new(rule, book~namesOf("Request"), book~bindingsOf("Request"), "S")
  first = .array~new; rest = .array~new
  do edge over chart~edges
    text = said(chart, edge~from) || ">" || said(chart, edge~to)
    if edge~label \== "" then text = text || ":" || edge~label
    if edge~from == "S" then first~append(text)
    else rest~append(text)
  end
  /* and-or are made from the last question to the first: read them forward  */
  if kind == "CHECK" & rest~items = 4 then rest = .array~of(rest[3], rest[4], rest[1], rest[2])
  return first~appendAll(rest)~makeString("L", "  ")
said: procedure
  use arg chart, id
  node = chart~node(id)
  if "START END"~wordPos(node~kind) > 0 then return id
  return node~text~makeArray("0a"x)~makeString("L", " ")
drawn: procedure expose design book facts
  use arg source
  reader = .Facts~new(facts)
  outcome = book~try("Request", "CHECK", source, reader)
  return .NotNotesRuleChart~new(outcome~rule, book~namesOf("Request"), book~bindingsOf("Request"), "S", reader, outcome)
wayOf: procedure expose design book facts
  use arg source
  chart = drawn(source)
  text = ""
  at = "S"
  do forever
    node = chart~node(at)
    question = said(chart, at)
    if question~pos(" (") > 0 then question = question~left(question~pos(" (") - 1)
    text = text question || "(" || node~state || ")"
    next = ""
    do edge over chart~edges
      if edge~from == at & edge~taken then next = edge~to
    end
    if next == "" then leave
    at = next
  end
  count = 0
  do edge over chart~edges
    count += edge~taken
  end
  return text~strip "|" count "taken"
check: procedure expose passed failed
  use arg what, got, want
  if got == want then passed += 1
  else do
    failed += 1
    say "FAILED:" what "- got [" || got || "] wanted [" || want || "]"
  end
  return
::class Facts
::method init
  expose facts
  use strict arg facts
::method read
  expose facts
  use strict arg steps
  value = facts~at(steps~makeString("L", ".")~upper)
  if value == .nil then return ""
  return value
::requires "NotNotesTemplates.cls"
::requires "NotNotesRuleChart.cls"
