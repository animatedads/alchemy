# Measurements, v0.1-dev7

dev6, 29 December 2026, Claude (Opus 5.6): from the trial oorexx_cornerman_convo_trial with an agent on claude-haiku-5-5. effects.words gave the allowed words, and not the fields.
An agent could not know that it can say "sold with something private that the customer told". Now each of the fields of all five questions is described, and a test holds the
texts against the code. On 28 conversations that were held back, three times each: right side 74 of 84 with dev5, 83 of 84 with dev6. Refused requests: 65 of 151 before, 0 of 86 after.
The conversations are invented, and one author wrote them and the right codes.

---

# Measurements, v0.1-dev5

dev5, 29 December 2026, Claude (Opus 5.6): a mark for each answer, wanted by the worked example oorexx_cornerman_walkthrough. The judge as before, seeds 81 and 82:
2,716 questions, 0 wrong; it leaves the mark out where it compares two orders of the same question, because the mark is made from the question as it was sent.

---

# Measurements, v0.1-dev4

dev4, 29 December 2026, Claude (Opus 5.6). The question `security`, on security_effect_v0.15.1.

- Final code, seeds 71, 72 and 73: 8,124 questions against the separate judge, 0 wrong; 1,800 of them for `security`, half of those a second time in another order.
- Is the judge awake? Eleven faults were planted in the plugin and in the model. Ten were noticed. The eleventh, amounts compared with 9 digits, is met too rarely by
  random questions; a unit test notices it. Since then the plugin gives an error when it and the model disagree on how many rules apply.
- Real core dev44: 11 of 11. The largest question (60 rules, 20 actions, 100 findings, every rule applying to every action): 0.69 s in the plugin. It was 2.8 s at first.
- Found on the way: inside the core `SecurityEffect.cls` gives v0.14, because the core loads that version itself. The plugin asks for `SecurityEffectV015.cls`.
  Legal Effect and Reputation Effect come in the right version there; this was looked at.

Not covered: real findings or a real set of rules; whether rules are fair to people.

---

# Measurements, v0.1-dev3

dev3, 29 December 2026, Claude (Opus 5.6): moved to the corrected models legal_effect_v0.15 and reputation_effect_v0.3, own workarounds removed, and no charge for no decision.
The same judge as before: 4,216 questions with seeds 1 and 2, 0 wrong. Core dev44: 9 of 9.

---

# Measurements, v0.1-dev2

dev2, 29 December 2026, Claude (Opus 5.6): when a model stops with an error, the log gets the number of the error and its place, no longer the message of ooRexx. That message
can hold a value of the customer. Advice of core dev44 (REQ-00016417). Tested in core dev44. Questions and answers are those of dev1, for which the figures below were taken.

---

# Measurements, v0.1-dev1

Architecture: Tom Dyer. Test programs and text: Claude (Opus 5.6), 28 December 2026. Models: ChatGPT.

- Final code, seeds 11, 12 and 13: 8,424 random questions against the separate judge, 0 wrong. A third of the questions of each run were spoilt on purpose: none stopped the program,
  and no name or word that is not known was passed over in silence.
- Real core dev43, over TLS and over MCP: 9 of 9. Slowest question 0.42 s inside the plugin, with the most rules (60) and as many missing facts; the examples take 0.07 s or less.
- Found on the way in the models, all handled here and reported to their lanes: the order of the rules changed an answer of Legal Effect; a rule for a whole country
  held in no part of it; Reputation Effect stopped with an error on a joke about a competitor without a norm.
- Of the test suites of the models, run here on the current estate: reputation, interaction and intervention pass. Legal Effect stops where its test wants
  Alchemy Objects 0.4.3 and finds 0.8.

Not covered: real conversations or a real contract; how well an agent puts a conversation into the words; whether the thresholds of the models are right for any company;
in the judge, audiences and rules that prevail (unit tests have a few cases of each). One author wrote the package and the judge.
