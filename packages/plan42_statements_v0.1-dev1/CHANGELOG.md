# plan42_statements

Architecture: Tom Dyer. Coding: Claude (Fable 5.2), plan42-harvest chat.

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
"backed by" another thing; logging through oorexx_logging; a call to the
Intention Service itself.
