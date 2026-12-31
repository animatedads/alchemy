# oorexx_cornerman_walkthrough v0.1-dev3

v0.1-dev3, 31 December 2026: the sheet and grounds plugins join the story (steps 6 to 8), the rules decide a second time when the stock is gone, and the plugins rules, effects and cases are newer versions. Change: Claude (Sonnet 5.6). List sealed before the code: REQ-00017937.

v0.1-dev2, 29 December 2026: nothing changed but the effects plugin that the tests load: v0.1-dev7 in place of v0.1-dev5, which failed on Autobuild and is not on main. dev1 of this package could not be tested there for that reason. effects dev7 gives the same answers. Change: Claude (Fable 5.2).

One complaint, from the first message to the closed case, through five plugins of Cornerman that know nothing of each other: rules, effects, cases, sheet and grounds. It shows a customer
how the parts fit together, and what he has to write himself.

Architecture: Tom Dyer. Code: Claude (Opus 5.6). Models under effects and cases, and the rule engine: ChatGPT. Order: Tom Dyer, 29 December 2026, 14:32.

    sh bin/walk.sh

It starts the real core on your own computer, plays four days by a set clock in about ten seconds, and stops. Nobody is sent anything. The shop and the persons are invented.
It needs Linux, ooRexx, curl, openssl and the repository of the estate. It deletes nothing: the folder of the run stays, and `sent.log` in it shows every request that went to
Cornerman, without the keys. The keys were made for this run and are of no use afterwards.

## What happens

1. The shop writes four rules (who takes a complaint, when to call back) and a policy (how a complaint is worked on). `story/rules.txt`, `story/endpoint.json`, `story/policy.json`.
2. A kettle arrived broken, the answer was curt. `effects.customer` looks at the codes of the conversation: HOLD.
3. That word goes into the shop's decision. The rules say: a senior, and a call on the next working day, with the reasons.
4. A case is opened. Conversation, assessment and decision are attached as references.
5. The call is promised, "within one working day". The calendar of the policy finds the date.
6. The shop keeps the order as a sheet. While a kettle is in stock the offer is a new one; the rules say so from what the sheet says.
7. The warehouse has none left. That decision falls on the sheet, and the shop asks its rules again: refund.
8. The service desk and the complaints team read the customer's photo differently. `grounds.compare` shows that the difference is what kind of evidence the photo is.
9. The customer wants 640 pounds back to another account. `effects.security`: REVIEW_REQUIRED, because nobody has asked him about the account.
10. The reminder comes, nobody calls, the promise is overdue, the complaints team is told, and the call is made late. The case says so.
11. The customer has confirmed the account. The same question now gives ALLOW. The sheet takes this only with a record.
12. The case cannot be closed before an answer was sent. Service may not send it. The complaints team does, and closes.
13. The bill: 44 calls, of which 13 count (4 for cases, 2 for effects, 3 for rules, 3 for the sheet, 1 for grounds). Refusals, repeated calls and unknown things do not count.

## What fits, and what you write yourself

| From | To | |
|---|---|---|
| `status` of effects | a parameter of your endpoint | Fits. You list the words as allowed values once; `effects.words` gives them. |
| `callBack` of your decision | `cases.promise` | You turn your own word into `within` and `unit`. One line. |
| `mark` of any answer | `ref` in `cases.attach` | Fits. Keep the answer itself under that name: Cornerman keeps none. |
| `cases.reminders` | a mail, a chat, a phone | `bin/remind.rex` of cases calls your command. Something has to start it, such as cron. |
| `state` of a sheet decision | a parameter of your endpoint | Fits. STANDS and FALLS are the allowed values. |
| your conversation | the codes for `effects.customer` | Yours, or your agent's. This is the hard part, and it was not measured. |

- Each plugin has a key of its own, so a program that uses all five holds five.
- Things are attached one at a time.
- No plugin calls another. Your software is in the middle, and decides what follows from an answer.
- The effect is about the service, not about the customer. Do not use it to decide about a person.
- A mark is made from the question. Somebody who can guess the question can check his guess, so treat it as you treat a customer number.

## To make it your own

Copy the package, change the files in `story/`, and run it. `story/complaint.rex` says for each step what should come. A step that comes out otherwise is named, and the program ends with 1.
Environment: ALCHEMY_REPO_ROOT, and CASES_PLUGIN, EFFECTS_PLUGIN, RULES_PLUGIN, SHEET_PLUGIN, GROUNDS_PLUGIN, SECURITY_MODEL to use other versions.
