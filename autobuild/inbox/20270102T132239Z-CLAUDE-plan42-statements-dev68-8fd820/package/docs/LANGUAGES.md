# What each language derives

Measured with plan42_statements 0.1-dev68 by `python3 tests/languages.py bin/plan42.rex OUT`: one small essay for each line, derived and its derived test run. **yes**: everything in it is there and its test passes. **in part**: some of it is left out, and the report says what. **class only**: the thing and its actions are there and tested; the list, its storage, its screen and what is said of the list are not. **no page**: the list, its storage and its rules are there and tested, and there is no screen. **no**: nothing is written, and the report says why. Rules: a declaration decides on an action, so the limits of a text, which count when a thing is made, are in no row of that column.

| What is said | Python | ooRexx | RPG III | Java | C | Objective-C | Rules |
|---|---|---|---|---|---|---|---|
| **A thing and what it may do** | | | | | | | |
| a class with texts and numbers in limits, and an action | yes | yes | yes | yes | yes | yes | yes |
| a text that is too short or too long, when a thing is added | yes | yes | in part | no page | class only | class only | class only |
| a value that is worked out: The room left is 9000 minus the level | yes | yes | yes | yes | yes | yes | yes |
| a limit in an action: The level must not go over 8000 | yes | yes | yes | yes | yes | yes | yes |
| one of some words, and an action that changes it | yes | yes | yes | yes | yes | yes | yes |
| In a fill the state must be open | yes | yes | yes | yes | yes | yes | yes |
| **Days** | | | | | | | |
| a date that is typed | yes | yes | in part | no page | no | no | no |
| a date, or empty, and The X becomes today | yes | yes | no | no page | no | no | no |
| due some days after it was added, and marked when overdue | yes | yes | in part | no page | class only | class only | class only |
| **A list with a screen** | | | | | | | |
| a list that is kept, with add and its actions | yes | yes | yes | no page | class only | class only | class only |
| change and remove | yes | yes | yes | no page | class only | class only | class only |
| close, and how many are open | yes | yes | in part | no page | class only | class only | class only |
| the total of a number | yes | yes | yes | no page | class only | class only | class only |
| find by a word | yes | yes | yes | no page | class only | class only | class only |
| I can show the tanks where the state is closed | yes | yes | in part | no page | class only | class only | class only |
| tell the outside | yes | yes | in part | class only | class only | class only | class only |
| **Things that belong together** | | | | | | | |
| a thing belongs to another | yes | yes | yes | no page | class only | class only | class only |
| how many each one has | yes | yes | yes | no page | class only | class only | class only |
| the total for each one | yes | yes | yes | no page | class only | class only | class only |
| When I add a reading I fill the tank with the depth | yes | yes | yes | no page | class only | class only | class only |
| In a new reading the state of the tank must be open | yes | yes | yes | no page | class only | class only | class only |
| a rule with a condition | yes | yes | in part | no page | class only | class only | class only |
| many things in one: An order contains several products | yes | yes | yes | no page | class only | class only | class only |
| **Questions to the database** | | | | | | | |
| a view over two lists, with a condition on each | yes | in part | in part | in part | class only | class only | class only |
| a view of who has none, or many | yes | in part | in part | in part | class only | class only | class only |
| a view with one line for each, with totals | yes | in part | in part | in part | class only | class only | class only |
| **Who may do what** | | | | | | | |
| a log on, and Only the owner can add a tank | yes | yes | in part | in part | class only | class only | class only |
| **Services that are charged** | | | | | | | |
| a question to a language model | yes | yes | in part | class only | class only | class only | class only |
| a decision by the customer's own rules | yes | yes | in part | class only | class only | class only | class only |

## What is left out besides

- RPG III, a text that is too short or too long, when a thing is added: list of tanks: an empty 'label' is refused; one that is shorter than 2 letters is not refused in RPG III yet.
- RPG III, a date that is typed: list of tanks: an empty 'next service' is refused; whether it is a day that there is, and the order of two days, are not checked in RPG III yet.
- RPG III, due some days after it was added, and marked when overdue: list of tanks: the day a tank was added is kept and shown; the time of day is not derived in RPG III.
- RPG III, close, and how many are open: The screen cannot show 'how many tanks are open': it is not a value of the screen.
- RPG III, I can show the tanks where the state is closed: list of tanks: to show by a value is not derived in RPG III yet.
- RPG III, tell the outside: list of tanks: to tell the outside is not derived in RPG III yet.
- Java, tell the outside: to tell the outside.
- RPG III, a rule with a condition: list of readings: the rule 'in a new reading the depth of the reading must be at most 50 when the state of the tank is open' is not derived in RPG III.
- ooRexx, a view over two lists, with a condition on each: the views have no ooDialog screen yet: views.cls answers them, and the pages of python3 show them.
- RPG III, a view over two lists, with a condition on each: the views are not derived in this language yet (they are in python3 and oorexx).
- Java, a view over two lists, with a condition on each: the views are not derived in this language yet (they are in python3 and oorexx).
- C, a view over two lists, with a condition on each: the views are not derived in this language yet (they are in python3 and oorexx).
- Objective-C, a view over two lists, with a condition on each: the views are not derived in this language yet (they are in python3 and oorexx).
- Rules, a view over two lists, with a condition on each: the views are not derived in this language yet (they are in python3 and oorexx).
- ooRexx, a view of who has none, or many: the views have no ooDialog screen yet: views.cls answers them, and the pages of python3 show them.
- RPG III, a view of who has none, or many: the views are not derived in this language yet (they are in python3 and oorexx).
- Java, a view of who has none, or many: the views are not derived in this language yet (they are in python3 and oorexx).
- C, a view of who has none, or many: the views are not derived in this language yet (they are in python3 and oorexx).
- Objective-C, a view of who has none, or many: the views are not derived in this language yet (they are in python3 and oorexx).
- Rules, a view of who has none, or many: the views are not derived in this language yet (they are in python3 and oorexx).
- ooRexx, a view with one line for each, with totals: the views have no ooDialog screen yet: views.cls answers them, and the pages of python3 show them.
- RPG III, a view with one line for each, with totals: the views are not derived in this language yet (they are in python3 and oorexx).
- Java, a view with one line for each, with totals: the views are not derived in this language yet (they are in python3 and oorexx).
- C, a view with one line for each, with totals: the views are not derived in this language yet (they are in python3 and oorexx).
- Objective-C, a view with one line for each, with totals: the views are not derived in this language yet (they are in python3 and oorexx).
- Rules, a view with one line for each, with totals: the views are not derived in this language yet (they are in python3 and oorexx).
- RPG III, a log on, and Only the owner can add a tank: the log on and the permissions are not derived in RPG III: the sign-on and the object authority of the AS/400 must do it. Do not let other people use the RPG III app before they do.
- Java, a log on, and Only the owner can add a tank: the log on and the permissions are not derived in Java. Do not let other people use the Java lists: whoever can run them may do everything.
- RPG III, a question to a language model: the question 'judge' about a tank is not derived in RPG III.
- Java, a question to a language model: a question to a known API.
- RPG III, a decision by the customer's own rules: the question 'judge' about a tank is not derived in RPG III.; the known APIs of Rasen Falcon are not derived in RPG III.
- Java, a decision by the customer's own rules: a question to a known API.

Architecture: Tom Dyer. Measured by: Claude (Opus 5.6).
