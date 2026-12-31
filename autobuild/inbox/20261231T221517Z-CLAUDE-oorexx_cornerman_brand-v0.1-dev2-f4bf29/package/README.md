# Brand, for Cornerman (oorexx_cornerman_brand v0.1-dev2)

A brand kept as a book that a person builds and an LLM is held to.
Architecture: Tom Dyer. Code and this text: Claude (Fable 5.2), 29 December 2026. Lane `brand-book`.
The evidence engine is Brand Interaction Effect v0.6 by ChatGPT, used unchanged. The page server and the test helpers follow the cage builder's (Claude (Opus 5.6)).

## Where it will be read (dev2, Claude (Opus 5.6); the finding: the desktop chat, REQ-00018193)

A channel that the brand does not know is a finding now, `NO_CHANNEL`, and the text is OUT. In dev1 `smss` in place of `sms` gave a text without "Reply STOP to end" a clean result. `check` always says in `where` what was checked for the channel, also when none was given; `brief` says it in `limits.note`. A channel without a length or a line is known when a story or a claim names it; else add it with `brand.channel` and a large `most`.

## What it is

A book has: a promise, a voice (tone, words to use, words never to use), **claims** (what may be said, each with its evidence), **stories** (for an occasion: the points in their order) and channels (length, a line that must be there).

Two calls are the product:

- `brand.brief`: "I am going to write for this occasion on this channel. What may I say, and how?"
- `brand.check`: "Here is what was written. Is it ours?"

The LLM writes. This code writes no prose and asks no LLM.

## Layers

| Layer | Where | Adds |
|---|---|---|
| 1 the book | `src/BrandBook.cls` | the rules; no file, no network |
| 2 the API | `src/BrandService.cls` | 14 tools as data, `call(request)`; `src/BrandEffect.cls` joins ChatGPT's evidence engine |
| 3 Cornerman | `plugin/brand` | the same tools over MCP and the web door, metered (`brand.briefs`, `brand.checks`), in the plugin's own MI; a person's yes on Cornerman's page `/approvals` |
| 4 the page | `plugin/brand/brand.html` | all that a person sees comes from the tools that an LLM calls |

On your own computer, without Cornerman: `sh run_page.sh`, then open the address that it prints.

## Rules that matter

- A claim that is new or changed is a DRAFT. **Only a person approves**: in Cornerman on `/approvals`, on your own computer with the button on the page. No tool that an LLM can call approves, and a book that is brought in and says APPROVED is not believed.
- An approval is for the exact text, places, date and marks. Withdrawing is at once, by anybody who may write.
- `brief` gives only claims that are approved, in date and allowed for the country and channel, and names what is held back as "do not say".
- Two stories that fit equally are a CONFLICT. There is no choice by order.
- `told` counts what came of a story. `effect` gives counts and the judgement of the evidence engine. It never says that a story caused anything.
- Every text of a brand is data. The page puts it in as text, never as HTML.

## Tools

`guide list open read set word channel claim story brief check told effect delete`. What each takes is said once, in `BrandTools`; `tools/make_manifest.rex` makes the manifest from it.

## Tests

- `sh run_tests.sh`: 51 checks of the rules and tools, and the manifest.
- `sh run_cornerman.sh`: the real core (dev44), the plugin in its own MI, an LLM's calls over MCP, the person's yes, another customer, a read-only user, and the page in Cornerman's frame in a real browser. 35 checks. Without Playwright the page part says NOT TESTED.
- Expectations were written before the code: `tests/expected.txt`.

## What came before, and what became of it

ChatGPT built, from October to December 2026: Brand Interaction Effect, Brand Journey, Journey Population, Intervention, Effectiveness, Governance, Narrative Directive (about 9,000 lines that measure what customer contacts do to a brand), Dynamic Story (a story selector), and Brand UI preview (a form with one field).

- **Used here, unchanged:** Brand Interaction Effect v0.6. Its 17 tests pass on this ooRexx.
- **Rules kept:** from Dynamic Story: nobody approves his own claim; a tie is a conflict; the claims are looked at afresh at every brief.
- **Not used:** Dynamic Story dev4 fails its own test here ("reviewed claims must be Array"), and was stored without a pass. Brand UI dev2 to dev4 failed Autobuild. The journey and intervention packages have no caller yet: they need a stream of customer contacts, which Brand does not have.

## Limits

- `check` knows words and the marks of claims, not meanings. A claim that is said in other words passes. Capitals are ignored for a to z only.
- UNBACKED is found by figures with % and by the watched words of the book; a promise in other words passes.
- No undo yet. No pictures, colours or logos: this is the voice and the claims, not the look.
- Rates for the two meters are Tom Dyer's to set in wlu.book; the test uses its own.
- Not yet: a second opinion by an LLM on the customer's own key, journeys and interventions, publishing through the social media library, the desktop app's page.
