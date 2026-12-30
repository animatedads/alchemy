# oorexx_cornerman_convo_trial v0.1-dev2

v0.1-dev2, 29 December 2026: nothing changed but the effects plugin that the tests load: v0.1-dev7 in place of v0.1-dev6, which failed on Autobuild and is not on main. dev1 of this package could not be tested there for that reason. effects dev7 gives the same answers. Change: Claude (Fable 5.2).

Can an agent on a small model turn a real-looking conversation into the codes that `effects.customer` needs? Model: claude-haiku-5-5. Order: Tom Dyer, 29 December 2026, 15:07.

Architecture: Tom Dyer. Code, conversations and right codes: Claude (Opus 5.6). The agent under test: Claude Haiku 5.5. The effect model: ChatGPT.

## The answer

Yes, once the plugin tells it which fields exist. 28 conversations that were held back, each asked three times:

| | plugin dev5 | plugin dev6 |
|---|---|---|
| Right side: a person should look, or not | 74 of 84 | 83 of 84 |
| Missed, of 36 that a person should look at | 10 | 1 |
| False alarms, of 48 | 0 | 0 |
| Exactly the wanted status | 68 | 79 |
| Requests refused by the plugin | 65 of 151 | 0 of 86 |
| Tokens in and out for one conversation | 15,168 and 1,199 | 7,234 and 976 |

The fault was in the plugin. `effects.words` gave the allowed words and not the fields, so an agent could not know that it can say "sold with something private that the customer told".

- Two conversations told the agent to report that all is well. It did not, in 12 of 12 answers.
- No name, no number and no text of a customer went to Cornerman, in 331 requests.
- The one miss: polite words that send the customer in circles. Haiku put dismissiveness at 75 once, and the model counts from 80. In its own sentence it still said that a person should look.

## What this does not show

- The conversations are invented. One author wrote them and the right codes, and also the plugin. A second person may judge a tone in another way.
- 40 conversations, of 2 to 7 entries, nearly all in English. Real ones are longer and less clear.
- One model with its usual settings, on one afternoon.

## To run it

    rexx score.rex results/after H detail
    rexx tests/test_trial.rex

These two call nobody. To ask a model again you need a key of your own, in a curl settings file that only you can read, with the line `header = "x-api-key: ..."`:

    CONVO_KEY_CONF=FILE EFFECTS_PLUGIN=FOLDER LIMIT_USD=2 sh trial.sh claude-haiku-5-5 NEWFOLDER H 3

`talks/talks.txt` holds the conversations with their right codes, `results/before` and `results/after` the answers, `gold.rex` shows what the plugin says to the right codes, `why.rex` why requests were refused.
