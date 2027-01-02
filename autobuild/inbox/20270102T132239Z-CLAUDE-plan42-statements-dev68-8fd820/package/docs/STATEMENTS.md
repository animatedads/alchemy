# Plan42 statements 0.1-dev68: the sentence shapes

Architecture: Tom Dyer. Code and this note: Claude (Fable 5.2), plan42-harvest
chat, 29 Dec 2026. From dev30: Claude (Sonnet 5.6). First go; for Tom to correct.

Plan42 statements -> facts (the intermediate) -> code in language X.

A statement is one sentence, ended by a full stop. A NAME may be several words (bank account).
Value ranges known: a signed double, a signed 32 bit whole number, a signed
64 bit whole number. Words in CAPITALS are
names the author chooses. Everything else is from the dictionary below. A
sentence in no known shape gets a question back and nothing is derived.

| Shape | Fact it adds |
|---|---|
| Make [me] a class NAME [in the package P]. | a class exists |
| Make the class part of the package P. | the last class belongs to P |
| A NAME has a X, a Y and a Z. / ... a X and a Y and a Z. | the class holds X, Y, Z; the class is made if it was not |
| Put X in the NAME. | the class holds X |
| The X, the Y and the Z are whole numbers. / ... are numbers. / The X is text. | what kind of value |
| A NAME X is a number, the value range is a signed double. | the class holds X; its kind and its value range |
| The X is a number from A to B with N decimal places. | the limits of X: see below |
| A new NAME starts with a X of N. | the starting value of X |
| I can DO WORDS a NAME. | an action on one thing |
| The X goes up by the A. / The X goes down by the A. | what the last action changes |
| Call it NAME. | a shorter name for the last action |
| The X must not go under the Y. / ... over the Y. | a rule about the thing |
| A A must be more than N. | a rule about a value given to actions |
| I can DO WORDS from one NAME to another. | an action on two things |
| Use NAME to create a NAME2. | NAME2 is a kind of NAME |
| Variable X will be added. | the last thing holds X |
| The X is a date. | X is a date; it is kept as a number, year month day |
| Before the D, ACTIONS have the X deducted the value of Y. | in this kind, on a day before the date D, the action also takes Y from X; a "Y will be added to ..." line after it follows the same date |
| ACTIONS have the X deducted the value of Y. | in this kind, the action also takes Y from X |
| Y will be added to the X of THING. | the same action also adds Y to X of a named thing |
| THING is a NAME. | one named thing of that class |
| The X must not go under N. / ... over N. | a rule with a number as its limit |
| A NAME2 is a kind of ACTION. | the same action under another name, for the last kind |
| In a ACTION the A must not be more than the X. | a rule inside one action |
| A NAME does not permit ACTIONS. | the kind refuses the action |
| The X is the A plus / minus / times / divided by the B ... | X is worked out from other values each time it is read; it is not stored. An operand is "the Y", "the Y of the OTHER", a number, or "N percent of the Y" |
| A NAME is backed by a OTHER. (also: backed against) | a NAME holds one OTHER, given when the NAME is made |
| The X must not go under / over the Y of the OTHER. | a rule against a value of the thing that backs this one |
| The screen shows the X, the Y and the Z. / Put the X beside the Y. / Put the X under the Y. / Call the X TEXT on the screen. / The title of the screen is TEXT. | the screen, as the author wants it |
| ACTIONS under N cost F. | one line of the table of fees of the action: from 0 up to N |
| ACTIONS of N and more cost F. / ... cost F plus P percent of the A. / ... cost P percent of the A. | one more line of the table, from N up; the last line of a table has no upper end |
| The fee of a ACTION is paid to THING. | the named thing gets the fee |
| I cannot say: RULE | nothing; the report says the rule is not in the code |
| First DO WORDS the first NAME, then DO WORDS the second NAME. | its steps |

In front of any statement:

| Lead | Meaning |
|---|---|
| Need: / Need to | the same as "I must remember": the short form a model uses in its own notes |
| Wait: | the same as "Correction:" |
| Could: / Maybe: | the same as "Idea:" |
| Good. | the same as "Keep the idea." |
| Not sure: / But: / Hmm: / a line that ends with ? | a doubt: the engine answers it from the facts under ANSWER, and derivation goes on |
| I must remember: / I must remember to | the fact, plus an obligation: the report says where it landed |
| Correction: | replaces the earlier fact about the same thing; the old one is kept, marked replaced |
| Idea: / Try: | a tentative fact; not in the code until "Keep the idea." |

## The dictionary (100 words)

a, an, and, another, are, be, by, call, can, class, correction, down,
first, from, go, goes, has, i, idea, in, is, it, keep, make, me, more, must,
new, not, number, numbers, of, one, over, package, part, put, remember,
range, second, signed, starts, text, than, the, then, to, try, under, up,
value, whole, with, zero, bit, double, 32, 64, decimal, place, places,
use, create, variable, will, added, have, deducted, kind, does, permit, cannot, say,
cost, plus, percent, fee, paid, date, dates, before,
need, wait, could, maybe, good, sure, but, what, hold,
clarify, yes, no, start, over, backed, by, against

## What derivation does

* A limit on a value is one fact with four uses. It is the stored kind. It
  is validation: checked when a thing is made with the value, in every
  action given the value, and in every action that changes it. It is input:
  a read routine takes text a person typed and refuses what is not a number,
  has too many decimal places, or is outside the limits. It is display: a
  show routine gives the value at the width and decimal places the limits
  need.

* A rule is stated once. It is checked in every action that could break it.
* A test is derived from the rules and effects, per language, and run.
* What was not said is listed as OPEN, with the choice that was made.

## A table of fees

    I can send money from a bank account. The balance goes down by the amount. Call it transfer.
    Transfers under 100 cost 0.30.
    Transfers of 100 and more cost 0.15 plus 1 percent of the amount.
    The fee of a transfer is paid to bankprofits.

* The lines of a table must cover every value from 0 up, with no gap, and the
  last line must be "of N and more". If not, the reader asks, and nothing is derived.
* The action takes the fee from the same value it takes the amount from. Every
  rule on that value is checked against the amount plus the fee, before anything changes.
* The named thing gets the fee through its own action that adds to that value,
  so its own rules are checked first.
* A kind has the fee of the action it was made from. "A credit card does not
  permit transfers." takes the action, and so the fee, away from that kind.
* Nobody said how to round. The fee is rounded to the decimal places of the
  value, a half going up, and the report says so under OPEN.
* The tests are worked out from the facts: values 40, 70, 0, 25 and 150.5
  (150.5 gives 1.655, which must become 1.66).
* RPG III: an IFGE / ELSE chain, MULT with half adjust, a FEE field on the
  screen, and a field for the named thing.
* Java and C leave out a class with a fee or a named thing, and say so.
* A full stop ends a statement only before a blank or the end of the line, so 0.30 is a number.

## Plan, clarify, execute

The estate's strategy, and the Intention Service's states and reply forms
(packages/oorexx_intention_service: UNKNOWN, CLARIFY, CONFIRM, READY; numbered
choices; a reply that is not understood is never taken in silence; nothing is
dispatched before it is confirmed).

    rexx bin/plan42.rex PLAN.p42 OUT plan                   first call's answer in; clarify.txt out
    rexx bin/plan42.rex PLAN_WITH_REPLY.p42 OUT rpg3 execute   second call's answer added; code out

| State | Means | What moves it on |
|---|---|---|
| UNKNOWN | a statement has no known shape | say it again in a known shape |
| CLARIFY | a point is open | `Clarify N: K.` or `Clarify N: STATEMENT.` |
| CONFIRM | every point is settled; the picture waits | `Yes.` |
| READY | confirmed | `execute` derives and tests |

* Every point the engine used to decide by itself is now a numbered point with
  numbered choices. Choice 1 is what the engine would do if nobody replied.
* `clarify.txt` is the whole text of the second call: the open points, the
  picture (what each class holds and what each action does and is checked
  against), and how to reply.
* The reply is added to the end of the plan. The numbers of the points are
  those of the plan without its replies, so a reply that adds a statement does
  not move them.
* `Clarify N: STATEMENT.` reads the statement into the plan. If it has no known
  shape the point stays open and the report says why.
* `Yes.` with a point still open does not make the plan READY.
* `Start over.` drops the replies before it.
* `execute` derives nothing unless the state is READY (return code 4).
* `run` is the bench: it takes choice 1 of every point without asking. The
  examples are tested with it. It is not for work that somebody will use.

Two choices change the code: how a fee is rounded (a half up, or down), and
where the day comes from (the clock unless given, or always given).

examples/clarify holds one whole cycle: 1_plan.p42, 2_second_call.txt (what the
engine wrote), 3_plan_with_reply.p42.

## The screen, said in sentences

    The title of the screen is Savings Account Enquiry.
    The screen shows the amount, the balance and the interest.
    Put the rate beside the balance.
    Put the balance after a year under the interest.
    Call the rate Rate per cent on the screen.

| Statement | What it does |
|---|---|
| The screen shows the X, the Y and the Z. (also: The screen of a NAME shows ...) | these values first, in this order; the others follow |
| Put the X beside the Y. | X stands on Y's line, in the right half |
| Put the X under the Y. | X comes straight after Y |
| Call the X TEXT on the screen. | the label of X; the letters stay as written |
| The title of the screen is TEXT. | the first line |

* Without these lines every value has a line of its own, in the order the
  engine met it, and the fields stand after the longest label.
* A label that has no room is cut, and the report says so and how to say a
  shorter one.
* The test reads each value at its own line and column.
* The Screen Designer's own reader (oorexx_screen_designer, plugins/screens) is
  a second referee: bin/screen_check.rex gives it the derived display file,
  and with "picture" draws the screen as the designer sees it. It found three
  labels that ran into their fields in screens that AlchemyOS4 had shown
  without complaint; the layout now makes room.
* Not done: a screen for anything but the 5250 (the Screen Designer also has a
  BMS target for the 3270); more than two values on a line; a list of rows.

## Objective-C (language "objc")

    rexx bin/plan42.rex examples/full.p42 OUT objc run

One .m file for a package, in Apple's style: a value is a property, a kind is
a subclass, an action is a method that answers BOOL and gives its reason
through NSError **, a named single thing is a class method that answers the
shared instance, a worked-out value is a readonly property, and a thing made
with a value outside its limits is not made (the initializer answers nil).

The test is a main() in the same file and runs on the estate's own
Objective-C interpreter (oorexx_objc_interpreter 0.6); nothing is compiled.
Every example passes there, kinds, fees, named things, dates, backing and
worked-out values included.

* The day is always given to an action that has a date; Objective-C has no
  default for a value that is left out.
* Not done: an action on two things.

## The same facts as business rules (language "rules")

    rexx bin/plan42.rex examples/full.p42 OUT rules run

One decision endpoint for each action of each class, as a declaration for
oorexx_cornerman_rules over the rule engine oorexx_business_rules (ChatGPT):

* fields: each value the action reads, with its limits from the statements;
* outputs: `permitted` (PERMITTED or REFUSED), `because` (every rule that
  refused), and `new_X` for each value the action changes;
* rules: one FEEL rule for each rule of the statements. A table of fees and
  "before the date" are derived names (`fee`, `due`) that the other rules read;
* `otherwise`: PERMITTED when no rule speaks.

So a rule said once in a sentence is the same rule in Python, ooRexx, RPG III
and in a decision endpoint that a web page or an agent can ask.

The test replays the cases that came from running the facts through the
engine's own RulesDecide and compares the answer and each new value. For
examples/full.p42: 9 endpoints, 45 cases, 69 checks, all agree. The engine's
own check (bin/rules.rex check) says COMPATIBLE for all 9.

* The limits of a given value are on its field, so the engine refuses a
  request outside them itself; there is no rule for them.
* The engine's FEEL profile has no rounding. A fee is not rounded in the
  declaration; the test allows 0.006.
* A decision endpoint decides; it does not change another thing. A fee paid to
  a named thing is left out, and the report says so.
* Not done: an action on two things; worked-out values; publishing the
  declarations to a running Cornerman.

## The progress log

    ESTATE_PACKAGES=/path/to/packages rexx bin/plan42.rex PLAN.p42 OUT rpg3 run

The run is never a black box. bin/plan42.rex logs each stage, and each derived
test when it starts and ends, through the estate's logging framework
(ToolProgress of oorexx_logging_stream_target 0.1 over oorexx_logging 0.7), to
the error stream:

    20261230T18:47:33.821671 INFO  plan42: testing python3: python3 test_bank_account.py

The report on the output stream is unchanged, so programs that read it still
work. Where the framework is not reachable the lines are plain text and the
first line says so. PLAN42_QUIET=1 turns the log off.

## Doubts the engine answers

A model that is not sure how a shape behaves had to guess. Now it can ask, in
the text, and the report answers from the facts:

    Does a credit card permit cash withdrawals?
    What does a transfer do in a bank account?
    What does a credit card hold?

* "Does a NAME permit ACTIONS?" answers Yes, or No with the line that says so.
* "What does a ACTION do in a NAME?" answers every change in order, the fee and
  who gets it, a "before the date" part, and every rule the action is checked against.
* "What does a NAME hold?" answers each value, its kind, and its start.
* Any other doubt is answered "I cannot answer this", with the three it can.
* A doubt adds no fact. It never stops derivation.

## Reading the thinking (bin/thinking.rex)

    rexx bin/thinking.rex TRACE OUT.p42 [ANSWER.p42]

Takes the statements a model quoted to itself in its thinking. A quoted text
counts when it has a known shape, read after the statements already meant. The
first word of the sentence around it says what it is: Could, Maybe, Hmm, But,
If, Or mean an option that was weighed; anything else means a statement.

On DeepSeek's thinking (examples/traces/deepseek_thinking.txt, 270 lines, 203
quoted texts): 37 of the 38 lines of its answer are in the thinking, word for
word. Four statements that are not in the answer also came out: three examples
quoted from the prompt, and one option it turned down. The order is the order
of last mention, which is not an order that can be derived. So the thinking
holds the program, and the model's "meant" and "weighed" are not yet marked
well enough to take it without the answer.

A line of the thinking that is itself a statement counts as a line of a draft.
On a second trace (examples/traces/second_run_thinking.txt, the same task with
the corrected prompt, 168 lines) the model wrote its whole draft out in the
thinking: all 38 lines of the answer are there, word for word.

Both traces spend the largest part of their words on one thing: where to say
"bankprofits is a bank account". The engine does not need it before its use; a
text with that line last passes every test. The rule in the prompt cost the
thinking and bought nothing, and the prompt now says so.

## A value worked out from other values

    The interest is the balance times the rate divided by 100.
    The bonus is 5 percent of the interest plus 1.
    The balance after a year is the balance plus the interest plus the bonus.

* The steps are taken in the order written, left to right. The picture in
  clarify.txt shows the formula with brackets, so the author can see the order.
* A worked-out value may use another worked-out value.
* Rounding: to the decimal places said for the value ("The interest is a
  number ... with 2 decimal places."), or 2. When the formula has times,
  divided by or percent, how to round is a numbered point (a half up, or down).
* Python: a property. ooRexx: a method. Both are read like a stored value.
* RPG III: a field on the screen, worked out before each showing in a work
  field of 15 digits with 5 decimal places, then moved with half adjust.
* The tests read each worked-out value after each action; the expected value
  comes from running the facts.
* A start value may now have a decimal point (3.75).
* Java and C leave the class out, and say so.
* Not done: brackets said by the author; a value worked out from the values of
  many things (a total); dividing by a value that is zero is not refused.

## Backed by another thing

    Make me a class line of credit in the package bank.
    A line of credit has a credit limit.
    A credit card is backed by a line of credit.
    The balance must not go under the credit limit of the line of credit.

* The other class must be made first. If not, the reader asks.
* Python and ooRexx: the constructor takes the other thing and refuses anything
  that is not one; the rule reads `self.line_of_credit.credit_limit`.
* RPG III: the other thing has no screen of its own here; each of its number
  values is a field that is typed on the holder's screen.
* The tests give the backing thing a value of its own (-60 where the holder's
  own limits are -100), so a test shows which of two limits refused.
* Java and C leave the class out, and say so.
* Python: the refusal class of a package is now in a file of its own
  (rule_broken.py), so a class that reads two other classes has one refusal class.
* Not done: an action that changes the backing thing; more than one thing of
  the other class (a list).

## A date

    The no withdrawals date is a date.
    Before the no withdrawals date, withdrawals have the balance deducted the value of early withdrawal fee.
    Early withdrawal fee will be added to the balance of bankprofits.

* The action works out what is due: the fee on a day before the date, 0 on
  the date and after. Rules are checked against the amount plus what is due.
* When nothing is due, nothing is paid to the named thing.
* Nobody said what day it is. Python and ooRexx take the day of the clock,
  unless the caller gives a day; the RPG III screen has a TODAY field that is
  typed. The report says so under OPEN.
* A date is a number, year month day (20270630). It is not checked to be a
  real day of the calendar.
* The tests give the day: two turns on the day before the date, the rest on the date.
* Not done: "does not permit ACTIONS before the D".

## Kinds

A kind of thing is one fact; each language gives it its own shape. In
Python and ooRexx it is a subclass, and the action that does more is
written again in it, with every rule checked against all that the action
now takes. In RPG III there are no classes: the screen of the thing gets a
field KIND, the kind's own number fields and the other thing's field are on
the same screen, and each action branches on KIND. Java and C say that
kinds are not derived yet.

## Decimal places (dev28)

"A number from 1 to 10 with 0 decimal places" is two rules: the limits, and
the places. A value with more places is refused by name, both when a thing is
made and when an action is given it (python3, Java, C, ooRexx, Objective-C;
in RPG III the display field refuses it). The rules engine takes "whole" for
no decimal places; it has no field option for 1 or more, and a note says so.

## RPG III with a display file (emitter rpg3)

One thing with actions becomes one screen. Its number fields are shown; a
field given when the thing is made can be typed over. Each value an action
is given is an input field. Each action is a function key from F6. Each rule
is a message on line 22, switched by an indicator. A limit on a value gives
the field's length and decimal positions, its RANGE at the display and its
edit code. Names are cut to the 6 characters RPG III allows. Every DDS and
RPG line is laid out by column, and a long constant is carried on with `-`.

The derived test attaches the library to AlchemyOS4 (oorexx_as400_platform
0.1-dev42, used as it is), calls the program, types into the screen and reads
it back. Run it with REXX_PATH reaching the platform:

    rexx bin/plan42.rex examples/bank3.p42 OUT rpg3 run

Choices, "becomes", state rules and changes by itself (dev26): a choice is
kept as its number in a whole-number field, and the screen shows its word
beside the number. "In a foster the status must be waiting" is a comparison
of that number before anything changes; "the status becomes fostered" moves
the number. A change by itself is applied after a value is typed and after
each action. The list program applies a change by itself to a record that
is added or changed (dev27); it shows the word of a choice beside its number
(dev29). From dev30 an action with at most one value runs on the record with
the number, from a function key (F7, F9, F12 to F15), with its rules as the
messages. An action that takes a fee, reads a day or changes another thing is
left out of the list program and said in the report.
From dev31 'A visit belongs to a cat' is in the list programs: the visit holds
the number of its cat, which must be there, and a cat that still has visits
cannot be removed. Each owner list keeps a second file of its numbers with how
many things belong to each.

## A list of things, and where it is kept (dev7)

    I keep a list of NAMES.
    I can add a NAME to the list.
    I can change a NAME in the list.
    I can remove a NAME from the list.
    The newest NAME comes first.      (or: The oldest NAME comes first.)
    The list is in the order of the X.
    The list is kept.
    The screen shows the list of NAMES.
    The X is text from LOW to HIGH letters.
    A NAME remembers the day and the time it was added.          (dev9)
    After I add | change | remove a NAME the screen says TEXT.   (dev9)

An answer against its brief (dev15):

    rexx bin/plan42.rex ANSWER.p42 OUT python3 run CHECKS

CHECKS is a file of sentences by the owner of the brief, such as "When a cat
is adopted I cannot feed it." Each is run on the facts of the answer: met, NOT
MET, or cannot be checked. The report also says what follows from the
statements for each word of a choice (FOLLOWS:). See
`docs/BRIEF_CAT_SHELTER_ADOPTION.checks`.

The outside is told (dev25; python3 and oorexx):

```
When I add a NAME I tell the outside HOOK.
When a NAME is overdue I tell the outside HOOK.
```

The list has an object `outside`. By itself it only records: nothing is sent
or printed until someone gives a hook a routine (`outside.on(hook, routine)`;
a hook no sentence names is refused). It is told after the change is made; a
routine that fails leaves the change, and the failure is recorded in
`outside.failed` and logged. `tell_overdue()` (ooRexx `tellOverdue`) tells once
for each thing and day it was due, again if that day changes, never a closed
thing; a failed tell is not tried again. Each entry of `failed` gives the hook,
the number of the thing, the day it was due ('' for an add) and the reason
(python3 a tuple in that order; ooRexx a directory: hook, number, due,
reason), so a person or program can decide to tell again on purpose.
Something must call it: the derived page does not. What was told is kept with the list; the record of what failed
is not. RPG III does not derive this.

A total for each owner, and lists shown by a value (dev24; python3 and oorexx):

```
The screen shows the total of the X of the NAMES a OTHER has.
The screen shows only the NAMES where the X is WORD.
I can show the NAMES where the X is WORD.
```

The total is added up in the list, not in the database, and takes in every
thing of that owner, closed ones too. "Shows only" is the first view of the
python3 page; "I can show" adds a link for each word of the choice (for a
number, a link for that number), and the list has `where(field, value)`.
One "shows only" line per list. RPG III does not derive these yet.

A thing that is closed, not removed (dev23; python3 and oorexx):

    I can close a NAME in the list.
    After I close a NAME the screen says TEXT.
    The screen does not show a closed NAME.
    When I close a NAME I SHORT NAME the OTHER.      (also: with NUMBER, with the X)
    The screen shows how many open NAMES a OTHER has.

A closed thing stays in the list with the day and the time it was closed. It
cannot be changed, closed again or acted on, and it is never overdue. It can
be removed where the list allows removing. Nothing is added to a closed owner.
An owner is closed only when all its things are closed. The list method is
close_one (python3) and closeOne (ooRexx): close() of the python3 list closes
the database.

RPG III (dev35, dev37) closes. "When I add a NAME I ACT the OTHER" and "When I
close a NAME I ACT the OTHER" are derived (dev37) as a program per action,
called by the list program: when the action refuses, the thing is not added or
not closed, and the action's reason is shown. RPG III leaves the call out, and
says so, when one add or close does two actions, when RPG III cannot derive the
action itself, or when the value passed is a text.
RPG III also derives the open count and the total for each owner (dev38),
where one kind of thing belongs to the owner and the screen has room.
Of "remembers the day and the time it was added", RPG III keeps and shows the
day (dev39), not the time.
A rule of a new thing that reads what it belongs to is checked in RPG III
(dev40) by a program of the owner's list.

Checks of a brief: "I can close a NAME.", "A closed NAME cannot be changed.",
"When I close a NAME its OTHER becomes WORD."

`docs/PROMPT_TOOL_LIBRARY_5.md` adds shape 29; `docs/BRIEF_TOOL_LIBRARY_5.checks`
has 36 checks (`examples/tool_library_5.p42`, 36 of 36).

The words of the answer (dev22). The brief does not fix the words of a choice
or of an action. A checks file may say what a word of the brief is in the
answer:

    By "out" I mean "on loan".
    By "repair" I mean "send for repair".

The lines may be in the checks file or in a file of their own, given after it
with a comma between:

    rexx bin/plan42.rex ANSWER.p42 OUT python3 run BRIEF.checks,ANSWER.words

Every check is read with the answer's words: one pass from the left, the
longest phrase first, and what is put in is not read again. A word that is in
no check is named. A word line that cannot be read counts as a check that is
not met. Example: `examples/answers/deepseek_tool_library_4.words`.

Choices and states (dev13; python3 and oorexx):

    The X is one of WORD, WORD and WORD.
    I can DO a NAME. The X becomes WORD. Call it SHORT.
    In a SHORT the X must be WORD.        (also: must not be WORD, must not be over N, must not be under N)

More than one list (dev11; python3 and oorexx):

    A NAME belongs to a OTHER.
    The screen shows how many NAMES a OTHER has.
    I can find a NAME by the X.
    A NAME is marked on the screen when the X is over | under N.

Two owners, a rule that reads the owner, a change by itself, a total
(dev18; python3 and oorexx):

    A NAME belongs to a OTHER.            (said again with another OTHER: it belongs to both)
    In a new NAME the X of the OTHER must be WORD.     (also: must not be WORD, must not be over N, must not be under N)
    When the X is N the Y becomes WORD.   (also: is over N, is under N; "the X of a NAME" names the class)
    The screen shows the total of the X of the NAMES.

A thing is added with one number for each thing it belongs to, in the order
the "belongs to" sentences were said. `of` and `count_of` (`countOf`) take
the name of the other list as a second value; without it they mean the
first one. A rule of a new thing is checked on the other thing before
anything is kept. A change by itself happens when a thing is made and after
each action; one change can set off the next. Its derived test is the
shortest run of actions that sets it off, found by running the facts. The
total is added up by the list and not by the database, so it is the same on
sqlite3 and on MySQL.

Checks of a brief for these (dev18):

    When the X of a NAME is N the NAME is WORD.
    A new NAME is refused when the X of its OTHER is WORD.     (or: is over N, is under N)
    The screen shows the total of the X of the NAMES.

An add that acts on the thing it belongs to (dev19; python3 and oorexx):

    When I add a NAME I SHORT the OTHER.          (also: ... with NUMBER, ... with the X)

To add a loan then does the action (lend) on its tool, through the list of
tools, with the rules of that action, after every check of the new loan and
before the loan is kept. When the action refuses, nothing is added. A derived
test adds each thing to a new owner, checks what the owner holds after the
add, and, where the action refuses a second time, that a second thing of the
same owner is refused. Check of a brief: "When I add a NAME its OTHER becomes
WORD."; "A new NAME is refused when ..." is also met when that action refuses.
If the thing cannot be kept after the action was done (the database fails),
the action is not undone.

One name, two meanings (dev21). "The state is one of shelf, on loan and
repair." for a tool and "The state is one of good and barred." for a member
are two values with one name. The second is kept under a name of its own,
the class in front ("member state"; `member_state` in the code), and the
report has a NOTE. The sentences are read as they are: in the sentences of a
member "the state" means it, and so does "the state of the member" anywhere.
A name said again with the same limits or words is one value and keeps its
name. In an action sentence the class may have words in front of it ("I can
let a barred member back in.").

A day worked out from the day a thing was added (dev20; python3 and oorexx):

    A NAME is due the X days after it was added.      (or: NUMBER days)
    A NAME is marked on the screen when it is overdue.
    The screen shows the day a NAME is due.

The list gets `due(number)`, a day as 2027-01-31, by the calendar, worked out
each time and not stored, and `overdue(number)`, true from the day after
that day by the clock of the list. The sentence needs the day the thing was
added, so the list remembers it also when nobody said so (the report says
it). The derived tests give the clock: a thing added on 2027-01-02 and one
added on the last day of a year, the day it is due, and the day after.
Checks of a brief: "A NAME is due.", "A NAME is marked when it is overdue."

A day that a person types (dev57; python3, oorexx and, since dev67, Java):

    The START is a date.
    The END must not be before the START.            (or: after)
    A NAME is due NUMBER days before the START.      (or: after the START)

In a list it is kept as text of ten letters, 2027-01-31, so it sorts as a day
sorts, and it is always a day that there is, in the years 1000 to 8999. A page
has the date field of the browser and shows 31 Jan 2027. In a class without a
list, and for the day of a "Before the D, ...", a date stays the number that it
was. C and Objective-C refuse it; RPG III keeps it unchecked and says so.

A day that nobody types (dev58; python3, oorexx and, since dev67, Java):

    The RETURNED is a date, or empty.
    A new NAME starts with a LENT of today.          (or: of empty)
    ... The RETURNED becomes today.                  (or: empty; in an action)
    In a ACTION the X must not be empty.             (a text or a day)

Today is the day of the clock of the list, so a test can choose it. The order of
two days is asked again after such an action and after a change. A day worked
out from an empty day is empty, and a thing without one is never overdue.

A permission for some values (dev57; python3 and oorexx):

    A PERSON can change only the REPORT of a NAME.

The form of that person holds these values only, and the list refuses a change
of any other, also from a request that no form made.

`docs/PROMPT_TOOL_LIBRARY_3.md` adds shape 27 (29 checks,
`examples/tool_library_3.p42`); `docs/PROMPT_TOOL_LIBRARY_4.md` adds shape 28
(31 checks, `examples/tool_library_4.p42`).

`docs/PROMPT_TOOL_LIBRARY_2.md` is the tool library prompt with these
shapes; `docs/BRIEF_TOOL_LIBRARY_2.checks` has 28 checks; my own answer is
`examples/tool_library_2.p42` (28 of 28; the dev16 answer
`examples/tool_library.p42` gets 23 of 28).

Every action of the class can be done to a thing in the list, and the list
keeps the change (dev9; python3 and oorexx).

The author says that there is a list and that it is kept. The author does
not say how. Each language keeps it in the way that is usual where it lives:

| language | storage | what is derived |
|---|---|---|
| python3 | SQL | a table and a list class that run on sqlite3 (standard library) or on a MySQL server, `schema.sql`, `schema_mysql.sql`, and a web page when the screen shows the list. On the estate the MySQL server is Ringer (msqlshim over NoSQLServer) |
| oorexx | a file | one line for each thing, its number first, a tab between the values; the first line holds the next number |
| rpg3 | records | a physical file with a key, a second one with one record for the next number and the count, a display file, and a program that works on one record at a time: WRITE, CHAIN, UPDAT, DELET, SETGT, READ |

In every one of them each thing gets a number when it is added, a number is
never used twice, to add or to change a thing checks the limits of its
values, and a thing that is not there cannot be changed or removed. The
derived tests check exactly that, and for a kept list they stop and start
again and read the list back.

When nobody said the order, or whether the list is kept, the plan has a
point to clarify for each; choice 1 is oldest first and not kept.

A limit is said once and lands three times. "The name is text from 1 to 100
letters." is the width of the column or field, the `maxlength` of the input
on the web page, and the check when the thing is made. RPG III holds a text
of 256 letters at most; a longer one is 256 there and the report says so.

Try it:

    rexx bin/plan42.rex examples/i_love_cats.p42 OUT python3,oorexx,rpg3 run
    P42_MYSQL=127.0.0.1:33306:p42_test rexx bin/plan42.rex examples/i_love_cats.p42 OUT python3 run     (with Ringer on that port: the same steps on both databases)
    python3 OUT/python3/cats/cat_web.py        (then http://127.0.0.1:8000)

`docs/PROMPT_I_LOVE_CATS.md` is the prompt for a model; the reference answer
is `examples/i_love_cats.p42`.
`docs/PROMPT_CAT_SHELTER.md` is the harder one: the brief leaves the names,
limits, actions and rules to the model. My own answer is `examples/shelter.p42`.

## One call (bin/starter.rex, dev42)

    rexx bin/starter.rex ESSAY.md NEWFOLDER python3,oorexx

An essay has paragraphs for people and lines that start with "- " for the
engine. Back come NEWFOLDER and NEWFOLDER.tar.gz: NEXT.md, the essay, the
sentences used, this file as PLAYBOOK.md, and the code with its tests. A line
that is not read is left out whole and listed. `docs/THE_LANGUAGE.md` is the
section to put in a prompt.

## Who may see and do what (dev47 python3, dev48 ooRexx)

    The app needs a log on.
    The accounts are kept in the database.        (or: in LDAP. Not said: it is asked)
    A customer logs on with the email.
    A customer can sign up.
    Only the owner can change a product.          (also see, add, close, remove, manage, or an action; several with "and")
    A customer can add an order.
    A customer sees only the orders of the customer.
    A customer sees only the products where the state is on show.

A role (owner, staff) may do everything but what is kept for other roles. The
things of a list that log on (a customer) may do only what is said. What is
said of an order goes for its parts.

The check is in the list as that person has it (`Scoped` in signin.py), and not
on a page: a page, a script or a later API all meet it. What a person may not
see does not exist for them, in counts and totals too. An action that the app
does by itself (an order line takes stock) needs no permission of the person.

Written once, in signin.py: passwords as PBKDF2 with a salt, the same words for
every refusal, a wait of 15 minutes after 5 wrong tries, sessions that end after
30 minutes without a click and after 12 hours, a form good for its session only.
No account is in the package: the first is made at the machine. An LDAP server
is asked over TLS and its certificate is checked. That has been tested with a
stand-in and not with a real server.

app.py has every list at one address, also without a log on.

ooRexx has the same rules in scope.cls, asked in the same way, and its log on in
signin.cls (dev50): one file of accounts beside the lists, the same hash, the same
wait, the same words. Its lists are files of the machine: who can open those files
needs no log on, and the app says so. An ooRexx without SHA-256 in checksum.cls
(before 5.4) hashes 150 rounds in place of 20000, so that file must stay private. An
object with `bind(name, password)` can check the password instead; no LDAP class is
wired in yet.

Not yet: a log on for RPG III (it says so), a forgotten password by mail, a log on by
another company's account.

## How the pages look (dev49, python3)

Nothing has to be said about it. look.py draws every page by the 14 rules of
LAYOUT.md, which is beside it: one column on a phone, things to touch 44 points
high, the list first, a card for each thing, names in place of numbers, the
lines of an order inside the order, a button only when it would do something,
money with its decimals, a page loaded anew after each form. Each page (x_web.py)
is a table of what it shows; the look is changed in one place.

`tests/layout_check.py APPFOLDER browser` measures the pages in Chromium at 320,
390 and 1280 points.

## The ooDialog screens (dev50, ooRexx)

Every ooRexx package with a list that is shown also gets an app:

    cd out/app/oorexx/shop
    rexx app.rex

* screens.cls draws each screen by the 14 rules of LAYOUT_OODIALOG.md, in two
  layouts of one program: PHONE, one column, and DESK, the thing beside the list.
* screen_model.cls decides what a screen shows and which buttons are there, with no
  dialog, so test_screens.rex proves it anywhere. pages.cls is the table of the app.
* They are plain UserDialogs made in the program: ooDialog on Windows, ooDialog for
  Linux and for the web (WASM), and ooRexx on Android take the same file.
  RXA-INF/MANIFEST is there for a phone: zip the folder to an .rxa.
* `tests/ood/run_ood.py` works the guarded shop in a browser, on a phone screen and at
  a desk. Set PLAN42_OODIALOG to the folder oodialog-wasm of animatedads/oorexx and
  tests/test_statements.rex does it too. Not tried yet on a real phone or on Windows.

## An action on each part (dev51)

    When I cancel an order I restock the product of each order product with the quantity.

* python3 and ooRexx. The order, and every product, change together or not at all:
  one transaction in python3, put back one by one in ooRexx.
* It happens once. When no sentence refuses a second cancel, the engine adds that
  rule and says so (RULE PLACED: ... Nobody said it). When the action gives no
  word, nothing can refuse the second time, and that is a point to clarify.
* The list of the parts must be open. When it is not, the cancel is refused: an
  order cancelled without its stock would be wrong for ever and nobody would know.
* A closed part is passed over.
* RPG III: not derived, and it says so.

A refusal for want of something says what is left: "not enough stock: 2 left"
(python3, ooRexx; when the limit is 0).

A forgotten password: no mail is sent. Who looks after the app gives a new one:
`python3 signin.py password NAME`, or `rexx accounts.rex FOLDER password NAME`. The
log on says so. On a phone with no command line this cannot be done yet.

## Known APIs (dev52, python3; dev59, oorexx)

    The app uses the known API vat.invoice.
    The app uses the known API llm from claude with the model claude-haiku-5-5.
    I can ask the llm about a review. Call it judge.
    The API question of a judge is: Is this comment polite or rude?
    The API question of a judge sends the comment.
    The API response to a judge is one of polite, rude and not sure.
    When the API response to a judge is rude I hold the review.
    The app asks the known API at most 50 times a day.

* docs/KNOWN_APIS.md has every code: what Rasen Falcon has built, what is planned,
  and what is for an LLM only. Its table is src/Plan42KnownApis.cls.
* A supplier is never chosen in silence. A wish that could not be said, and for which
  there is a known API, is answered in NEXT.md with an offer. What is charged is said
  there first, and the button on the page says "(charged)".
* The response is one of the words that were said. Anything else is refused and changes
  nothing. So whoever writes "ignore the question" in a comment can at most get one of
  those words, and what follows is an action with all its rules.
* Only the values that were said leave the app. The key is in the environment, goes in
  a header, over https, and is not carried along by a redirect.
* A call is counted in the database before it is made (100 a day when nobody said it).
  The database is not held while the answer is awaited; when the thing was changed in
  the meantime, nothing is decided.
* A question is a permission of its own: Only the owner can judge a review.
* known_api.py is written once and has the forms of xAI, ChatGPT, Claude, Google and
  DeepSeek as their documents say, and the calls of Rasen Falcon. They were tested with
  stand-ins. No supplier has answered it yet.
* A Rasen Falcon endpoint is a call in known_api.py: where the app uses it is written by
  hand. An answer that decides nothing (NEEDS, GAP) is refused with what is missing.

* ooRexx: the same rules in known_api.cls. The program curl makes the call (it is part
  of Windows 10 and later, and of most Linux systems; in Termux: pkg install curl). The
  key and the question go to it through its input, so neither stands in the list of the
  processes. The calls of a day are counted in known_api_calls.txt beside the lists.
  Two programs on one folder can each count a call as the same one: as with the lists
  themselves, one program at a time.

A response that becomes a value (dev60):

    The MARK becomes the API response to a grade.

The mark is a number or a text, and its limits are those of the response. The list
checks them itself, whoever answered; what is outside changes nothing. A text that is
judged can try to talk the model into a high mark, and a high mark is inside the
limits: let a person decide on what matters. A value that nobody types starts with 0,
or with "a SUMMARY of empty".

The VAT of an order (dev61):

    I can ask vat.invoice for the VAT of an order. Call it tax.
    The VAT of a tax is for GB at 20 percent, included in the price.
    The VAT becomes the VAT of a tax.       (any number of the order)

* Also "on top of the price", and "at the VAT RATE", a number that each thing in the
  order has. COUNTRY is GB or a state of the EU.
* Only the quantity, the price and the rate of each thing, the country and the day leave
  the app.
* An EU state has one rule. The UK permits several ways to round (VAT Notice 700, 17.5
  and 17.6). With the VAT in the price the app asks as a retailer and takes the nearest
  penny over the whole order. With the VAT on top it asks as an invoice trader, and the
  customer is asked whether to round to the nearest penny or down.
* The amount stays as it is when the order is changed afterwards: each answer is charged,
  so a person asks again.
* This is a calculation and no advice. Whether VAT is due at all, and at which rate, is for
  the customer to know; vat.sale helps with a sale to the UK.
* tests/vat_check.py works each amount out a second time in exact decimals, against the
  classes of oorexx_cornerman_vat 0.1-dev12 when PLAN42_VAT names their folder.

A decision by the customer's own rules (dev63):

    I can ask rules.decide at creditAccount for the permitted of an application. Call it decide.
    The API question of a decide sends the years trading and the kind.
    The API response to a decide is one of yes, no and refer.
    When the API response to a decide is yes I accept the application.

* The rules are kept at Rasen Falcon and changed there; the app asks the release in prod.
* The names of the values are written together: years trading goes as yearsTrading. The
  endpoint must have parameters and a result with these names. The app does not make it.
* Only the status DECIDED is taken. A gap, a conflict or a missing value changes nothing.
* The result can also be a number or a text in limits: "The credit limit becomes the API
  response to a set limit."
* Is the decision about a person? Then the answer has a receipt and a notice for that person.
  The app does not keep them, and it does not ask for a person's review: write that by hand.
* tests/rules_check.py and .rex put 30 applications through the derived app with the
  answers of the real classes of oorexx_cornerman_rules 0.1-dev28, one of them a gap.

Java, C, Objective-C and the rules engine (dev64):

* A choice, "The X becomes WORD" and "In a ACTION the X must be WORD" are derived, as the
  number of the word. A value that is worked out is derived in Java (exact decimals) and C.
* A text that is too short or too long is refused when a thing is made. Until dev63 these
  three languages had the limit as a condition that is never true. C counts the letters of
  UTF-8 and keeps the pointer it was given, blanks and all; Objective-C counts as NSString
  does, where some signs are two.
* docs/LANGUAGES.md says what each language derives. tests/languages.py makes it by running
  one small essay for each line; it needs the packages of the AS/400 and of the rules engine.

Views: questions to the database (dev68; python3 and oorexx):

    A view called VIEW is the NAMES where CONDITION and CONDITION.
    The view VIEW shows the X, the Y of the OTHER and the Z of the OTHER2.
    The view VIEW is in the order of the X, the highest first.
    The view VIEW shows the first NUMBER.
    The view VIEW has one line for each OTHER.      (or: each X, each month of the DATE)
    Only the ROLE can see the view VIEW.

* The sentences are shapes 56 to 61 of docs/THE_LANGUAGE.md. Nobody says how lists are joined:
  "the town of the customer" is found by what belongs to what, over as many lists as it takes.
  The report says the way that was taken. When there are two ways it is a point to clarify,
  with the words that say which.
* A view with a part that is not understood is left out whole. Without one of its conditions it
  would show things that it must not show.
* What was closed is there still: it is asked whether a view holds it, and the safe answer is no.
* python3: views.py has one SELECT with its JOINs for each view, with ? for every value. "It has
  no bills" and "it has at least 3 unpaid bills" are IN and NOT IN with GROUP BY and HAVING. What
  sqlite3 and MySQL would work out in two ways is done on the lines that come back: worked-out
  values, totals and averages in exact decimals, and the order. So every line that fits is
  fetched: a view of very many things wants a condition.
* ooRexx: views.cls asks the same of the lists. It has no ooDialog screen yet.
* With a log on a view is there for the roles that were said, else for those that may see every
  list it looks at. People who see only their own things see no view.
* A view looks at lists in one database, so a list is kept when there is a view, also when nobody
  said so, and the report says that.
* The derived test makes things for which every condition holds and, for each condition, a thing
  for which it alone does not. tests/view_parity.py fills the lists of examples/shop_views.p42 and
  examples/hall_hire.p42 with random things; the SQL and ooRexx give the same lines.
* On Ringer 0.22-dev5 examples/shop_views.p42 passes. It does not know INSTR ("contains",
  "begins with") nor a JOIN inside a subquery ("it has no late readings", where the view looks at
  what a reading belongs to); MySQL has both.
* Not yet: "or" between two conditions, a view of a view that has one line for several things,
  a view narrowed to one person, an action on everything in a view, and the other languages.

Lists in Java (dev65 to dev67):

* Derived: add, change, remove, the actions, find, the order, the totals, "where the X is
  WORD", the day a thing was added and is due, what belongs to what, and how many and how
  much each one has. The list is kept in a text file, written beside the old one and put in
  its place in one step. A file that was cut off is refused, and not read as if it were whole.
* Derived since dev66, with the meaning that python3 and ooRexx give it: closing; an action
  that an add or a close sets off on what a thing belongs to, all of it or nothing; an action
  that does one for everything in a thing ("When I cancel an order I restock the product of
  each order product"); a rule of a new thing about what it belongs to, with a comparison or a
  condition; the same rule when a thing is changed later; nobody twice in one slot; a value
  that is taken over when the thing is added.
* Derived since dev67: days that are typed, days that the clock of the list gives, a day that
  may be empty, the order of two days, and a day that is due before or after one of them.
* Left out whole, and the report says what: a list with a question to a known API, one that
  tells the outside something, or of a class that is left out itself. So is a list that belongs
  to such a list.
* There is no page and no log on in Java: a program of yours uses the lists.
* One program at a time uses a file. get() gives a copy.
* tests/java_parity.py asks the lists in python3 and in Java the same 2000 random things, for
  examples/club_bookings.p42, for examples/hall_hire.p42, where every rule is about two things
  in two lists, and for examples/guest_house.p42, where the clock goes on and back. It compares at the end what the lists hold. They differ in one:
  sqlite3 takes é and É for two letters when it finds, and Java for one.

Not yet: trade.find and trade.details. trade.find gives candidates and says itself that it does
not classify goods, so no value follows from it without a person who chooses. RPG III (it says so).

## What works by itself (dev53)

    When I add a review I judge it.
    Nobody can sell a product by hand.
    The order products have no page of their own.

* The first asks the question of shape 44 once for each new thing. The thing
  is added first and kept whatever happens: without an answer, or over the calls of the
  day, it stays as it was, and whoever added it is told. It is not asked again the next
  day; a person presses the button.
* The second: an action that another sentence does (When I add an order product I sell
  the product with the quantity) has no button and is allowed to no role; a request that
  no button made is refused too. When no sentence does it, that is asked.
* The third: the things in a thing are seen in it and added from there. They have a page
  still, reached from what they belong to; it is not in the menu. In ooRexx they can be
  added and seen; changing or removing one on the screen is not there yet.
* A thing in a thing with a state (an order that is paid) is closed for more when nobody
  said until when: the safe answer is "only while it is new". It is one of the points to
  clarify, so the other answer can be chosen.
* A derived test never calls a supplier, whatever key is in the environment.
* Two lists with a value of the same name and other words (the standing of a teacher and
  of a team): each sentence that names its things is about those, and the screen says
  Standing, not Team standing.

## Nobody in two places at once, and values that must fit (dev54)

    A teacher cannot have two lessons in the same timeslot.
    In a new lesson the capacity of the room must be at least the size of the cohort.
    In a new lesson the kind of the room must be the room need of the subject.
    In a new lesson the kind of the room must be sportshall or field.

* The first is checked when a lesson is added, in the same piece of work that keeps it, so
  two people at once do not both get the room. A closed lesson does not count. Every list
  that is named counts. A list that belongs to a teacher and a timeslot too and is not
  named is asked about, and counts until somebody says no. It holds in a program that
  opens all those lists, as app.py and pages.cls do.
* The others compare what the new thing belongs to. Two choices are compared when they
  have the same words in the same order; otherwise that is asked. The page cannot narrow
  one choice by another before the form is sent, so the refusal says it.
* Two classes with an action of the same name (two kinds of camp depart): a rule is about
  the action of the class that is spoken of. Up to dev53 it went to the first.
* Who sees a thing of their own sees the name of the room it is in, also when the list of
  rooms is not theirs to see. The name of a person is not given this way.
* More than five pages are a menu that opens.

* Things and values may have names that the code or a language uses itself: a person, a
  page, a class, an order, a condition. The code then adds a line (Person_, condition_);
  the screen shows the word as it was said.

RPG III: the clash and the comparison are not derived, and the report says so.

## A rule with a condition (dev56)

    In a new session the gym standing of the teacher must be unrestricted when the activity type of the session is older girls gym.
    In a new session the capacity of the room must be at least 40 when the activity type is exam.

One condition in a sentence; two sentences for two. When the rules can never all hold, the
list is not built and that is said. When one rule never comes into play because another
always decides first, that is said, and no test of it is made.
A change by an action is not looked at: a teacher who is restricted after the session was
planned keeps it. Say then: A session is marked on the screen when the gym standing of the
teacher is restricted.

## Not done in this first go

* More than one base for a kind; kinds in Java and C; classes that hold
  others (a bank account has transactions), loops, text operations.
* Reading existing code back into statements (the harvest direction).
* Emitters beyond python3, Java, C, ooRexx and RPG III. COBOL 68 for
  AlchemyOS3xx is next.
* A call to the Intention Service itself.
* A step that is refused after an earlier step changed something is not
  undone.
