# plan42_statements

Architecture: Tom Dyer. Coding: Claude (Fable 5.2), plan42-harvest chat.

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
