/* The same as rules_check.py for the ooRexx app: run in its folder, with the path of rules_answers.txt.
   Claude (Opus 5.6), 2 Jan 2027. */
parse arg path
call value "RASENFALCON_KEY", "a key that goes nowhere", "ENVIRONMENT"
door = .BookDoor~new(path)
falcon = .RasenFalcon~new(1000)
falcon~carry = door
store = .Application_List~new("")
store~rules = .Decisions~new(falcon)
kinds = .array~of("sole trader", "company", "charity")
gaps = 0
n = 0
do key over door~book~allIndexes~sort
  parse var key kind "|" years
  n = n + 1
  state = 2
  limit = 20000
  if years < 10 then limit = 2500
  if kind == "charity" then do
    state = 1
    limit = 1000
  end
  if years < 2 then do
    state = 3
    limit = 0
  end
  if kind == "charity" & years >= 200 then do
    state = 1
    limit = 0
  end
  number = store~add("somebody secret", years, kinds~index(kind))
  call limited store, number
  thing = store~get(number)
  if thing~state \= state | thing~creditLimit \= limit then do
    say "FAIL" kind years thing~state thing~creditLimit
    exit 1
  end
end
if gaps \== 1 | door~leaked | door~count \= 2 * n then do
  say "FAIL what was asked" gaps door~leaked door~count
  exit 1
end
say n "applications decided as the rules say," gaps "gap in the rules changed nothing"
exit 0
limited:
  signal on syntax
  store~act(number, "setLimit")
  return
syntax:
  if condition("O")~message~pos("did not decide (GAP)") > 0 then gaps = gaps + 1
  return

::class BookDoor
::attribute book get
::attribute leaked get
::attribute count get
::method init
  expose book leaked count
  use strict arg path
  book = .directory~new
  leaked = .false
  count = 0
  do line over .stream~new(path)~arrayIn
    parse var line kind "|" years "|" said
    book[kind"|"years] = said
  end
::method post
  expose book leaked count
  use strict arg url, headers, body
  count = count + 1
  if body~pos("secret") > 0 | url \== "https://cornerman.rasenfalcon.com/api/decide/creditAccount" then leaked = .true
  sent = jsonRead(body)["parameters"]
  if body~pos('"yearsTrading":"') > 0 then leaked = .true       -- a number must leave as a number
  return book[sent["kind"]"|"sent["yearsTrading"]]
::requires "application_list.cls"
::requires "known_api.cls"
