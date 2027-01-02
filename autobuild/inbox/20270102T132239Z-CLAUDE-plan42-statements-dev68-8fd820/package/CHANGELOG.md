# plan42_statements

Architecture: Tom Dyer. Coding: Claude (Fable 5.2), plan42-harvest chat.

## 0.1-dev68 (2 Jan 2027)

Architecture and wish: Tom Dyer. Coding: Claude (Opus 5.6).

* New: views, questions to the database with a name (shapes 56 to 61): conditions over lists that
  belong to each other, who has none or many of something, the last 30 days, a value that the
  reader gives, one line for each customer or month with totals, order, the first ten.
  python3: SQL with its joins, and a page. ooRexx: views.cls.
* New example: shop_views.p42; views in hall_hire.p42. New test: tests/view_parity.py.
* Mended: a title with an apostrophe ("Jo's dogs") made the derived test of a good app fail.
  Found by the free-coder chat.
* Mended: "When I cancel a bill I restock the product ..." said twice put the stock back twice.
  The same sentence twice is one sentence now, and the report says so.

## 0.1-dev67 (2 Jan 2027)

Coding: Claude (Opus 5.6).

* New in Java: days. A day that is typed, or that may be empty; "starts with a X of today";
  "The X becomes today" and "becomes empty"; "must not be empty" and "must be empty" in an
  action; the order of two days; due before or after a day.
* New example: guest_house.p42.

## 0.1-dev66 (2 Jan 2027)

Coding: Claude (Opus 5.6).

* New in the Java lists: closing, actions that set off another one, rules about what a new
  thing belongs to (also with a comparison or a condition), slots, values that are taken over.
  Of the examples only the lists that ask a known API are still left out.
* Mended: a rule with a condition was said "never to come into play" when another rule had
  settled its value for the tests, and it then had no test. It has one now.
* The derived tests of python3 and ooRexx try more: the value next to the edge of a rule, a
  change that breaks a rule between a thing and what it belongs to, and a closed thing that
  must not hold back a change.
* New example: hall_hire.p42.

## 0.1-dev65 (2 Jan 2027)

Coding: Claude (Opus 5.6).

* New: lists in Java, kept in a file, with the things that belong to them. A list with a rule
  that is not derived in Java yet is left out whole, and the report says which rule.
* Mended in Java: a class called path, list, string or holder has a name of its own.
* Mended: a value called "old" broke the change of a thing in a list (ooRexx).

## 0.1-dev64 (2 Jan 2027)

Coding: Claude (Opus 5.6).

* Mended: in Java, C and Objective-C the limit of a text ("The label is text from 1 to 30
  letters") was never checked. The code had a condition that is never true, and the derived
  test did not try. It is checked now, and the derived test makes a thing with a text that is
  too long and one that is too short. Derive such classes again.
* New in Java, C, Objective-C and the rules engine: a choice, "becomes" in an action, and "In a
  ACTION the X must be WORD". New in Java and C: a value that is worked out.
* Mended: the derived test of the rules engine took a value outside the limits of its field
  for no refusal.
* New: docs/LANGUAGES.md, what each language derives, measured by tests/languages.py.

## 0.1-dev63 (2 Jan 2027)

Coding: Claude (Opus 5.6).

* New under shape 42: a decision by the customer's own rules, by the known API rules.decide
  (python3, oorexx). The answers of the real classes of oorexx_cornerman_rules 0.1-dev28 were
  put through the derived app: 30 cases, one of them a gap in the rules.
* Mended, since dev52: a choice that a question to a language model sends left the app as its
  number ("state": 2). It leaves as its word ("state": "packed"). An app that sends a choice
  should be derived again: the model could not know what the number meant.
* trade.origin is there (oorexx_cornerman_trade 0.1-dev5) and no longer called planned.

## 0.1-dev62 (2 Jan 2027)

Coding: Claude (Opus 5.6).

* Mended: a permission for an action or a question whose short name has two or three words.
  "Only the owner can pack up an order" was not read, or not put in the code; it said so.
* Mended: an action called "send" has the name of a method of every ooRexx object, and the
  derived test of the class failed. 15 such names tried (start, copy, run, init, string, new).
* A button of an action of two words said "Pack_up"; it says "Pack up".
* Mended for short names of two or three words: what a response sets off,
  "When I SHORT a NAME I SHORT the OTHER of each PART" and its rule that it happens once, an
  add that sets off an action, and "Nobody can SHORT a NAME by hand". Each was left out of the
  code, and NEXT.md said so. tests/two_words.py runs every example of the language with longer names.

## 0.1-dev61 (1 Jan 2027)

Coding: Claude (Opus 5.6). VAT was on the list of what could not be said in every essay
for a shop.

* New under shape 42: the VAT of what an order holds, by the known API vat.invoice, for the
  UK and the states of the EU (python3, oorexx). 60 orders in three forms (UK with the VAT
  in the price, UK with the VAT on top and rounded down, Sweden) agree with the classes of
  oorexx_cornerman_vat and with a second calculation in exact decimals.
* The date of dev60 was written as 2 Jan; it was released on 1 Jan at 23:02 UTC.

## 0.1-dev60 (1 Jan 2027)

Coding: Claude (Opus 5.6).

* New in shape 47: The X becomes the API response to a SHORT. The response is a number or a
  text in the limits of the X. Checked by the list itself, whoever answers (python3, oorexx).
* New in shape 54: more than one condition, with "and the Z of the OTHER3 is WORD".
* A text from 0 letters can start as empty.
* Mended: a value called "current date", "current user" or "row number". sqlite3 and MySQL
  have their own meaning for these words, and sqlite3 gave the day of today for the first.
  The list now has every reserved word of MySQL 8.4 and what sqlite3 does not take as a name.
* Looked at and left for dev61: the VAT of an order by vat.invoice. The answer for the UK is
  a list of permitted amounts and not one, so somebody must say which method the shop uses.

## 0.1-dev59 (1 Jan 2027)

Coding: Claude (Opus 5.6).

* Known APIs in ooRexx: known_api.cls, for the same five suppliers of a language model and
  the endpoints of Rasen Falcon. curl makes the call and gets the key and the question
  through its input: neither is in the process list. No redirect is followed. The calls of
  a day are counted in known_api_calls.txt beside the lists, before each call; a count that
  cannot be read or written lets no call through. The screens have the button, marked charged.
* A thing that only ties others (an enrolment of a student in a club) is built. What its
  page shows of it is asked: a note that may stay empty, or the day it was made.
* Mended, in dev58 only: a list with a day of today, and no due day, no close and no
  "remembers the day", had no clock in python3, and nothing could be added to it. Decision
  at fault: the example of dev58 had a close, and no other was tried.
* Mended: RPG III of a value with no room on the screen got an indicator that does not
  exist, and the program was not created. Its rule is left out there, and that is said.

## 0.1-dev58 (1 Jan 2027)

Coding: Claude (Opus 5.6). From Meta AI's essay on work experience: "a report must be
written before a placement counts as reported", and from dev57, which had typed days only.

* New: The X is a date, or empty. A new NAME starts with a X of today (or empty). In an
  action the X becomes today (or empty). In a ACTION the X must not be empty.
* Decided: an action that changes what a thing was compared with (shape 29) is not refused.
  A stock goes down by the very order that was checked against it; a refusal would stop
  the second order of every shop. A typed change is still asked, as from dev55.

## 0.1-dev57 (1 Jan 2027)

Coding: Claude (Opus 5.6). From Meta AI's essay on work experience and the camp, which
had to say that neither could be said.

* New in shape 5: The X is a date. Typed by a person, always a day that there is, kept as
  2027-01-31. Two dates of a thing can have an order: The Y must not be before the X.
* New in shape 34: A NAME is due NUMBER days before (or after) the X.
* New in shape 41: A NAME can change only the X of a OTHER. The form holds only that, and
  the list refuses the rest.
* Found by the free-coder chat (REQ-00018881): a list of a thing with no values stopped the
  engine; now it is asked what the thing has. A list that nothing could come into gets
  "add", and that is said. Decision at fault: the list was built from what was said, with
  no check that a list can be used at all.
* A language that cannot do a date says so: Java, C and Objective-C write nothing, RPG III
  names what it does not check.

## 0.1-dev56 (1 Jan 2027)

Coding: Claude (Opus 5.6). Wanted by Meta AI and by Gemini, each in its own words.

* New shape 54: In a new NAME the X of the OTHER must be WORD when the Y of the OTHER2 is
  WORD. Either side may be the new thing itself. Checked when it is added, when it is
  changed, and when what it belongs to is changed. The derived tests search for values for
  which every rule holds, and then break each rule alone. RPG III says it has none.
* Gemini's essay for the school is read whole. docs/THE_LANGUAGE.md has 55 shapes.

## 0.1-dev55 (1 Jan 2027)

Coding: Claude (Opus 5.6). From Meta AI's questions about its third school ("does it fire
on the change too, or only on adding?") and from Gemini's essay for the same school.

* A change that would break a comparison (shape 29) for a thing that is there already is
  refused, and the thing is named: a cohort does not grow past its lab. It is asked, and
  refusing is the first answer. Closed things do not count. A change by an action is not
  looked at yet.
* New: A NAME is marked on the screen when the X of the OTHER is (not) WORD. A teacher may
  go on leave; the lessons are marked. The division is Meta AI's.
* "must be the room need of the session": compared with the new thing itself.
* "Only the admin can add and change a room, a teacher, a student and a snack" is read.
* A clash said the wrong way round gets "Did you mean ...", and "with the same" is read.
* The menu says what the title of the page says.

## 0.1-dev54 (1 Jan 2027)

Coding: Claude (Opus 5.6). From four essays for the timetable of a school, sent by Tom
Dyer between 14:15 and 14:29. Their list of what could not be said began with the clash.

* New shape 53: A NAME cannot have two OTHERS in the same SLOT. Shape 29 also compares
  two things that a new thing belongs to, and takes "must be WORD or WORD".
  docs/THE_LANGUAGE.md has 54 shapes.
* Decision corrected: a rule "In a ACTION ..." looked for the action by name only. With
  two classes that have it, the rule of the second was put on the first.
* A teacher saw "room 1" on the own timetable. The name is shown now.
* A menu of six pages ended beside the screen of a phone.
* A derived test makes what a thing belongs to as its rules want it, also two lists up.
* Found by the free-coder chat (REQ-00018707): an app with a person, a page or a site
  failed its own tests, because the derived code has those names itself. Their class is
  Person_ now, a file that would hide one of Python is time_thing.py, and a value called
  condition or order is a column condition_ . tests/noun_check.py derives 218 words and names of actions; one
  (from) is refused with a reason. Before: 26 of 92 nouns failed.
* An essay with paragraphs and no "- " before its sentences is read: a line that stands
  alone is for people. Our own example without "- " had led a writer to it.
* A slot that belongs to something itself (a week of a term) broke the engine.
* SECURITY: the short name of an action ("Call it ...") went into the code unchecked, in
  every version up to dev53, and an essay could run a command when the derived code was
  loaded. It must be words of letters and digits now. Decision to learn from: the hostile
  test put its text in all sentences of a slot at once, and another sentence refused it.
  It puts it in one sentence at a time now: 817 cases, 0 failed; on dev53 it finds this.
  Found while mending free-coder's third point (a short name with other characters).
* When the engine itself fails, NEXT.md says so, with ENGINE_FAULT.txt, and starter.rex
  returns 4. It told the writer to change the essay.
* tests/clash_check.py, tests/names_check.py, tests/noun_check.py; examples/timetable.p42.

## 0.1-dev53 (1 Jan 2027)

Coding: Claude (Opus 5.6). From using what two model essays made, from Meta AI's
questions about it, and from two essays for the timetable of a school.

* New shapes: When I add a NAME I SHORT it. | Nobody can SHORT a NAME by hand. | The
  PLURAL have no page of their own. docs/THE_LANGUAGE.md has 53 shapes.
* A paid, posted or cancelled order took more products. Nobody had said that it may not,
  and nobody was asked. It is asked now, and the safe answer is taken.
* Decision of dev21 corrected: a choice was read a second time as a number, which made
  the same choice in two classes look like two meanings. Five true sentences of the
  school were refused and one was left out.
* ooRexx did not load values.cls when two classes had the same value (a routine twice).
* A test typed a name longer than the 20 letters that were said, and failed.
* The page says what the response was; "Orders" stayed the title after the sentences of
  what an order contains; a page that opens with some of its things says which.
* Derived tests cannot call a supplier.

## 0.1-dev52 (1 Jan 2027)

Coding: Claude (Opus 5.6). Asked for by Tom Dyer, 13:32 to 13:34: where we supply an
API for a feature, a keyword for it, with a list of the endpoint codes; and a language
model as a known API, with the question, the response and the decision on the response.

* Shapes 42 to 49, python3. 66 codes: 39 built, the rest planned or for an LLM only.
* NEXT.md says first what is charged, and offers a known API for a wish that could not
  be said.
* tests/known_api_check.py: a server of this machine in the place of the model. Orders in
  a comment, redirects, errors, and a person who may not ask.
* hostile_text.py has 201 cases: the question, the words, the name and the model too.
* The head of the report of dev51 said 275 checks where its log says 284. It is now made
  from the log.

## 0.1-dev51 (1 Jan 2027)

Coding: Claude (Opus 5.6). Wanted by three of the model essays for the candle shop:
"a cancelled order puts its items back".

* New shape 31: When I SHORT a NAME I SHORT the OTHER of each PART with the X. All
  of it is done or nothing, and once. docs/THE_LANGUAGE.md has 42 shapes now.
* A refusal says what is left: "not enough stock: 2 left", and not "the stock must be
  from 0 to 999".
* accounts.rex: the accounts of an ooRexx app without a dialog, and a new password
  for who has forgotten it. Before, app.rex did this and needed ooDialog for it.
* "an order", and not "a order", in the code (not RPG III) and in NEXT.md.

## 0.1-dev50 (1 Jan 2027)

Coding: Claude (Opus 5.6). Asked for by Tom Dyer: an ooDialog style display on
mobile and on desktop, and a log on.

* The ooRexx app has ooDialog screens: pages.cls, screen_model.cls, screens.cls,
  app.cls, app.rex and LAYOUT_OODIALOG.md. One program, two layouts (phone, desk).
* signin.cls: a log on for ooRexx. Accounts in one file, PBKDF2 with SHA-256, a wait
  after 5 wrong tries, a sign up, a place for a directory. An empty password is
  refused before a directory's yes counts: an LDAP server says yes to a name alone.
* test_screens.rex is derived with each app. tests/signin_mutants.rex breaks 20
  guards of the log on and the screens, one at a time; each is found.
* tests/ood: the guarded shop worked in a browser by its owner, a customer and
  somebody new, at 412 by 800 and at 1280 by 800.
* The web pages: an action with one possible number does not ask for it.
* Each ooRexx app has one derived test more, so 27 counts in the test went up by one.
* Found on the way: the derived screens test added a second loan to a tool that was
  out. The rule was right and the test was wrong: it now makes a new tool.

## 0.1-dev49 (1 Jan 2027)

Coding: Claude (Opus 5.6). Asked for by Tom Dyer: layout rules, so that a starter
app is pretty much right on a phone and on a desk.

* look.py and LAYOUT.md: 14 rules, and one module that draws every page by them.
  Before, a page was 513 points wide on a phone of 390, with 57 buttons too
  small to touch, and showed buttons that the rules would refuse.
* What a thing belongs to is picked by name. Only what a new thing could be added
  to now is offered: a product that is out is not.
* The lines of an order stand inside the order.
* In app.py a page that is loaded again does not add the same thing twice.
* What a person bought keeps its name after it is taken off the page.
* "An order can contain several products" is the basket again: dev47 took the "can" for a
  permission (found by the whole test; dev47 and dev48 were not released alone).
* tests/layout_check.py reads the pages, and measures them in a browser when
  PLAN42_BROWSER is set.

## 0.1-dev48 (1 Jan 2027)

Coding: Claude (Opus 5.6).

* ooRexx: scope.cls. A list as one person may use it, by the rules that python3
  has. test_scope.rex asks every list for every action as every role, and each
  refusal must have the right reason. The log on itself is not there yet: a
  program checks who the person is. It will come with the ooDialog screens.

## 0.1-dev47 (1 Jan 2027)

Coding: Claude (Opus 5.6). Asked for by Tom Dyer, and by all seven essays.

* A log on, roles, and what each person may see and do, in eight sentences. See
  "Who may see and do what" in docs/STATEMENTS.md. python3 only; ooRexx and
  RPG III say that they have none, and NEXT.md puts that first.
* Each list as one person has it refuses what was not granted. The derived test
  asks every list for every action as every role. 22 guards were broken one at
  a time and the derived test found each.
* Accounts in the database of the app, or an LDAP directory behind the same
  call. The directory is tested with a stand-in.
* app.py: every list of a package at one address with a menu. Before, two pages
  of one shop wanted the same port.
* A page tells a phone its real width. The layout itself comes later.
* docs/THE_LANGUAGE.md part E and the candle shop prompt have the new sentences.

## 0.1-dev46 (1 Jan 2027)

Coding: Claude (Opus 5.6). Security. Fault found by the free-coder chat
(REQ-00018549). Use this version in place of every one before it.

* A title, or what the screen says, could hold text that ran as Python on the
  machine that derives and tests. A package name could write outside the output
  folder. In dev45 20 of 136 hostile cases fail; now none.
* A name or a word may hold letters, digits, blanks, "-" and "." only; any other
  is refused by name, for every language. So is a path in a package name.
* A text for the screen is written as a literal of the language. Quotes, "<",
  "&" and backslashes show on the page as written; a double quote is shown as an
  apostrophe. RPG III: an apostrophe in a label no longer stops the display file.
* A sentence in a comment or a message cannot end it. Control characters are
  blanks.
* bin/plan42.rex and bin/starter.rex refuse a folder or a language with a
  character that the shell would act on.
* tests/hostile_text.py is the check. It reads the code for the hostile text
  outside strings and comments; it does not wait for it to run.

## 0.1-dev45 (1 Jan 2027)

Coding: Claude (Opus 5.6).

* "An order contains several products, each with a quantity and a price." is
  read, in the ways models say it. It makes the kind "order product", its list,
  and that it belongs to both. Five of seven essays had left the basket out,
  two of them after the language section showed how to build it by hand.
* A price of that kind is copied from the product when it is added: nobody types
  it, and a later change of the product leaves it. Also said alone: "The X is
  copied from the Y of the OTHER."
* "A NAME is not overdue when the X is WORD.": no mark and no message then.
* A quantity of which nothing is said is 1 to 999, and NEXT.md says so.
* RPG III: two kinds whose names begin alike (order, order line) wrote over each
  other's files. Each has a name of its own now. A copied value, and when a
  thing is no longer overdue, are not derived in RPG III: it says so.

## 0.1-dev44 (1 Jan 2027)

Coding: Claude (Opus 5.6). Both faults found by 6.3 Astra, in the shop derived
from its own essay, whose 615 derived checks all passed.

* python3: two simultaneous buyers could both get the last one (6 of 30 rounds
  with four buyers). The lists of a package now share one database and one
  connection, and a change that goes through several lists is one transaction
  that no other program can come between.
* python3: a failure of the database after the stock was taken left the stock
  down and no order line. All of it is kept now, or nothing; each derived list
  with such an action tests it. The outside is told after the change is kept.
* ooRexx: the same failure puts everything back; a file is written beside the old
  one, read back, and only then put in its place. One program at a time may use
  the files: two at once are NOT guarded against, and NEXT.md says so.
* The pages of one package use one MySQL database by default, not one each.
* RPG III: neither fault was looked for yet.

## 0.1-dev43 (1 Jan 2027)

Coding: Claude (Opus 5.6).

Four models with no history answered docs/PROMPT_VIBE_CANDLE_SHOP.md (Gemini,
ChatGPT 6, ChatGPT 5.6 Luna light, 6.3 Astra high). Their essays are in examples/answers,
unchanged. What they showed, and what is changed:

* "The stock goes down by 1." is read: a plain number for "the A".
* A list may be spoken of before "I keep a list of ...".
* An order that has a "customer name" means that, not the name of a customer.
* A text on the screen may have an "a" of its own.
* A list whose things have nothing to type has no form to change them; said.
* The tests fill a stock that starts at 0 before something is sold from it.
* A product that was sold could never be closed: its order lines, which can be
  neither closed nor removed, counted as open. They do not now (all languages).
* A value with a start that no action changes is said: it stays as it started.
* "A new customer starts with a standing of trusted." may be said before "The
  standing is one of ...".
* Numbers of more than nine digits keep them (ooRexx and the derived tests).
* One hook may be told of an add and of an overdue thing.
* The language section shows a thing that belongs to two others, in full: two of
  the three models left out the basket because the old one only mentioned it.

## 0.1-dev42 (1 Jan 2027)

Coding: Claude (Opus 5.6).

* bin/starter.rex, the one call (Tom Dyer's design, 1 Jan 2027): an essay in, a
  package out, with code, tests and NEXT.md, which says what was built, what was
  decided, what is missing and what to do next.  A sentence that is not read no
  longer stops everything; missing limits on who may do what are said first.
* docs/THE_LANGUAGE.md: the language understood, for a prompt.  Its own examples
  are derived and tested.  docs/PROMPT_VIBE_CANDLE_SHOP.md is the first prompt
  with it; examples/candle_shop_essay.md is my answer.
* A list whose things have nothing to type (an order that starts as a basket)
  stopped python3 and ooRexx.  It is derived now.
* When an add does an action on another thing, the tests give that thing what the
  action asks for (a product put on show, enough stock).  Before, the whole list
  was left out.
* A total of a value that is worked out is derived in python3 and ooRexx; RPG III
  says that it does not.
* RPG III: the word of a choice could put a refusal on the screen of a thing that
  was added (dev40 and dev41, a choice of words together with a rule of a new
  thing).  Each has an indicator of its own now.

## 0.1-dev41 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* Finding by a number with decimal places now finds the same things in Python
  and in ooRexx: the search reads the number as it is shown (2.50, not 2.5).
* In Python, % and _ in a search are read as themselves, as ooRexx reads them.
  The search is now made in Python, not by SQL LIKE.
* Qualified against oorexx_as400_platform 0.1-dev69 and oorexx_asm_machine
  0.1-dev90.

## 0.1-dev40 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* RPG III: "In a new NAME the X of the OTHER must be ..." is checked. The owner's
  list has a small program for each such rule; the list program calls it before
  anything is kept or any action is done, and shows the rule when it is broken.
* The derived test breaks the value in the owner's record, is refused, puts it
  right and adds.
* Left out, and said: a tenth rule that reads the same owner, or a value the
  owner's record does not hold.

## 0.1-dev39 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* RPG III: "A NAME remembers the day and the time it was added" keeps and shows
  the day. The time is not derived, and the derive says so: the emulated RPG III
  has no TIME operation.
* The derived test adds on another job date and reads that day later.
* Left out, and said: a screen with no row left (the tool list of the tool
  library).

## 0.1-dev38 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* RPG III: "The screen shows how many open NAMES a OTHER has" and "The screen
  shows the total of the X of the NAMES a OTHER has" are derived. The owner's
  number file keeps a running total, moved by add, change, remove and actions.
  A total counts closed things too, as on python3; the open count does not.
* Found: up to dev37 RPG III left "how many open" out without saying so.
* The derived test reads the owner's screen before and after an add and a close.
* Left out, and said: where more than one kind belongs to the owner, or the
  screen has no row left. Showing by a value is still not derived.

## 0.1-dev37 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* RPG III: "When I add a NAME I ACT the OTHER" and "When I close a NAME I ACT
  the OTHER" are derived. Each action is its own RPG III program, called with
  the owner's number; it answers a code, and a refusal is shown with its reason.
  A thing whose action refuses is not added, or not closed.
* The derived test lends, refuses a second loan of the same tool, returns it and
  lends it again.
* Fixed during the work, not released before: the message of a refused action
  stayed on the screen into later steps and hid the next message.

## 0.1-dev36 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* RPG III: "I can find a NAME by the X" where X is a whole number that has a
  range and is never under 0. As on python3 and ooRexx, a part of its digits is
  enough, and a 0 before the number is not part of it.
* Still left out in RPG III, and said: a number with decimal places, one that
  can be under 0 or has no range, and a field kept as a number (a choice, a day).
* Fixed: the derived test of a find by a number of one digit looked for an empty
  text, and failed on ooRexx. An empty text now finds every record on ooRexx,
  as it does on python3.
* Known, not fixed: by a number with decimal places python3 looks in the number
  as it is stored (2.5) and ooRexx in the text kept (2.50).

## 0.1-dev35 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* RPG III: "I can close a NAME in the list". A closed one stays and shows the
  day it was closed; a change, an action and a second close are refused; F8 and
  F4 pass over it when the statements say it is not shown. One that still has
  open things is not closed, and nothing is added to a closed one.
* Left out, and said: a close that also does an action on another thing (a
  loan in the tool library), as an add that does one is left out.

## 0.1-dev34 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* RPG III: a thing that is due keeps the day it was added; the list shows the
  day it is due and marks it MARKED when that day is past, by the date of the
  job. The derived tests change the job date with CHGJOB and try the day
  itself, the day after, a year end and the end of February in a leap year.
* A year under 40 is read as 20yy, and 40 or more as 19yy.
* Fixed, from dev33: the count of what belongs used indicator 48, which a
  list of eight columns also uses for a field in error.
* Left out, and said: no day on a screen with no line left. Closing is not
  derived yet.

## 0.1-dev33 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* RPG III: the list shows the total over the list, and how many things belong
  to the record. The derived tests add the totals up again from the records.
* Fixed, from dev31: with three lists in a chain (visit, cat, shelter) the
  derived visit test failed: it added a cat with no shelter there.
* Left out, and said: a total or a count where the screen has no line left; a
  count where two kinds belong to one thing; a total for each owner.

## 0.1-dev32 (1 Jan 2027)

Coding: Claude (Sonnet 5.6).

* RPG III: "I can find a NAME by the X" is F4 on the list: the next record whose
  text has what was typed, in either case. "Marked on the screen when" shows
  MARKED, for a number and for a choice. The derived tests do both.
* Fixed, from dev31: in tool_library_7 no RPG III program compiled. An owner's
  field names could be 7 letters (the limit is 6), and one comment line ran past
  80 columns. An action whose value had no room on the screen was still put in
  the program; it is now left out, and said.
* Left out, and said: finding by a number; a mark by a text; find where the
  screen has no line left.

## 0.1-dev31 (31 Dec 2026)

Coding: Claude (Sonnet 5.6).

* RPG III: a thing that belongs to another. Its list holds the owner's number
  and refuses one that is not there; the owner's list refuses to remove one
  that still has things. The derived tests do both, and then remove them all.
* Not derived: the word "how many" on the screen, and owners in another package.

## 0.1-dev30 (31 Dec 2026)

Coding: Claude (Sonnet 5.6).

* RPG III: the list program runs actions on a record, from a function key, with
  the rules as messages. Each derived action step is done twice: what is done
  changes the record and is kept; what is refused leaves it.
* Left out, and said: an action with a fee, a day, another thing or more than
  one value; at most six actions.

## 0.1-dev29 (31 Dec 2026)

Coding: Claude (Sonnet 5.6).

* RPG III: the list program shows the word of a choice beside its number, as
  the screen of one thing already does. The derived list test reads the word.
* The list program still has no actions.

## 0.1-dev28 (31 Dec 2026)

Coding: Claude (Sonnet 5.6). Order of work ruled by lane clarify (Claude
(Opus 5.6), REQ-00017993).

* A value with more decimal places than the statements give was accepted in
  silence. It is now refused by name in the derived classes, and the derived
  tests try it. For whole numbers the rules derivation says "whole".
* The ooRexx list test watched only the values a new thing starts with, and
  failed for an action that changes a given value. It watches every value.

## 0.1-dev27 (31 Dec 2026)

Coding: Claude (Sonnet 5.6).

* RPG III list: a change by itself is applied to a record that is added or
  changed; dev26 only said that it did not.
* Test plan: a value inside a limit now has the places the limit gives. A
  tank with whole litres was tested with 150.5, which the display of RPG III
  refused.
* Known fault, not fixed here: the derived classes accept a value with more
  places than the statements give (2.5 litres of "0 decimal places").

## 0.1-dev26 (31 Dec 2026)

Coding: Claude (Sonnet 5.6).

* RPG III: choices, "becomes", what a thing must be before an action, and
  changes by itself are derived on the screen of one thing (job 5 of
  docs/HANDOVER.md). examples/adoption.p42 and examples/tool_library*.p42
  derive and pass on AlchemyOS4. The list program applies none of the change
  by itself; a note says so.
* A test value such as 0.00 typed into a field with no decimal places is now
  typed as 0; the display had rightly refused it.
* Failed "tell the outside" calls are a list of hook, number, day it was due
  and reason (ruled by lane clarify, Claude (Opus 5.6), REQ-00017849; Tom Dyer
  may change it). Nothing retries them. The list is in memory: it does not
  outlive the program.

## 0.1-dev25 (31 Dec 2026)

Coding: Claude (Sonnet 5.6).

The outside is told: two new sentence shapes (see docs/STATEMENTS.md), python3
and oorexx; job 4 of docs/HANDOVER.md. The shapes and rules were ruled by lane
clarify (Claude (Opus 5.6), REQ-00017761, 31 Dec); Tom Dyer may change them.
New: docs/PROMPT_TOOL_LIBRARY_7.md, its checks, examples/tool_library_7.p42
(42 of 42), examples/prompt_tool_library_7_shapes.p42. No model has been given
the seventh prompt yet. Not derived in RPG III (a note says so).

## 0.1-dev24 (31 Dec 2026)

Coding: Claude (Sonnet 5.6).

A total for each owner, and lists shown by a value: three new sentence shapes
(see docs/STATEMENTS.md), python3 and oorexx; job 3 of docs/HANDOVER.md. New:
docs/PROMPT_TOOL_LIBRARY_6.md, its checks, examples/tool_library_6.p42 (40 of
40), examples/prompt_tool_library_6_shapes.p42. No model has been given the
sixth prompt yet. Not derived in RPG III (a note says so). Clarifications now
go to the Rasen Falcon lane "clarify" (Tom Dyer, 31 Dec).

## 0.1-dev23 (31 Dec 2026)

Coding: Claude (Sonnet 5.6).

A thing that is closed, not removed: five new sentence shapes (see
docs/STATEMENTS.md), python3 and oorexx. From three "I cannot say:" lines: a
return closes its loan, a member who leaves while loans exist, history is
kept. An owner is closed only when all its things are closed. New:
docs/PROMPT_TOOL_LIBRARY_5.md, docs/BRIEF_TOOL_LIBRARY_5.checks,
examples/tool_library_5.p42, examples/prompt_tool_library_5_shapes.p42.
Not done: closing in RPG III.

## 0.1-dev22 (31 Dec 2026)

Coding: Claude (Sonnet 5.6).

Checks of a brief take the words of the answer: By "out" I mean "on loan".
DeepSeek's answer gets 31 of 31 with docs/BRIEF_TOOL_LIBRARY_4.checks and
eight such lines (18 of 31 without them). The tool takes several checks files
with a comma between.

New: tools/patch_blocks.py (the block patch used to work on this package) and
docs/HANDOVER.md (the handover of 31 Dec 2026, by Claude (Fable 5.2)).

## 0.1-dev21 (31 Dec 2026)

examples/answers/deepseek_tool_library_4.p42: DeepSeek's answer to
docs/PROMPT_TOOL_LIBRARY_4.md, unchanged, 92 statements, one on a line, with
its thinking beside it (deepseek_tool_library_4.thinking.txt). It used every
shape of the prompt, the dev18 to dev20 ones too. With 0.1-dev20 the engine
asked two questions and derived nothing. Three faults, all in the engine:

1. "I can let a barred member back in." The class has a word in front of it,
   and the engine found no class. A class is now found as a word of the
   sentence, with "a" or "an" somewhere before it, when one class is named
   once.
2. When an "I can" sentence was not read, the sentences after it on the
   line went to the action before it: "Call it reinstate." gave the name
   reinstate to "take strike off", and the engine then did not know "take
   strike off". After a sentence that is not read, nothing is the action
   that was said last.
3. One name, two meanings. DeepSeek called the state of a tool (shelf, on
   loan, repair) and the standing of a member (good, barred) both "state";
   its thinking shows that it asked itself and found no rule against it.
   Every table of the engine is by the name of a value, so the second
   meaning took the place of the first in some of them: values.py had two
   read_state, and the page of the tools would have shown the words of a
   member. The second meaning is now kept under a name of its own, the class
   in front ("member state"), with a NOTE in the report; the sentences are
   read as they are. A name said again with the same limits is one value.

With these: 15 derived tests pass in python3 and oorexx, on sqlite3 and on
Ringer; 31 of 31 checks with the checks in its own words
(deepseek_tool_library_4.checks), 18 of 31 with the brief's words. Two "I
cannot say:" lines, both true (a text message, a label).

Fault 3 is older than this answer: any two classes with one name for two
different values were wrong since dev1 where a table by name was read. No
filed example had that.

## 0.1-dev20 (31 Dec 2026)

A day worked out from the day a thing was added (python3 and oorexx). From
ChatGPT's line "Work out when a loan is due back using the day it was added
and its duration."

    A NAME is due the X days after it was added.      (or: NUMBER days)
    A NAME is marked on the screen when it is overdue.
    The screen shows the day a NAME is due.

The list gets due(number), a day by the calendar, worked out each time and
not stored, and overdue(number), true from the day after that day by the
clock of the list. The list remembers the day a thing was added also when
nobody said so; the report says it. Derived tests give the clock: added on
2027-01-02, added on the last day of a year, on the day it is due (not
overdue), the day after (overdue); the web test reads the day and the mark
from the page. Checks of a brief: "A NAME is due.", "A NAME is marked when it
is overdue."

docs/PROMPT_TOOL_LIBRARY_4.md (shape 28 is new), docs/BRIEF_TOOL_LIBRARY_4.checks
(31 checks), examples/tool_library_4.p42 (31 of 31),
examples/prompt_tool_library_4_shapes.p42.

The dev18 submission came back ERROR and never built: the sources said dev18
and integration.json still said dev17. The same on the first submission of
dev19. tests/test_statements.rex now checks that integration.json names the
version of the sources, twice, so a version that was not bumped everywhere
fails here and not in the Autobuild queue.

Not done: a change by itself or a message when a thing becomes overdue; a
day that is given in a list; RPG III has a note.

## 0.1-dev19 (31 Dec 2026)

examples/answers/chatgpt_tool_library_3.p42: ChatGPT's answer to
docs/PROMPT_TOOL_LIBRARY_2.md, unchanged, on one line. It passed on the first
run with no change to the engine: 15 derived tests in python3 and oorexx, on
sqlite3 and on Ringer, and 28 of 28 checks in its own words (19 of 28 with the
brief's words). It used all four dev18 shapes. Four of its eight "I cannot
say:" lines are one gap: an action of one thing cannot change another thing of
a list.

One shape for the first half of that gap (python3 and oorexx):

    When I add a NAME I SHORT the OTHER.     (also: ... with NUMBER, ... with the X)

"When I add a loan I lend the tool." To add a loan does 'lend' on its tool,
through the list of tools, with the rules of lend, after every check of the
new loan and before the loan is kept. When lend refuses, no loan is added. An
action that is given a value takes "with NUMBER" or "with the X" (a value of
the new thing); an action whose value has one possible number needs neither.

Derived tests: each thing of the test is added to a new owner; the owner
holds what the simulation says after the add; where the action refuses a
second time, a second thing of the same owner is refused and is not in the
list. An action that would refuse a new owner is a point, and the list is left
out, because no thing could ever be added.

Checks of a brief: "When I add a NAME its OTHER becomes WORD."; "A new NAME is
refused when the X of its OTHER is WORD." is also met when that action refuses.

docs/PROMPT_TOOL_LIBRARY_3.md (shape 27 is new), docs/BRIEF_TOOL_LIBRARY_3.checks
(29 checks), examples/tool_library_3.p42 (29 of 29),
examples/prompt_tool_library_3_shapes.p42.

Not done: the other half (a lend that writes the loan, a return that closes
it); the action is not undone if the thing cannot be kept afterwards; RPG III
has a note.

## 0.1-dev18 (31 Dec 2026)

Four shapes, each from an "I cannot say:" line of ChatGPT's two answers to the
tool library. python3 and oorexx; the other languages write nothing for a
change by itself, and RPG III has a note for each of the rest.

1. Two owners. "A loan belongs to a tool." and "A loan belongs to a member."
   both stand (up to dev17 the second was a point and was left out). A thing
   is added with one number for each; each owner refuses to be removed while
   it still has things; `of` and `count_of` take the name of the other list.
   A ring (A belongs to B, B belongs to A) is a point.
2. A rule that reads the other thing: "In a new loan the standing of the
   member must be good." (also: must not be WORD, must not be over N, must not
   be under N). Checked on add, before anything is kept. The derived test puts
   a value that passes and a value that is refused into the other thing.
3. A change by itself: "When the strikes is 3 the standing becomes barred."
   (also: is over N, is under N). It happens when a thing is made and after
   each action. The simulation runs it too, so every derived expectation, the
   lines of what follows and the checks of a brief include it. Its own test is
   the shortest run of actions that sets it off, found by a search over the
   facts (up to 40 actions); when there is none the report has a REMARK.
4. A total: "The screen shows the total of the cost of the tools." Added up
   by the list, the same on sqlite3 and MySQL; the web page shows it.

Checks of a brief for 1 to 4: "When the X of a NAME is N the NAME is WORD.",
"A new NAME is refused when the X of its OTHER is WORD.", "The screen shows the
total of the X of the NAMES."; "A NAME belongs to a OTHER." is met by any of
its owners.

docs/PROMPT_TOOL_LIBRARY_2.md (shapes 17 and 24 to 26 are new),
docs/BRIEF_TOOL_LIBRARY_2.checks (28 checks), examples/tool_library_2.p42 (my
answer: 28 of 28), examples/prompt_tool_library_2_shapes.p42.

Both of ChatGPT's filed answers said "A loan belongs to a tool." and "A loan
belongs to a member."; with dev18 both are in the code, and both answers still
pass unchanged with 23 of 23.

Faults found on the way, all mine:

* schema.sql and schema_mysql.sql held only the last table of a package since
  dev11 (each list wrote the file again). Every table is in them now. The
  list classes make their own tables, so no test saw it.
* The test of a list whose owner itself belongs to another list could not open
  the owner (python3 and oorexx, since dev11). The test now opens every list
  above it, in memory, with one thing in each.
* The web test of an owned list that can be found added a thing without its
  owner (dev11). No filed example had that pair.
* bin/plan42.rex printed a failure of its own without the place. It prints the
  traceback now.

Not done: an action of one thing that changes another thing of a list (a lend
that writes the loan; a new loan that puts the tool out); a total for each
owner; a change that waits for a day; these four shapes in java, c, objc,
rules and RPG III.

## 0.1-dev17 (31 Dec 2026)

examples/answers/chatgpt_tool_library_2.p42: ChatGPT's second answer to the
tool library, to the prompt that now says one action may change more than one
value. Unchanged, all on one line. It uses that: a return puts the tool back
and adds wear in one action, and a "third strike" adds the strike and bars the
member in one action. 11 "I cannot say:", down from 14, and all eleven are
true of the language.

It found two more faults, both mine:

1. "Call the wear score Wear score from 0 to 10 on the screen." The words of
   the label were read as a limit; the engine asked for numbers and derived
   nothing. A sentence that carries a text for the screen (a label, a title,
   what the screen says) is now read by its own shape only.
2. What follows (dev15) tried every other value low, middle and high. A strike
   count from 0 to 3 was tried as 0, 1 and 3, never 2, so "a third strike when
   the count is 2" was reported as impossible. That line was false. A whole
   number with few values is now tried with every one of them. The same code
   decides the checks of a brief, so a check could have been wrong in the same
   way; none of the filed scores changes.

3. Found by my own check of fault 1, which failed: a label was used only
   beside an input field. In the rows of the list every value stood bare, so
   a label of a value that is not typed ("Wear score from 0 to 10") was
   nowhere on the page. Each value in a row now has its label. An apostrophe
   in a label is written as its mark, so it cannot break the derived code.

Score with the checks in its own words (examples/answers/
chatgpt_tool_library_2.checks): 23 of 23. 15 derived tests pass in python3
and oorexx.

## 0.1-dev16 (31 Dec 2026)

Tom Dyer: "Give me a harder problem for us to have ChatGPT specify."

docs/PROMPT_TOOL_LIBRARY.md: a village tool library. Three lists, two things
with states, a worked-out value, different rules for each list, a scale the
author must choose, and seven wishes that cannot be said.
docs/BRIEF_TOOL_LIBRARY.checks: 23 checks. examples/tool_library.p42: my own
answer (23 of 23).

examples/answers/chatgpt_tool_library.p42: ChatGPT's answer, as pasted by Tom
Dyer, unchanged, all on one line: three classes, three lists, eleven actions,
three worked-out values, 14 "I cannot say:". The engine did not take it as it
came. It found five faults; four are in the engine and one is in my prompt.

1. "In a record wear the state must be loaned." An action with a short name
   of two words was not found by that name; the engine asked and derived
   nothing. Fixed.
2. "A loan has a loan period." then "The loan period is a number ...". The
   second was read as "the period of a loan", so "loan period" had no kind and
   the whole list of loans was left out. A value now keeps its whole name when
   the class was said to hold it under that name.
3. "A loan belongs to a tool. A loan belongs to a member." The second took the
   place of the first, and the report still said both were in the code. That
   was a false report. The first stands now and the second is a point for the
   author. Two owners are not built.
4. "A tool is marked on the screen when the state is repairing." and "... when
   the wear is over 7." The second took the place of the first in silence.
   Both hold now.
5. My prompt never said that one action may change more than one value. So
   ChatGPT split a return into two actions and wrote "I cannot say:" for the
   thing the language can say. The prompt says it now (this one and the
   adoption prompt).

Score, with the checks in ChatGPT's own words for the states ("shelf",
"loaned"; examples/answers/chatgpt_tool_library.checks): 23 of 23. With the
brief's words, 8 checks are "cannot be checked": the brief does not fix the
words, which is a limit of the checks and not a fault of the answer.

## 0.1-dev15 (31 Dec 2026)

Tom Dyer: "Continue" to a check of an answer against its brief.

The engine reads no prose, so it cannot read a brief. Two things it can do:

* What follows. For each word of a choice the engine runs the facts and says
  what can and cannot be done: "It follows: when the state of a cat is
  adopted, I can: feed, mark as hungrier. I cannot: ...". Nobody said these
  lines. They are in the report (FOLLOWS:) and in the picture of the second
  call, where the author of the statements can see a rule that is missing.
* A brief's own checks. The owner of a brief writes what must be true of any
  answer, in sentences, in a file; the engine runs each on the facts:
      A new NAME is WORD.
      When a NAME is WORD I can SHORT it.        (or: I cannot)
      When the X of a NAME is over | under N I cannot SHORT it.   (or: I can)
      There is a list of NAMES.   The list of NAMES is kept.
      I can add | change | remove a NAME.        (or: I cannot)
      A NAME belongs to a OTHER.
  Each is met, NOT MET, or "cannot be checked" with the reason. "I can" is
  met when some thing with that value lets the action be done (every other
  value with limits is tried low, middle and high); "I cannot" is met when
  none does.
      rexx bin/plan42.rex ANSWER.p42 OUT python3 run CHECKS
* docs/BRIEF_CAT_SHELTER_ADOPTION.checks: 16 checks from the sentences of
  the adoption brief. Luna 5.6 instant: 15 of 16, and the one not met is
  "When a cat is adopted I cannot feed it." Gemini: 16 of 16.

Not done: a check that names a value needs the answer to use that name (both
answers say "hunger"); a word of a choice is found whatever the value is
called. The return code does not change when a check is not met. Checks of
screens, messages and limits.

## 0.1-dev14 (31 Dec 2026)

examples/answers/gpt-5.6-luna-instant_adoption.p42: ChatGPT Luna 5.6 instant's
answer to docs/PROMPT_CAT_SHELTER_ADOPTION.md, as pasted by Tom Dyer, all on
one line, unchanged. It is the first answer the engine did not take as it
came, and it found four faults. All four are mine.

1. Actions were known by their line number. Five actions on one line were
   one action: the rules said for one ("In a foster the state must be
   waiting.") were put into all five, and the derived test did only the
   first. This was wrong, silently, for any answer with two or more actions
   on one line, in every version since dev1. An action on a shared line now
   has a line of its own kind (1.001, 1.002).
2. "I can send a cat to a foster family." The class had to be the last word.
   The engine asked a question and derived nothing, which is what it should
   do when it does not know; but the sentence is plain English. The class may
   now stand inside the sentence, when exactly one class fits in one place.
3. "Call it return." A name that is a word of the target language made code
   that does not compile. Such a name now gets an underscore (return_) in
   python3, oorexx, java and c.
4. "A visit has a visitor, a duration and a cat." and "A visit belongs to a
   cat." The held cat made the list of visits impossible to store, and the
   whole list was left out. They are one thing now, kept once, as the owner;
   the report says so.

examples/answers/gemini_adoption.p42: Gemini's answer to the same prompt, 55
statements, unchanged. It needed faults 2 and 3 fixed as well ("I can send a
cat to foster.", "Call it return."), and passes with them. It has every rule
of the brief, the rule against feeding an adopted cat included, leaves out
"remove a cat" (the brief no longer says cats leave), and writes "I cannot
say:" for the photo.

What the engine cannot see in that answer: the brief says "Once a cat is
adopted I no longer feed it", and the answer has no rule for it. It reads,
derives and passes without it. A photo is said as a text of 0 to 500 letters
and not as "I cannot say:".

## 0.1-dev13 (31 Dec 2026)

Tom Dyer: "Continue" to the next keywords.

* "The X is one of WORD, WORD and WORD." A choice. It is kept as a whole
  number from 1 in the order said, so limits, checks, storage and screens
  work on it as on any number; the web page shows the words and a list to
  pick from. A start and a mark can name a word.
* "I can DO a NAME. The X becomes WORD. Call it SHORT." An action that sets a
  value and is given nothing.
* "In a SHORT the X must be WORD." / "must not be WORD" / "must not be over
  N" / "must not be under N". What a thing must be like before an action.
* These three are derived in python3 and oorexx. In java, c, objc, rpg3 and
  the rules emitter nothing is written for such statements, and the report
  says so.
* docs/PROMPT_CAT_SHELTER_ADOPTION.md, examples/adoption.p42 (my own),
  examples/prompt_shelter_adoption_shapes.p42.

A weakness of mine in every derived class test since dev1, found here. The
test gave each action the values 40, 70, 0, 25 and 150.5. A value with small
limits (a food from 1 to 10) refuses all five, so the test of such an action
saw only refusals and never the action done. Gemini's two shelter answers
were tested that way: "passes" was true and said less than it seemed to. Now
on turns 1 and 4 a value outside the limits of what the action is given is
replaced by one inside them. The first run with it found a real fault: the
ooRexx action did not expose a value that its state rule read.

Not done: choices as words in the code of the class (they are numbers with a
comment); choices in RPG III and the others; "becomes" a value that is given.

## 0.1-dev12 (31 Dec 2026)

* examples/answers/shelter_visits_answer_1.p42: the first outside answer to
  docs/PROMPT_CAT_SHELTER_VISITS.md, as pasted by Tom Dyer, unchanged: 47
  statements, two classes, two lists, no unknown statement, one "I cannot
  say:" (the photo). The model is not named yet; the file is renamed when it
  is.
* A fault of mine that this answer found. With two lists and the test on two
  databases, a list of visits that was closed stayed entered at its cats.
  Removing a cat then asked the closed list and failed with "Cannot operate
  on a closed database". dev11 never ran two lists on Ringer, so its tests
  passed. Now a list that is opened again takes the place of the earlier one
  at its owner (python3 and oorexx).
* tests/test_statements.rex runs that answer, both lists, on Ringer.

## 0.1-dev11 (31 Dec 2026)

Tom Dyer: "Ok, more keywords for more complex apps".

* "A NAME belongs to a OTHER." Two lists. A thing is added with the number
  of its owner, which must be in its list; an owner that still has things
  cannot be removed. python3: a column `<owner>_number`, `of(n)`,
  `count_of(n)`. oorexx: the same, in the file.
* "The screen shows how many NAMES a OTHER has." On the owner's web page.
* "I can find a NAME by the X." `find(text)`; a find box on the web page.
* "A NAME is marked on the screen when the X is over | under N." (or "is N").
  `marked(thing)`; on the web page the row stands out. This is the wish
  "the hungriest cats in red" that two answers could not say.
* docs/PROMPT_CAT_SHELTER_VISITS.md (the shelter brief with visits, find and
  mark), examples/shelter_visits.p42 (my own answer),
  examples/prompt_shelter_visits_shapes.p42.

Fault of mine, in what was published from dev7 to dev10: the picture for the
second call (clarify.txt) said "The newest a Directory comes first" for every
list; an object stood where its name should. No test read that text. Fixed,
with a check.

Not done: these four in RPG III (the report says so; the two physical files
stand alone); the pages of two lists are two programs on two ports; the web
test does not check the mark or the counts on the page; a thing that belongs
to two others; choices ("one of waiting, adopted"), "becomes", and rules on
the state of a thing before an action: these are the next keywords.

## 0.1-dev10 (30 Dec 2026)

* examples/answers/gemini_shelter.p42: Gemini's answer to
  docs/PROMPT_CAT_SHELTER.md, as pasted by Tom Dyer, unchanged: 37
  statements, no unknown statement. It chose the limits, three actions (one
  invented: "hungrier"), the rules, three messages and two labels, and wrote
  "I cannot say:" for the two wishes that cannot be said. It passes in
  python3 (sqlite3 and Ringer), oorexx and rpg3.
* Remarks (REMARK: in the report), from reading that answer: a rule that no
  action can break ("The strokes must not go under 0." when nothing lowers
  it), and a rule on a given value that its limits already say. A remark
  changes no code and opens no point.
* The oorexx test of an action on a listed thing now compares the values
  before and after, as the python3 test does (the weak check noted in dev9).

Not done: a remark cannot see a choice that is odd in the world and right in
the language (Gemini: a new rescue cat starts with a hunger of 0).

## 0.1-dev9 (30 Dec 2026)

Tom Dyer: "Continue" to a harder brief, where the model chooses what to say.
First the two things that Gemini and Luna both wrote "I cannot say:" for.

* "A NAME remembers the day and the time it was added." The list sets the
  value from the clock; nobody gives it; a change leaves it. python3: a
  column `added` and a clock a test can replace. oorexx: kept in the file,
  read with `added(number)`.
* "After I add | change | remove a NAME the screen says TEXT." The list keeps
  what it said (`said`); the web page shows it; on the RPG III screen it is
  the text of line 22.
* Every action of a class on one thing with one value or none can be done to
  a thing in the list, and the list keeps the change: `act(number, action,
  value)` in python3 and oorexx, and a button for each on the web page.
* docs/PROMPT_CAT_SHELTER.md: a brief written as a non-programmer's wish. The
  author must choose names, kinds, limits, starts, actions and rules. Two
  wishes cannot be said (a photo, a colour). examples/shelter.p42 is my own
  answer; examples/prompt_shelter_shapes.p42 is every example sentence.
* tests/test_statements.rex runs the shelter on Ringer (the clock column and
  the update by an action included).

Not done in RPG III: the day and time it was added, and actions on a thing
of the list (they are on the screen of one thing). The report says so.
The oorexx test of an action on a listed thing checks less than the python3
one: it does not compare the values before and after.

## 0.1-dev8 (30 Dec 2026)

Tom Dyer: "You have nosqlserver and the msql front for it." dev7 said the
MySQL table was written and not run because there was no MySQL here. That was
wrong: Ringer (msqlshim 0.22-dev3 over nosqlserver 0.94-dev13) is on the
estate and speaks MySQL's own protocol. The fault was not looking.

* python3: the derived list class runs on sqlite3 or on a MySQL server with
  one code path (`CatList(on_mysql={...})`; the mark of a value is ? or %s).
* The derived test runs the same steps on both when P42_MYSQL=host:port:database
  is set. The cats list: 23 checks on sqlite3 and the same 23 on Ringer.
* The derived web page puts its list on MySQL when MYSQL_HOST is set (the
  same variables as the vibecoded version), else in a sqlite3 file.
* tests/test_statements.rex starts Ringer from ESTATE_PACKAGES, used as it
  is, and runs the list on it; it says "skip" when Ringer or mysql.connector
  is not there.
* examples/answers/gemini_cats.p42: the answer to docs/PROMPT_I_LOVE_CATS.md
  that Tom pasted (15 statements, two "I cannot say:"), unchanged. It passes
  in python3 (sqlite3 and Ringer), oorexx (a file) and rpg3 (records).

* examples/answers/gpt-5.6-luna_cats.p42: Luna 5.6 on light, as pasted, all
  on one line. It passes the same. It showed a fault of mine: two "I cannot
  say:" on one line had one point number between them. Each has its own now.

Not done: the list on AlchemyOS4's own database through SQL; a MySQL server
that is not Ringer was not run against.

## 0.1-dev7 (30 Dec 2026)

Asked for by Tom Dyer: the "I love cats" application as a test, and storage:
"sql on some platforms, files on others, and ... records on others still".

* A list of things, said in sentences: "I keep a list of NAMES.", "I can
  add | change | remove a NAME (to | in | from) the list.", "The newest |
  oldest NAME comes first.", "The list is in the order of the X.", "The list
  is kept.", "The screen shows the list of NAMES."
* Text with limits: "The X is text from LOW to HIGH letters." One fact: the
  width of the stored text, the width of the field on a screen, the check.
* Storage by language, from the one fact (src/Plan42EmitList.cls):
  python3 a SQL table (sqlite3, and the same table as schema_mysql.sql);
  oorexx a file, one line for each thing; rpg3 records: a physical file
  with a key (DESCEND for newest first), a second one for the next number
  and the count, WRITE, CHAIN, UPDAT, DELET, SETGT, READ.
* python3: "The screen shows the list" gives a web page from the standard
  library (wsgiref): forms with the limits of the values, typed text shown
  as text, changes by POST with a token.
* Two new points to clarify: the order of a list and whether it is kept,
  when nobody said. Reply 2 changes the code.
* A base class is now tested by running the facts, like a kind. The fixed
  plan made a thing with 0 for every value, which a value whose limits do
  not hold 0 refused (found by examples/cat_care.p42).
* docs/PROMPT_I_LOVE_CATS.md, examples/i_love_cats.p42 (reference answer),
  examples/prompt_cats_shapes.p42 (every example sentence of the prompt).

Not done: the list in java, c, objc and the rules emitter; a subfile (the
RPG III screen shows one record at a time); the order of a field in RPG III
(a logical file, which AlchemyOS4 does not model); a text shorter than its
least length, when that is over 1, in RPG III; the web page on MySQL itself
(schema_mysql.sql is written and not run: there is no MySQL here); a date
or a thing that backs another in a list; an action on a thing in the list.

## 0.1-dev6 (30 Dec 2026)

* The screen said in sentences: the order, beside, under, labels, the title.
  One layout pass in the RPG III emitter; the test reads each value at its
  own line and column.
* bin/screen_check.rex: the Screen Designer's own reader as a second referee
  for every derived display file. It found three labels that ran into their
  fields; the fields now stand after the longest label.
* New emitter, language "objc" (src/Plan42EmitObjC.cls): Objective-C in
  Apple's style, tested on oorexx_objc_interpreter 0.6. Every example passes,
  with everything Java and C still leave out.
* examples/screen.p42.

Qualified here: tests/test_statements.rex, 82 checks, with the rules engine,
the Objective-C interpreter, the Screen Designer and oorexx_logging in
ESTATE_PACKAGES; with PLAN42_AS400=1 all derived RPG III programs pass on
AlchemyOS4 (reports/local_qualification_alchemyos4.txt).

## 0.1-dev5 (30 Dec 2026)

* New emitter, language "rules" (src/Plan42EmitRules.cls): the same facts as
  business rules declarations for oorexx_cornerman_rules 0.1-dev27 over
  oorexx_business_rules 0.1-dev13. One decision endpoint for each action.
* Each test step from running the facts now keeps what the thing held before
  and after, so another engine can be given the same cases.
* The derived test decides every case with the engine's own RulesDecide.
  examples/full.p42: 9 endpoints, 45 cases, 69 checks, all agree; the engine's
  check says COMPATIBLE for all 9.

Qualified here: tests/test_statements.rex, 73 checks, with the rules engine and
oorexx_logging in ESTATE_PACKAGES; with PLAN42_AS400=1 all derived RPG III
programs pass on AlchemyOS4 (reports/local_qualification_alchemyos4.txt).

## 0.1-dev4 (30 Dec 2026)

* A value worked out from other values: "The X is the A times the B divided by
  100." Operands: "the Y", "the Y of the OTHER", a number, "N percent of the
  Y". Python (property), ooRexx (method), RPG III (a shown field, worked out
  before each showing). Rounding is a numbered point when the formula scales.
* A start value may have a decimal point.
* examples/computed.p42. The prompt has shape 21 and one rule that uses it.

Qualified here: tests/test_statements.rex, 68 checks; with PLAN42_AS400=1 all
derived RPG III programs pass on AlchemyOS4
(reports/local_qualification_alchemyos4.txt).

## 0.1-dev3 (30 Dec 2026)

* The running progress log of bin/plan42.rex goes through the estate's logging
  framework: ToolProgress of oorexx_logging_stream_target 0.1 over
  oorexx_logging 0.7 (one service, one stream target, one rule). It goes to the
  error stream; the report on the output stream is unchanged. Each derived
  test is logged when it starts and when it ends, with the seconds it took.
* The framework is found by PLAN42_LOGGING, ESTATE_PACKAGES, or ../../ in the
  repository. Where it is not reachable the lines are plain text and the first
  line says so. PLAN42_QUIET=1 turns the log off.

Qualified here: tests/test_statements.rex, 65 checks, with the framework
reachable (ESTATE_PACKAGES); with PLAN42_AS400=1 all derived RPG III programs
pass on AlchemyOS4 (reports/local_qualification_alchemyos4.txt).

## 0.1-dev2 (30 Dec 2026)

* "A NAME is backed by a OTHER." (also "backed against"): a thing holds one
  thing of another class, given when it is made. A rule may read
  "the X of the OTHER". This is the rule every outside model had to leave as
  "I cannot say:". Python, ooRexx and RPG III; Java and C leave the class out.
* Python: one refusal class for a package, in rule_broken.py.
* Every test of a kind now comes from running the facts. The fixed plan for
  kinds took for granted that a new thing accepts its first action; a kind
  with a rule of its own may refuse it, and the test then failed for no fault
  in the code.
* examples/backed.p42 and examples/full.p42 (the three accounts, whole).
* The prompt has shape 20 and one new rule that cannot be said, to keep
  testing the way out.

Qualified here: tests/test_statements.rex, 62 checks; with PLAN42_AS400=1 all
derived RPG III programs pass on AlchemyOS4
(reports/local_qualification_alchemyos4.txt).

## 0.1-dev1 (29 and 30 Dec 2026)

First package. Plan42 statements -> the intermediate (facts) -> code.

* Closed sentence shapes read into facts; a sentence with no shape gets a
  question and nothing is derived.
* Emitters: Python, ooRexx, RPG III with a DDS display file; Java and C for
  base classes only.
* Value limits said once: stored kind, validation, input and display.
* Kinds of a class, kinds of an action, refused actions, named single things.
* A table of fees for an action, paid to a named thing.
* A date, and "Before the DATE, ...".
* Notes to self in long form (I must remember, Correction, Idea) and in the
  short form models use in their own thinking (Need, Wait, Could, Good).
* Doubts the engine answers from the facts.
* Plan, clarify, execute, on the Intention Service's states (UNKNOWN, CLARIFY,
  CONFIRM, READY) and reply forms (numbered choices, yes or no, start over).
* bin/thinking.rex: take the statements out of a model's thinking.
* bin/literal_scan.rex: find the "..."x literal trap.
* Answers of GPT Luna 5.6, Gemini and DeepSeek to docs/PROMPT_THREE_ACCOUNTS.md
  are kept unchanged in examples/answers and pass.

Qualified here: tests/test_statements.rex, 56 checks, with python3, ooRexx,
javac and gcc. With PLAN42_AS400=1 and oorexx_as400_platform 0.1-dev42 on
REXX_PATH the same 56 checks run every derived RPG III program on AlchemyOS4:
reports/local_qualification_alchemyos4.txt.

Not done: Java and C for kinds, fees, named things and dates; COBOL and KICKS;
a call to the Intention Service itself.
