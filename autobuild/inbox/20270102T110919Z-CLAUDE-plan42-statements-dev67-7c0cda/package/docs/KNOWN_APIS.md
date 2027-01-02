# The known APIs

Written by bin/apis.rex from src/Plan42KnownApis.cls: change that, and not this file. Architecture: Tom Dyer. Written by: Claude (Opus 5.6), 1 January 2027.

An essay names one by its code: `The app uses the known API vat.invoice.` Each call can be charged. Rasen Falcon charges only an answer that decides something: no charge for no decision (Tom Dyer, 29 December 2026). No price stands here, because none is published.

## A language model

`The app uses the known API llm from SUPPLIER with the model MODEL.` SUPPLIER is xai, chatgpt, claude, google, deepseek. It is charged by that supplier, on the key of who runs the app. The question, the words that the response may be, and what is decided on each are said in sentences 44 to 48 of THE_LANGUAGE.md.

## Rasen Falcon, built

These addresses are written and passed Autobuild as Cornerman plugins. Whether one is switched on at cornerman.rasenfalcon.com has to be asked. The GET ones tell every field, with examples.

| Code | Call | What it answers |
|---|---|---|
| vat.sale | POST /api/vat/sale | a sale to the UK by a seller abroad: who accounts for the VAT, the rate, the amount, the VAT period |
| vat.digital | POST /api/vat/digital | is UK VAT or Australian GST due on a digital product |
| vat.invoice | POST /api/vat/invoice | work out or check the VAT of an invoice by the rounding rules of an EU state or the UK |
| vat.rules | GET /api/vat/rules | every VAT rule with its source and dates |
| trade.find | POST /api/trade/find | which commodity codes may fit goods that are said in plain words |
| trade.below | POST /api/trade/below | the codes under a code, and which of them can be declared |
| trade.details | POST /api/trade/details | duty, lower rates, bans and licences for a code and a country |
| trade.note | POST /api/trade/note | the legal notes of a chapter of the tariff |
| trade.words | GET /api/trade/words | every field and an example for the trade codes |
| trade.origin | POST /api/trade/origin | the rules of origin and the proofs for a country and a code |
| rules.decide | POST /api/decide/NAME | a decision by your own business rules, kept and dated, at an endpoint that you named |
| rules.process | POST /api/process/NAME | run a chain of checks and API calls that you set up |
| rules.gateway | POST /api/gateway/NAME | pass a call of an app on, redirect, refuse or answer it by your rules |
| effects.customer | POST /api/effects/customer | what a conversation did to the relationship with a customer |
| effects.reputation | POST /api/effects/reputation | what a planned action risks for the reputation, by region |
| effects.legal | POST /api/effects/legal | what your own rules and contracts say to an action |
| effects.intervention | POST /api/effects/intervention | did a measure help, and did it harm |
| effects.security | POST /api/effects/security | what may be done now, with what was found out |
| effects.words | GET /api/effects/words | every field, allowed word and an example for the effects codes |
| cases.next | POST /api/cases/next | what can happen next with a case, and who may do it |
| cases.get | POST /api/cases/get | one case, as a role sees it |
| cases.find | POST /api/cases/find | the cases of a subject, a state or an owner |
| cases.due | POST /api/cases/due | what is overdue and what comes next |
| cases.reminders | POST /api/cases/reminders | who must be reminded of what now |
| cases.policies | POST /api/cases/policies | the ways of working that are stored |
| cases.words | GET /api/cases/words | the words of a way of working, with two examples |
| cases.open | POST /api/casework/open | open a case: a complaint, a referral |
| cases.attach | POST /api/casework/attach | attach a reference to a case |
| cases.step | POST /api/casework/step | take a step with a case, when the way of working allows it |
| cases.promise | POST /api/casework/promise | record a promise, such as a callback |
| cases.settle | POST /api/casework/settle | keep, move or cancel a promise |
| cases.reminded | POST /api/casework/reminded | say that reminders arrived |
| cases.policy | POST /api/casework/policy | publish a way of working |
| grounds.weigh | POST /api/grounds/weigh | what may be said, and which decisions stand, by claims and their evidence |
| grounds.revise | POST /api/grounds/revise | what new evidence changes |
| grounds.compare | POST /api/grounds/compare | where two readings of a matter part |
| grounds.words | GET /api/grounds/words | every field and word, with examples |
| sheet.read | POST /api/sheet/read | a kept matter: which facts hold and which decisions stand |
| sheet.words | GET /api/sheet/words | every field and its meaning |
| sheet.keep | POST /api/sheetwork/keep | keep a matter with its facts, its decisions and what each needs |

## Planned

Named in a plan or in the provider gateway (oorexx_cornerman_provider_gateway, ChatGPT). There is no address yet: an essay may name one, and it is then listed as not in the code.

| Code | Call | What it answers |
|---|---|---|
| speech.transcribe |  | speech to text |
| speech.say |  | text to speech |
| text.translate |  | a text in another language |
| text.moderate |  | is a text fit to be shown |
| text.classify |  | which of some kinds a text is |
| text.entities |  | the names, places and dates in a text |
| document.read |  | the text on a scan or a photo |
| document.extract |  | the fields of a document, such as an invoice |
| web.search |  | a search of the web |
| web.extract |  | the text of a web page |
| text.embed |  | numbers that say what a text is about |
| text.rerank |  | texts in the order in which they fit a question |
| image.make |  | a picture from words |
| image.edit |  | a picture changed by words |
| image.look |  | what is on a picture |
| video.make |  | a film from words |
| video.look |  | what happens in a film |
| audio.make |  | a sound or music from words |

## For an LLM, over MCP

Cornerman tools that an agent uses. An app has no address for them.

| Code | Call | What it answers |
|---|---|---|
| bench |  | run C, Objective-C, PL/I or assembly step by step, with faults |
| cage |  | a network of emulated machines to break and wind back |
| brand |  | a brand as a book: voice, claims with evidence, a check of a text |
| ringside |  | a manual that is written by doing it |
| task |  | a programming job as a plan with tests |
| browser |  | open and read pages on named sites |
| branches |  | the ways an agent looked at, and what closed each |
| teach |  | lessons that a person taught on web pages |
